"""Genera src/main/resources/db/05_lima_gmml.sql a partir de docs/fuentes/gmml_precios_2026.csv.

Uso (desde la raiz del repositorio):  python3 docs/fuentes/generar_sql_lima.py

Que hace:
  1. Agrupa cada producto publicado por el Gran Mercado Mayorista de Lima (GMML) en un alimento
     del catalogo (por ejemplo "Papa Yungay" y "Papa Unica" son variedades del alimento "Papa").
  2. Inserta todos los precios en Lima; la variedad queda en la columna fuente ("GMML: Papa Yungay").
  3. Calcula la temporada de Lima:
       - Si el alimento tiene calendario oficial (MIDAGRI o PRODUCE), usa ese calendario.
       - Si no, la deduce de los precios del GMML: para cada mes con datos compara la mediana del mes
         con el promedio del periodo (por variedad). Indice <= 0.92 -> ALTA (mas oferta, precio bajo),
         >= 1.08 -> BAJA, en otro caso MEDIA. Si el alimento tiene precios en menos de 3 meses, los
         meses con datos quedan en MEDIA (disponible, sin tendencia). Los meses sin datos quedan sin nivel.
El script SQL es idempotente (ON CONFLICT / NOT EXISTS): se puede ejecutar sobre una base existente.
"""
import csv
import statistics
import unicodedata
from collections import defaultdict
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
CSV = RAIZ / 'docs/fuentes/gmml_precios_2026.csv'
SALIDA = RAIZ / 'src/main/resources/db/05_lima_gmml.sql'
IMAGENES = RAIZ / 'docs/fuentes/imagenes_wikipedia.tsv'

