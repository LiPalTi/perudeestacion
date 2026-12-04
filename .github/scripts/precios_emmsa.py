"""Carga los precios mayoristas diarios de EMMSA (Lima) en la base y recalcula la temporada de Lima.

Uso:
  python3 precios_emmsa.py                    # desde el dia siguiente al ultimo cargado (o desde el 1 de enero)
  python3 precios_emmsa.py --desde 2026-01-01 # vuelve a cargar desde esa fecha
  python3 precios_emmsa.py --ultimos 2        # solo las 2 fechas mas recientes (prueba)

Variables de entorno: DB_URL (formato JDBC, el mismo de Render), DB_USER y DB_PASSWORD.
Cada fecha se reemplaza completa, asi que ejecutarlo dos veces no duplica precios.
"""
import argparse
import datetime as dt
import json
import os
import statistics
import sys
import time
import unicodedata
import urllib.parse
import urllib.request
from collections import defaultdict

import psycopg

SERVICIO = 'https://rpdiarios.emmsa.com.pe/controller/precios.php'
CABECERAS = {'User-Agent': 'PeruDeEstacion/1.0 (proyecto academico UPN)',
             'X-Requested-With': 'XMLHttpRequest',
             'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8'}
PREFIJO = 'EMMSA: '

# Alimentos con calendario de cosecha o pesca: su temporada no se recalcula con precios.
CON_CALENDARIO = {'Mango', 'Uva', 'Limon', 'Mandarina', 'Palta', 'Arandano', 'Cebolla roja', 'Papa amarilla', 'Perico'}

# (palabra del producto, palabra de la variedad o None, alimento, categoria). Gana la primera regla que coincide.
REGLAS = [
    ('AJI', 'ESCABECHE', 'Aji escabeche', 'VERDURA'), ('AJI', 'ROCOTO', 'Rocoto', 'VERDURA'),
    ('AJI', 'MONTANA', 'Aji montana', 'VERDURA'), ('AJI', 'LIMO', 'Aji limo', 'VERDURA'),
    ('AJO', 'PELADO', 'Ajo pelado', 'VERDURA'), ('AJO', None, 'Ajo', 'VERDURA'), ('ACELGA', None, 'Acelga', 'VERDURA'), ('ALBAHACA', None, 'Albahaca', 'VERDURA'),
    ('ALCACHOFA', None, 'Alcachofa', 'VERDURA'), ('APIO', None, 'Apio', 'VERDURA'),
    ('ARVEJA', 'VERDE', 'Arveja verde', 'VERDURA'), ('BERENJENA', None, 'Berenjena', 'VERDURA'),
    ('BETARRAGA', None, 'Betarraga', 'VERDURA'), ('BROCOLI', None, 'Brocoli', 'VERDURA'),
    ('CAIGUA', None, 'Caigua', 'VERDURA'), ('CALABAZA', None, 'Calabaza', 'VERDURA'),
    ('CAMOTE', None, 'Camote', 'TUBERCULO'),
    ('CEBOLLA', 'ROJA', 'Cebolla roja', 'VERDURA'), ('CEBOLLA', 'BLANCA', 'Cebolla blanca', 'VERDURA'),
    ('CEBOLLA', 'CHINA', 'Cebolla china', 'VERDURA'), ('CEBOLLA', 'CABEZA', 'Cebolla roja', 'VERDURA'),
    ('CHAMPINON', None, 'Champinones', 'VERDURA'), ('CHAMPINONES', None, 'Champinones', 'VERDURA'), ('HONGO', None, 'Champinones', 'VERDURA'), ('CHOCLO', None, 'Choclo', 'VERDURA'),
    ('COLIFLOR', None, 'Coliflor', 'VERDURA'), ('COL', None, 'Col', 'VERDURA'),
    ('CULANTRO', None, 'Culantro', 'VERDURA'), ('ESPINACA', None, 'Espinaca', 'VERDURA'),
    ('HABA', 'VERDE', 'Haba verde', 'VERDURA'), ('HIERBA BUENA', None, 'Hierba buena', 'VERDURA'),
    ('HIERBABUENA', None, 'Hierba buena', 'VERDURA'), ('HIERBA LUISA', None, 'Hierba luisa', 'VERDURA'),
    ('KION', None, 'Kion', 'VERDURA'), ('JENGIBRE', None, 'Kion', 'VERDURA'), ('LECHUGA', None, 'Lechuga', 'VERDURA'),
    ('MAIZ', 'MORADO', 'Maiz morado', 'VERDURA'), ('MAIZ', 'CHOCLO', 'Choclo', 'VERDURA'),
    ('MANZANILLA', None, 'Manzanilla', 'VERDURA'), ('NABO', None, 'Nabo', 'VERDURA'),
    ('PACCHOY', None, 'Pacchoy', 'VERDURA'), ('PAK CHOY', None, 'Pacchoy', 'VERDURA'),
    ('PEPINILLO', None, 'Pepinillo', 'VERDURA'), ('PEPINO', None, 'Pepinillo', 'VERDURA'),
    ('PIMIENTO', None, 'Pimiento morron', 'VERDURA'), ('PORO', None, 'Poro', 'VERDURA'),
    ('RABANITO', None, 'Rabanito', 'VERDURA'), ('RABANO', None, 'Rabanito', 'VERDURA'),
    ('TOMATE', None, 'Tomate', 'VERDURA'), ('VAINITA', None, 'Vainita', 'VERDURA'),
    ('ZANAHORIA', None, 'Zanahoria', 'VERDURA'), ('ZAPALLO', 'LOCHE', 'Zapallo loche', 'VERDURA'), ('ZAPALLO', 'ITALIANO', 'Zapallo italiano', 'VERDURA'),
    ('ZAPALLO', None, 'Zapallo macre', 'VERDURA'),
    ('PAPA', 'AMARILLA', 'Papa amarilla', 'TUBERCULO'), ('PAPA', 'HUAYRO', 'Papa nativa', 'TUBERCULO'),
    ('PAPA', 'PERUANITA', 'Papa nativa', 'TUBERCULO'), ('PAPA', 'HUAMANTANGA', 'Papa nativa', 'TUBERCULO'),
    ('PAPA', 'NEGRA', 'Papa nativa', 'TUBERCULO'), ('PAPA', 'NATIVA', 'Papa nativa', 'TUBERCULO'),
    ('PAPA', 'COLOR', 'Papa nativa', 'TUBERCULO'), ('PAPA', None, 'Papa blanca', 'TUBERCULO'),
    ('OLLUCO', None, 'Olluco', 'TUBERCULO'), ('YACON', None, 'Yacon', 'TUBERCULO'),
    ('YUCA', None, 'Yuca', 'TUBERCULO'), ('OCA', None, 'Oca', 'TUBERCULO'),
    ('LIMON', None, 'Limon', 'FRUTA'), ('MANGO', None, 'Mango', 'FRUTA'), ('UVA', None, 'Uva', 'FRUTA'),
    ('PLATANO', None, 'Platano', 'FRUTA'), ('NARANJA', None, 'Naranja', 'FRUTA'),
    ('MANDARINA', None, 'Mandarina', 'FRUTA'), ('TANGELO', None, 'Mandarina', 'FRUTA'),
    ('PALTA', None, 'Palta', 'FRUTA'), ('PINA', None, 'Pina', 'FRUTA'), ('PAPAYA', None, 'Papaya', 'FRUTA'),
    ('MARACUYA', None, 'Maracuya', 'FRUTA'), ('MANZANA', None, 'Manzana', 'FRUTA'), ('PERA', None, 'Pera', 'FRUTA'),
    ('SANDIA', None, 'Sandia', 'FRUTA'), ('MELON', None, 'Melon', 'FRUTA'), ('GRANADILLA', None, 'Granadilla', 'FRUTA'),
    ('FRESA', None, 'Fresa', 'FRUTA'), ('DURAZNO', None, 'Durazno', 'FRUTA'), ('LUCUMA', None, 'Lucuma', 'FRUTA'),
    ('CHIRIMOYA', None, 'Chirimoya', 'FRUTA'), ('CARAMBOLA', None, 'Carambola', 'FRUTA'),
    ('AGUAYMANTO', None, 'Aguaymanto', 'FRUTA'), ('COCONA', None, 'Cocona', 'FRUTA'), ('COCO', None, 'Coco', 'FRUTA'),
    ('LIMA', None, 'Lima dulce', 'FRUTA'), ('TORONJA', None, 'Toronja', 'FRUTA'), ('MEMBRILLO', None, 'Membrillo', 'FRUTA'),
    ('ARANDANO', None, 'Arandano', 'FRUTA'), ('MELOCOTON', None, 'Durazno', 'FRUTA'), ('KIWI', None, 'Kiwi', 'FRUTA'),
    ('ACEITUNA', None, 'Aceituna', 'FRUTA'), ('ACHIOTE', None, 'Achiote', 'VERDURA'), ('ESPARRAGO', None, 'Esparrago', 'VERDURA'),
    ('PEREJIL', None, 'Perejil', 'VERDURA'), ('HUACATAY', None, 'Huacatay', 'VERDURA'), ('OREGANO', None, 'Oregano', 'VERDURA'),
    ('MENTA', None, 'Menta', 'VERDURA'), ('HINOJO', None, 'Hinojo', 'VERDURA'), ('ROMERO', None, 'Romero', 'VERDURA'),
    ('AJI', 'PANCA', 'Aji panca', 'VERDURA'), ('AJI', 'AMARILLO', 'Aji amarillo seco', 'VERDURA'), ('TUNA', None, 'Tuna', 'FRUTA'), ('GUANABANA', None, 'Guanabana', 'FRUTA'),
]