# producto publicado -> (alimento, categoria)
GRUPOS = {
    'Ají Escabeche': ('Aji escabeche', 'VERDURA'), 'Ají Montaña': ('Aji montana', 'VERDURA'),
    'Ají Rocoto': ('Rocoto', 'VERDURA'),
    'Ajo Criollo': ('Ajo', 'VERDURA'), 'Ajo Napuri': ('Ajo', 'VERDURA'), 'Ajo Morado': ('Ajo', 'VERDURA'),
    'Ajo Chino': ('Ajo', 'VERDURA'), 'Ajo Pelado': ('Ajo', 'VERDURA'),
    'Acelga': ('Acelga', 'VERDURA'), 'Achiote': ('Achiote', 'VERDURA'), 'Albahaca': ('Albahaca', 'VERDURA'),
    'Alcachofa': ('Alcachofa', 'VERDURA'), 'Apio': ('Apio', 'VERDURA'),
    'Arveja Verde': ('Arveja verde', 'VERDURA'), 'Betarraga': ('Betarraga', 'VERDURA'),
    'Brócoli': ('Brocoli', 'VERDURA'), 'Caigua': ('Caigua', 'VERDURA'),
    'Calabaza': ('Calabaza', 'VERDURA'), 'Calabaza Criolla': ('Calabaza', 'VERDURA'),
    'Cebolla Roja': ('Cebolla roja', 'VERDURA'), 'Cebolla Blanca': ('Cebolla blanca', 'VERDURA'),
    'Cebolla China': ('Cebolla china', 'VERDURA'), 'Champiñones': ('Champinones', 'VERDURA'),
    'Choclo': ('Choclo', 'VERDURA'), 'Col': ('Col', 'VERDURA'), 'Col Corazón': ('Col', 'VERDURA'),
    'Coliflor': ('Coliflor', 'VERDURA'), 'Culantro': ('Culantro', 'VERDURA'), 'Espinaca': ('Espinaca', 'VERDURA'),
    'Haba Verde': ('Haba verde', 'VERDURA'), 'Haba Verde Serrana': ('Haba verde', 'VERDURA'),
    'Hierba Buena': ('Hierba buena', 'VERDURA'), 'Hierba Luisa': ('Hierba luisa', 'VERDURA'),
    'Kión': ('Kion', 'VERDURA'), 'Lechuga Americana': ('Lechuga', 'VERDURA'),
    'Maíz Morado': ('Maiz morado', 'VERDURA'), 'Manzanilla': ('Manzanilla', 'VERDURA'),
    'Nabo': ('Nabo', 'VERDURA'), 'Pacchoy': ('Pacchoy', 'VERDURA'), 'Pepinillo': ('Pepinillo', 'VERDURA'),
    'Pimiento Morrón': ('Pimiento morron', 'VERDURA'), 'Poro': ('Poro', 'VERDURA'),
    'Rabanito': ('Rabanito', 'VERDURA'), 'Vainita': ('Vainita', 'VERDURA'),
    'Tomate Katia': ('Tomate', 'VERDURA'), 'Tomate Cherry': ('Tomate', 'VERDURA'),
    'Tomate Orgánico': ('Tomate', 'VERDURA'), 'Zanahoria': ('Zanahoria', 'VERDURA'),
    'Zapallo': ('Zapallo', 'VERDURA'), 'Zapallo Loche': ('Zapallo', 'VERDURA'),
    'Zapallo Macre': ('Zapallo', 'VERDURA'), 'Zapallo Italiano': ('Zapallo', 'VERDURA'),
    'Papa Amarilla': ('Papa amarilla', 'TUBERCULO'),
    'Papa Blanca': ('Papa', 'TUBERCULO'), 'Papa Canchán': ('Papa', 'TUBERCULO'),
    'Papa Huamantanga': ('Papa', 'TUBERCULO'), 'Papa Huayro': ('Papa', 'TUBERCULO'),
    'Papa Negra': ('Papa', 'TUBERCULO'), 'Papa Negra Andina': ('Papa', 'TUBERCULO'),
    'Papa Peruanita': ('Papa', 'TUBERCULO'), 'Papa Yungay': ('Papa', 'TUBERCULO'), 'Papa Única': ('Papa', 'TUBERCULO'),
    'Camote Amarillo': ('Camote', 'TUBERCULO'), 'Camote Morado': ('Camote', 'TUBERCULO'),
    'Yuca': ('Yuca', 'TUBERCULO'), 'Yuca Amarilla': ('Yuca', 'TUBERCULO'),
    'Olluco': ('Olluco', 'TUBERCULO'), 'Yacón': ('Yacon', 'TUBERCULO'),
    'Aguaymanto': ('Aguaymanto', 'FRUTA'), 'Arándanos': ('Arandano', 'FRUTA'), 'Carambola': ('Carambola', 'FRUTA'),
    'Chirimoya': ('Chirimoya', 'FRUTA'), 'Coco': ('Coco', 'FRUTA'),
    'Cocona': ('Cocona', 'FRUTA'), 'Cocona Selva': ('Cocona', 'FRUTA'), 'Durazno': ('Durazno', 'FRUTA'),
    'Fresa': ('Fresa', 'FRUTA'), 'Granadilla': ('Granadilla', 'FRUTA'), 'Lima Dulce': ('Lima dulce', 'FRUTA'),
    'Limón': ('Limon', 'FRUTA'), 'Limón Bolsa': ('Limon', 'FRUTA'), 'Limón Cajón': ('Limon', 'FRUTA'),
    'Lúcuma': ('Lucuma', 'FRUTA'), 'Mandarina': ('Mandarina', 'FRUTA'),
    'Mango Edward': ('Mango', 'FRUTA'), 'Mango Haden': ('Mango', 'FRUTA'), 'Mango Kent': ('Mango', 'FRUTA'),
    'Manzana Delicia': ('Manzana', 'FRUTA'), 'Manzana Israel': ('Manzana', 'FRUTA'), 'Manzana Royal': ('Manzana', 'FRUTA'),
    'Maracuyá': ('Maracuya', 'FRUTA'), 'Melón': ('Melon', 'FRUTA'), 'Membrillo': ('Membrillo', 'FRUTA'),
    'Naranja Valencia': ('Naranja', 'FRUTA'), 'Palta Fuerte': ('Palta', 'FRUTA'), 'Palta Hall': ('Palta', 'FRUTA'),
    'Papaya': ('Papaya', 'FRUTA'), 'Papaya Selva': ('Papaya', 'FRUTA'), 'Pepino Rayado': ('Pepino dulce', 'FRUTA'),
    'Pera de Agua': ('Pera', 'FRUTA'), 'Piña Golden': ('Pina', 'FRUTA'),
    'Plátano Bellaco': ('Platano', 'FRUTA'), 'Plátano Bizcochito': ('Platano', 'FRUTA'),
    'Plátano Isla': ('Platano', 'FRUTA'), 'Plátano Seda': ('Platano', 'FRUTA'),
    'Sandía': ('Sandia', 'FRUTA'), 'Toronja': ('Toronja', 'FRUTA'),
    'Uva Italia': ('Uva', 'FRUTA'), 'Uva Italia/Borgoña': ('Uva', 'FRUTA'),
}

# Calendarios oficiales aplicados a Lima como mercado de consumo (mismos meses que en 02_datos_iniciales.sql)
OFICIAL = {
    'Mango': ([1, 2, 3, 11, 12], [4, 10]), 'Uva': ([1, 2, 3, 9, 10, 11, 12], [4, 8]),
    'Limon': ([2, 3, 4, 5, 6, 7, 8, 9], [1, 10]), 'Mandarina': ([2, 3, 4, 5, 6, 7, 8, 9], [1, 10]),
    'Palta': ([2, 3, 4, 5, 9, 10, 11, 12], [1, 6, 8]), 'Arandano': ([8, 9, 10, 11, 12, 1, 2, 3], [4, 7]),
    'Cebolla roja': ([5, 6, 7, 8], [4, 9]), 'Papa amarilla': ([3, 4, 5, 6], [2, 7]),
    'Perico': ([10, 11, 12, 1, 2, 3, 4], []),
}
EXISTENTES = {'Mango', 'Limon', 'Platano', 'Uva', 'Tomate', 'Cebolla roja', 'Zanahoria', 'Papa amarilla', 'Camote',
              'Yuca', 'Bonito', 'Perico', 'Palta', 'Mandarina', 'Arandano'}


def slug(texto):
    t = unicodedata.normalize('NFKD', texto).encode('ascii', 'ignore').decode().lower()
    return '-'.join(t.replace('/', ' ').split())


def q(texto):
    return "'" + str(texto).replace("'", "''") + "'"


filas = list(csv.DictReader(open(CSV, encoding='utf-8')))
faltan = sorted({f['producto'] for f in filas} - GRUPOS.keys())
if faltan:
    raise SystemExit(f'Productos sin grupo: {faltan}')

imagenes = {}
if IMAGENES.exists():
    for linea in IMAGENES.read_text(encoding='utf-8').splitlines():
        partes = linea.split('\t')
        if len(partes) >= 2 and partes[1]:
            imagenes[partes[0]] = partes[1]

variedades = defaultdict(set)
for f in filas:
    variedades[GRUPOS[f['producto']][0]].add(f['producto'])
categorias = {a: c for a, c in GRUPOS.values()}
nuevos = sorted(set(categorias) - EXISTENTES)

# --- temporada deducida de los precios ---
serie = defaultdict(lambda: defaultdict(list))  # alimento -> producto -> [(mes, precio)]
for f in filas:
    if 'atipico' in f['observacion']:
        continue
    alimento = GRUPOS[f['producto']][0]
    serie[alimento][f['producto']].append((int(f['fecha'][5:7]), float(f['precio_kg'])))

niveles = {}
for alimento, productos in serie.items():
    if alimento in OFICIAL:
        continue
    indices = defaultdict(list)
    for datos in productos.values():
        por_mes = defaultdict(list)
        for mes, precio in datos:
            por_mes[mes].append(precio)
        medianas = {m: statistics.median(v) for m, v in por_mes.items()}
        promedio = statistics.mean(medianas.values())
        for m, v in medianas.items():
            indices[m].append(v / promedio)
    if len(indices) < 3:
        # Pocos meses para ver una tendencia: se marca MEDIA (disponible en el mercado) en los meses con datos
        niveles[alimento] = {m: 'MEDIA' for m in sorted(indices)}
        continue
    niveles[alimento] = {m: ('ALTA' if statistics.mean(v) <= 0.92 else 'BAJA' if statistics.mean(v) >= 1.08 else 'MEDIA')
                         for m, v in sorted(indices.items())}

fechas = sorted({f['fecha'] for f in filas})
sql = [
    '-- =====================================================================',
    '-- Peru de Estacion - Lima con precios del Gran Mercado Mayorista de Lima (GMML)',
    f'-- Generado por docs/fuentes/generar_sql_lima.py desde docs/fuentes/gmml_precios_2026.csv',
    f'-- {len(filas)} precios de {len({f["producto"] for f in filas})} productos publicados entre {fechas[0]} y {fechas[-1]}',
    '-- en "Precios del dia" (cuenta oficial @gmmloficial, GMML - EMMSA, Municipalidad de Lima).',
    '-- Es idempotente: la aplicacion lo ejecuta al arrancar si aun no hay precios del GMML y',
    '-- tambien se puede ejecutar a mano en el SQL Editor de Supabase.',
    '-- =====================================================================',
    '',
    '-- 1. Alimentos nuevos del catalogo (los que ya existen no se tocan)',
    'INSERT INTO alimento (nombre, categoria, descripcion, imagen_url) VALUES',
]
valores = []
for a in nuevos:
    vs = ', '.join(sorted(variedades[a]))
    desc = f'Variedades con precio en el GMML: {vs}.'
    img = imagenes.get(slug(a))
    url = q(f'https://commons.wikimedia.org/wiki/Special:FilePath/{img}?width=500') if img else 'NULL'
    valores.append(f'  ({q(a)}, {q(categorias[a])}, {q(desc)}, {url})')