IMAGENES = {
    'Aji panca': 'https://commons.wikimedia.org/wiki/Special:FilePath/Habanero_chile_-_fruits_%28aka%29.jpg?width=500',
    'Aji amarillo seco': 'https://commons.wikimedia.org/wiki/Special:FilePath/Aj%C3%AD_amarillo.jpg?width=500',
    'Aji limo': 'https://commons.wikimedia.org/wiki/Special:FilePath/Habanero_chile_-_fruits_%28aka%29.jpg?width=500',
    'Berenjena': 'https://commons.wikimedia.org/wiki/Special:FilePath/Solanum_melongena_24_08_2012_%281%29.JPG?width=500',
    'Oca': 'https://commons.wikimedia.org/wiki/Special:FilePath/Oxalis_tuberosa_above_ground.jpg?width=500',
    'Kiwi': 'https://commons.wikimedia.org/wiki/Special:FilePath/Actinidia_fruits.jpg?width=500',
    'Aceituna': 'https://commons.wikimedia.org/wiki/Special:FilePath/Olivesfromjordan.jpg?width=500',
    'Perejil': 'https://commons.wikimedia.org/wiki/Special:FilePath/Petroselinum.jpg?width=500',
    'Huacatay': 'https://commons.wikimedia.org/wiki/Special:FilePath/Starr-120608-7386-Tagetes_minuta-flowers-Ulupalakua_Ranch-Maui_%2825145434025%29.jpg?width=500',
    'Oregano': 'https://commons.wikimedia.org/wiki/Special:FilePath/Origanum_vulgare_-_harilik_pune.jpg?width=500',
    'Menta': 'https://commons.wikimedia.org/wiki/Special:FilePath/Mentha_spicata-IMG_6186.jpg?width=500',
    'Hinojo': 'https://commons.wikimedia.org/wiki/Special:FilePath/Foeniculum_July_2011-1a.jpg?width=500',
    'Romero': 'https://commons.wikimedia.org/wiki/Special:FilePath/Rosemary_in_bloom.JPG?width=500',
    'Tuna': 'https://commons.wikimedia.org/wiki/Special:FilePath/Dikenli_%C4%B0ncir_%28Opuntia_ficus-indica%29_Gaziantep_Turkey.IMG_1104.jpg?width=500',
    'Guanabana': 'https://commons.wikimedia.org/wiki/Special:FilePath/Annona_muricata_1.jpg?width=500',
    'Achiote': 'https://commons.wikimedia.org/wiki/Special:FilePath/Achiote_pj.JPG?width=500',
}


def normalizar(texto):
    # EMMSA a veces envia la Ñ como "?" (CHAMPI?ONES, PI?A).
    t = unicodedata.normalize('NFKD', (texto or '').replace('?', 'N')).encode('ascii', 'ignore').decode()
    return ' '.join(t.upper().split())


def clasificar(producto, variedad):
    p = normalizar(producto)
    v = p + ' ' + normalizar(variedad)
    for palabra, en_variedad, alimento, categoria in REGLAS:
        # Coincide la palabra completa: "PAPA" no debe tomar "PAPAYA".
        coincide = any(p == w or p.startswith(w + ' ') for w in (palabra, palabra + 'S', palabra + 'ES'))
        if coincide and (en_variedad is None or en_variedad in v):
            return alimento, categoria
    return None


def pedir(op, datos=None, metodo='GET'):
    if metodo == 'GET':
        url = SERVICIO + '?' + urllib.parse.urlencode({'op': op, **(datos or {})})
        req = urllib.request.Request(url, headers=CABECERAS)
    else:
        url = SERVICIO + '?op=' + op
        req = urllib.request.Request(url, data=urllib.parse.urlencode(datos, doseq=True).encode(), headers=CABECERAS)
    for intento in range(3):
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                return json.load(r)
        except Exception as e:  # noqa: BLE001
            if intento == 2:
                raise
            print(f'  reintento {op}: {e}')
            time.sleep(5)


def conectar():
    jdbc = os.environ['DB_URL']
    partes = urllib.parse.urlparse(jdbc.removeprefix('jdbc:'))
    q = dict(urllib.parse.parse_qsl(partes.query))
    return psycopg.connect(host=partes.hostname, port=partes.port or 5432, dbname=partes.path.lstrip('/') or 'postgres',
                           user=os.environ.get('DB_USER') or q.get('user'),
                           password=os.environ.get('DB_PASSWORD') or q.get('password'),
                           sslmode=q.get('sslmode', 'prefer'), prepare_threshold=None, connect_timeout=30)


def variedad_bonita(v):
    v = ' '.join((v or '').split()).lower()
    return (v[:1].upper() + v[1:])[:110]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--desde', help='AAAA-MM-DD')
    ap.add_argument('--ultimos', type=int, help='procesar solo las N fechas mas recientes')
    args = ap.parse_args()

    fechas = []
    for f in pedir('listar_fechas'):
        try:
            dia = dt.date(*map(int, str(f['fecha']).replace('-', '/').split('/')))
        except (ValueError, TypeError):
            continue
        fechas.append((dia, {'anoenc': f['anoenc'], 'mesenc': f['mesenc'], 'numero': f['numero']}))
    fechas.sort()

    with conectar() as con, con.cursor() as cur:
        cur.execute("SELECT id FROM departamento WHERE codigo = 'LIM'")
        lima = cur.fetchone()[0]
        if args.ultimos:
            pendientes = fechas[-args.ultimos:]
        else:
            if args.desde:
                desde = dt.date.fromisoformat(args.desde)
            else:
                cur.execute('SELECT MAX(fecha) FROM precio_referencia WHERE fuente LIKE %s', (PREFIJO + '%',))
                ultima = cur.fetchone()[0]
                desde = ultima + dt.timedelta(days=1) if ultima else dt.date(dt.date.today().year, 1, 1)
            pendientes = [x for x in fechas if x[0] >= desde]
        print(f'Fechas por cargar: {len(pendientes)}' + (f' ({pendientes[0][0]} a {pendientes[-1][0]})' if pendientes else ''))

        cur.execute('SELECT nombre, id FROM alimento')
        ids = dict(cur.fetchall())
        sin_grupo, total = defaultdict(int), 0
        for dia, clave in pendientes:
            productos = pedir('listar_productos', clave)
            if not productos:
                continue
            resp = pedir('consultar_precios', {**clave, 'productos[]': [p['codpro'] for p in productos]}, 'POST')
            filas = []
            for r in (resp or {}).get('data') or []:
                try:
                    precio = float(r.get('precio_prom') or 0)
                except ValueError:
                    precio = 0
                if precio <= 0:
                    continue
                grupo = clasificar(r.get('producto'), r.get('variedad'))
                if not grupo:
                    sin_grupo[normalizar(r.get('producto'))] += 1
                    continue
                alimento, categoria = grupo
                if alimento not in ids:
                    cur.execute("""INSERT INTO alimento (nombre, categoria, descripcion, imagen_url) VALUES (%s, %s, %s, %s)
                                   ON CONFLICT (nombre) DO NOTHING""",
                                (alimento, categoria, 'Variedades en el mercado mayorista de Lima.', IMAGENES.get(alimento)))
                    cur.execute('SELECT id FROM alimento WHERE nombre = %s', (alimento,))
                    ids[alimento] = cur.fetchone()[0]
                filas.append((ids[alimento], lima, round(precio, 2), dia, PREFIJO + variedad_bonita(r.get('variedad'))))
            cur.execute('DELETE FROM precio_referencia WHERE fecha = %s AND fuente LIKE %s', (dia, PREFIJO + '%'))
            cur.executemany('INSERT INTO precio_referencia (alimento_id, departamento_id, precio_kg, fecha, fuente) '
                            'VALUES (%s, %s, %s, %s, %s)', filas)
            con.commit()
            total += len(filas)
            print(f'{dia}: {len(filas)} precios')
            time.sleep(0.3)

        recalcular_temporada(cur, lima)
        # Lista de variedades en la descripcion de cada alimento (mismo SQL que docs/supabase/descripciones_variedades.sql)
        cur.execute(open(os.path.join(os.path.dirname(__file__), '..', '..', 'docs', 'supabase',
                                      'descripciones_variedades.sql'), encoding='utf-8').read())
        cur.execute("""INSERT INTO fuente_dato (tema, institucion, titulo, url, fecha, uso)
                       SELECT 'Precios', 'EMMSA - Gran Mercado Mayorista de Lima', 'Precios diarios',
                              'https://www.emmsa.com.pe/index.php/precios-diarios/', CURRENT_DATE,
                              'Precio promedio por kg y variedad en Lima, actualizado cada semana'
                       WHERE NOT EXISTS (SELECT 1 FROM fuente_dato WHERE url = 'https://www.emmsa.com.pe/index.php/precios-diarios/')""")
        cur.execute("UPDATE fuente_dato SET fecha = CURRENT_DATE WHERE url = 'https://www.emmsa.com.pe/index.php/precios-diarios/'")
        con.commit()

    print(f'Precios cargados: {total}')
    if sin_grupo:
        print('Productos sin alimento asignado (no se cargan):', ', '.join(f'{k} ({v})' for k, v in sorted(sin_grupo.items())))
    resumen = os.environ.get('GITHUB_STEP_SUMMARY')
    if resumen:
        with open(resumen, 'a', encoding='utf-8') as f:
            f.write(f'### Precios EMMSA\n\nFechas procesadas: {len(pendientes)}  \nPrecios cargados: {total}\n')
            if sin_grupo:
                f.write('\nSin alimento asignado: ' + ', '.join(sorted(sin_grupo)) + '\n')