sql.append(',\n'.join(valores) + '\nON CONFLICT (nombre) DO NOTHING;')
sql += ['',
        '-- 2. Precios mayoristas de Lima; la variedad publicada queda en la columna fuente',
        'INSERT INTO precio_referencia (alimento_id, departamento_id, precio_kg, fecha, fuente)',
        'SELECT a.id, d.id, x.precio, x.fecha, x.fuente', 'FROM (VALUES']
valores = []
for f in filas:
    alimento = GRUPOS[f['producto']][0]
    fuente = f'GMML: {f["producto"]}' + (' (fecha inferida)' if 'sin fecha' in f['observacion'] else '')
    valores.append(f'  ({q(alimento)}, {f["precio_kg"]}::numeric, DATE {q(f["fecha"])}, {q(fuente)})')
sql.append(',\n'.join(valores))
sql += [') AS x (alimento, precio, fecha, fuente)', 'JOIN alimento a ON a.nombre = x.alimento',
        "JOIN departamento d ON d.codigo = 'LIM'",
        "WHERE NOT EXISTS (SELECT 1 FROM precio_referencia p WHERE p.fuente LIKE 'GMML:%');", '']

sql += ['-- 3a. Temporada de Lima con calendario oficial (MIDAGRI y PRODUCE), Lima como mercado de consumo',
        'INSERT INTO temporada (alimento_id, departamento_id, mes, nivel)',
        'SELECT a.id, d.id, m.mes,',
        "       CASE WHEN m.mes = ANY (x.alta) THEN 'ALTA' WHEN m.mes = ANY (x.media) THEN 'MEDIA' ELSE 'BAJA' END",
        'FROM (VALUES']
valores = [f"  ({q(a)}, ARRAY{alta}::int[], ARRAY{media}::int[])" for a, (alta, media) in OFICIAL.items()]
sql.append(',\n'.join(valores))
sql += [') AS x (alimento, alta, media)', 'JOIN alimento a ON a.nombre = x.alimento',
        "JOIN departamento d ON d.codigo = 'LIM'", 'CROSS JOIN generate_series(1, 12) AS m (mes)',
        'ON CONFLICT (alimento_id, departamento_id, mes) DO NOTHING;', '',
        '-- 3b. Temporada de Lima deducida de los precios del GMML (solo meses con datos; criterio en la cabecera)',
        'INSERT INTO temporada (alimento_id, departamento_id, mes, nivel)',
        'SELECT a.id, d.id, x.mes, x.nivel', 'FROM (VALUES']
valores = [f'  ({q(a)}, {m}, {q(n)})' for a in sorted(niveles) for m, n in niveles[a].items()]
sql.append(',\n'.join(valores))
sql += [') AS x (alimento, mes, nivel)', 'JOIN alimento a ON a.nombre = x.alimento',
        "JOIN departamento d ON d.codigo = 'LIM'",
        'ON CONFLICT (alimento_id, departamento_id, mes) DO NOTHING;', '',
        '-- 4. Fuente',
        'INSERT INTO fuente_dato (tema, institucion, titulo, url, fecha, uso)',
        "SELECT 'Precios', 'Gran Mercado Mayorista de Lima - EMMSA (Municipalidad de Lima)',",
        f"       'Precios del dia (publicaciones de {fechas[0][8:]}/{fechas[0][5:7]} al {fechas[-1][8:]}/{fechas[-1][5:7]}/{fechas[-1][:4]})',",
        "       'https://www.tiktok.com/@gmmloficial', DATE " + q(fechas[-1]) + ",",
        f"       'Precios mayoristas por kg en Lima ({len(filas)} registros) y temporada de Lima deducida de esos precios'",
        "WHERE NOT EXISTS (SELECT 1 FROM fuente_dato WHERE url = 'https://www.tiktok.com/@gmmloficial');", '']
SALIDA.write_text('\n'.join(sql), encoding='utf-8')

print(f'{len(filas)} precios, {len(nuevos)} alimentos nuevos, {len(niveles)} con temporada deducida, '
      f'{len(OFICIAL)} con calendario oficial, imagenes encontradas: {sum(1 for a in nuevos if slug(a) in imagenes)}')
for a in sorted(niveles):
    print(' ', a, niveles[a])
print('Sin temporada en Lima:', sorted(set(categorias) - set(niveles) - set(OFICIAL)))