def recalcular_temporada(cur, lima):
    """Temporada de Lima segun precios: mediana del mes frente al promedio de cada variedad.
    <= 0.92 -> ALTA; >= 1.08 -> BAJA; resto MEDIA. Con menos de 3 meses de datos, MEDIA en los meses con datos."""
    cur.execute("""SELECT a.nombre, p.alimento_id, p.fuente, EXTRACT(MONTH FROM p.fecha)::int, p.precio_kg
                   FROM precio_referencia p JOIN alimento a ON a.id = p.alimento_id
                   WHERE p.departamento_id = %s AND p.fecha >= CURRENT_DATE - INTERVAL '365 days'""", (lima,))
    serie = defaultdict(lambda: defaultdict(lambda: defaultdict(list)))
    nombres = {}
    for nombre, alimento_id, fuente, mes, precio in cur.fetchall():
        if nombre in CON_CALENDARIO:
            continue
        nombres[alimento_id] = nombre
        serie[alimento_id][fuente][mes].append(float(precio))
    filas = []
    for alimento_id, variedades in serie.items():
        indices = defaultdict(list)
        for meses in variedades.values():
            medianas = {m: statistics.median(v) for m, v in meses.items()}
            promedio = statistics.mean(medianas.values())
            for m, v in medianas.items():
                indices[m].append(v / promedio)
        for m, vals in indices.items():
            i = statistics.mean(vals)
            nivel = 'MEDIA' if len(indices) < 3 else ('ALTA' if i <= 0.92 else 'BAJA' if i >= 1.08 else 'MEDIA')
            filas.append((alimento_id, lima, m, nivel))
    cur.executemany("""INSERT INTO temporada (alimento_id, departamento_id, mes, nivel) VALUES (%s, %s, %s, %s)
                       ON CONFLICT (alimento_id, departamento_id, mes) DO UPDATE SET nivel = EXCLUDED.nivel""", filas)
    print(f'Temporada de Lima recalculada: {len(filas)} meses de {len(serie)} alimentos')


if __name__ == '__main__':
    try:
        main()
    except KeyError as e:
        sys.exit(f'Falta la variable de entorno {e}')
