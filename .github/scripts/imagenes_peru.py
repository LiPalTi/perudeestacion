#!/usr/bin/env python3
"""Busca en Wikimedia Commons una foto de cada alimento tomada en Peru.

Lee docs/fuentes/imagenes_peru.txt (slug|nombre|busquedas) y, si existe, docs/fuentes/imagenes_peru_elegidas.txt
(slug|numero de candidato o File:nombre), y genera:
  - frontend/public/img/alimentos/<slug>.jpg
  - docs/fuentes/imagenes_peru.tsv          (slug, nombre, archivo elegido, busqueda usada)
  - docs/supabase/imagenes_peru.sql         (UPDATE de imagen_url para ejecutar en Supabase)
  - docs/fuentes/revision_imagenes/*.jpg    (hojas con los candidatos numerados, para revisar)
Solo acepta fotos JPEG; descarta dibujos, laminas botanicas, mapas y sellos.
"""
import io
import json
import os
import re
import sys
import time
import urllib.parse
import urllib.request

from PIL import Image, ImageDraw, ImageFont

UA = 'PeruDeEstacion/1.0 (proyecto academico UPN; https://github.com/LiPalTi/perudeestacion)'
API = 'https://commons.wikimedia.org/w/api.php'
DEST = 'frontend/public/img/alimentos'
REVISION = 'docs/fuentes/revision_imagenes'
EXCLUIR = re.compile(
    r'drawing|dibujo|illustrat|ilustraci|k[oö]hler|koehler|botanical|plate|l[aá]mina|painting|pintura|stamp|sello|'
    r'\bmap\b|mapa|logo|icon|herbari|specimen|esp[eé]cimen|clipart|cartoon|svg|diagram|poster|afiche|watercolou?r|acuarela',
    re.I)
PLATOS = re.compile(
    r'rellen|ceviche|cebiche|guiso|sopa|soup|aguadito|chicha|jugo|juice|pastel|cake|torta|salsa|hervid|majado|'
    r'cheesecake|suspiro|helado|ice cream|mermelada|jam\b|sauce|festival|concurso|\bcon\b|\bwith\b|flower|flor\b|'
    r'blossom|seedling|plant[ae]? |logo|bottle|botella|pisco|vino|wine|encurtid|pickled|dish|plato|recipe|receta', re.I)
CANDIDATOS = 8


def pedir(params):
    url = API + '?' + urllib.parse.urlencode(params)
    for intento in range(4):
        try:
            req = urllib.request.Request(url, headers={'User-Agent': UA})
            with urllib.request.urlopen(req, timeout=30) as r:
                return json.load(r)
        except Exception as e:  # noqa: BLE001
            print('  reintento', intento + 1, e, file=sys.stderr)
            time.sleep(2 + intento * 3)
    return {}


def buscar(consulta):
    datos = pedir({
        'action': 'query', 'format': 'json', 'generator': 'search', 'gsrnamespace': 6,
        'gsrsearch': f'{consulta} filemime:image/jpeg', 'gsrlimit': 20,
        'prop': 'imageinfo', 'iiprop': 'url|size|extmetadata', 'iiurlwidth': 500,
        'iiextmetadatafilter': 'ImageDescription|Categories',
    })
    paginas = sorted(datos.get('query', {}).get('pages', {}).values(), key=lambda p: p.get('index', 99))
    salida = []
    for p in paginas:
        info = (p.get('imageinfo') or [{}])[0]
        meta = info.get('extmetadata', {})
        texto = ' '.join([p['title'], meta.get('ImageDescription', {}).get('value', ''),
                          meta.get('Categories', {}).get('value', '')])
        w, h = info.get('width', 0), info.get('height', 0)
        if not info.get('thumburl') or w < 400 or h < 300 or not (0.5 <= w / max(h, 1) <= 2.2):
            continue
        if EXCLUIR.search(texto) or PLATOS.search(p['title']):
            continue
        salida.append({'archivo': p['title'].removeprefix('File:'), 'thumb': info['thumburl']})
    return salida


def info_archivo(nombre):
    datos = pedir({'action': 'query', 'format': 'json', 'titles': 'File:' + nombre,
                   'prop': 'imageinfo', 'iiprop': 'url', 'iiurlwidth': 500})
    pag = next(iter(datos.get('query', {}).get('pages', {}).values()), {})
    info = (pag.get('imageinfo') or [{}])[0]
    return {'archivo': nombre, 'thumb': info['thumburl']} if info.get('thumburl') else None


def descargar(url):
    for intento in range(4):
        try:
            req = urllib.request.Request(url, headers={'User-Agent': UA})
            with urllib.request.urlopen(req, timeout=60) as r:
                im = Image.open(io.BytesIO(r.read())).convert('RGB')
            im.thumbnail((500, 500))
            return im
        except Exception as e:  # noqa: BLE001
            print('  reintento descarga', intento + 1, e, file=sys.stderr)
            time.sleep(3 + intento * 5)
    return None


def cuadro(im, lado):
    im = im.copy()
    w, h = im.size
    m = min(w, h)
    im = im.crop(((w - m) // 2, (h - m) // 2, (w - m) // 2 + m, (h - m) // 2 + m))
    return im.resize((lado, lado))


def main():
    elegidas = {}
    if os.path.exists('docs/fuentes/imagenes_peru_elegidas.txt'):
        for linea in open('docs/fuentes/imagenes_peru_elegidas.txt', encoding='utf-8'):
            linea = linea.strip()
            if linea and not linea.startswith('#'):
                slug, valor = [x.strip() for x in linea.split('|', 1)]
                elegidas[slug] = valor

    # Si docs/fuentes/imagenes_peru_solo.txt lista slugs, solo se procesan esos y se conservan los demas.
    solo = set()
    if os.path.exists('docs/fuentes/imagenes_peru_solo.txt'):
        solo = {l.strip() for l in open('docs/fuentes/imagenes_peru_solo.txt', encoding='utf-8')
                if l.strip() and not l.startswith('#')}

    os.makedirs(REVISION, exist_ok=True)
    for f in os.listdir(REVISION):
        os.remove(os.path.join(REVISION, f))

    filas, hojas, resumen, lista_candidatos = [], [], [], []
    fuente = ImageFont.load_default()
    for linea in open('docs/fuentes/imagenes_peru.txt', encoding='utf-8'):
        linea = linea.strip()
        if not linea or linea.startswith('#'):
            continue
        slug, nombre, terminos = linea.split('|')
        if solo and slug not in solo:
            continue
        terminos = [t.strip() for t in terminos.split(';')]
        candidatos, vistos, usada = [], set(), ''
        for con_peru in (True, False):
            for t in terminos:
                if len(candidatos) >= CANDIDATOS:
                    break
                consulta = f'intitle:"{t}" Peru' if con_peru else f'intitle:"{t}"'
                for c in buscar(consulta):
                    if c['archivo'] not in vistos and len(candidatos) < CANDIDATOS:
                        vistos.add(c['archivo'])
                        c['peru'] = con_peru
                        candidatos.append(c)
                time.sleep(0.4)
        usada = 'Peru' if candidatos and candidatos[0]['peru'] else 'sin Peru'
        eleccion = elegidas.get(slug, '1')
        if eleccion == 'mantener':
            elegido = None
        elif eleccion.startswith('File:'):
            elegido = info_archivo(eleccion.removeprefix('File:'))
        else:
            n = int(eleccion) - 1
            elegido = candidatos[n] if 0 <= n < len(candidatos) else None
        if elegido:
            usada = 'Peru' if elegido.get('peru', True) else 'sin Peru'
        imagenes = []
        for c in candidatos[:CANDIDATOS]:
            imagenes.append((descargar(c['thumb']), c['peru']))
            time.sleep(0.3)
        if elegido:
            im = descargar(elegido['thumb'])
            if im:
                im.save(f'{DEST}/{slug}.jpg', quality=85)
                filas.append((slug, nombre, elegido['archivo'], usada))
                print(f'OK    {slug:20} <- {elegido["archivo"]}')
            else:
                print(f'FALLO {slug:20} (descarga)')
        else:
            print(f'SIN   {slug:20} (se mantiene la imagen actual)')
        resumen.append((slug, elegido['archivo'] if elegido else '-', imagenes))
        lista_candidatos += [f'{slug}|{k + 1}|File:{c["archivo"]}' for k, c in enumerate(candidatos)]

    # Hojas de revision: 12 alimentos por hoja; P = foto encontrada con Peru en la busqueda.
    lado, alto_fila = 130, 146
    for i in range(0, len(resumen), 12):
        bloque = resumen[i:i + 12]
        hoja = Image.new('RGB', (150 + CANDIDATOS * (lado + 8), alto_fila * len(bloque)), 'white')
        d = ImageDraw.Draw(hoja)
        for j, (slug, archivo, imagenes) in enumerate(bloque):
            y = j * alto_fila
            d.text((6, y + 80), slug, fill='black', font=fuente)
            for k, (im, peru) in enumerate(imagenes):
                x = 150 + k * (lado + 8)
                if im:
                    hoja.paste(cuadro(im, lado), (x, y + 4))
                d.rectangle((x, y + 4, x + 34, y + 20), fill='darkred' if peru else 'black')
                d.text((x + 4, y + 6), f'{k + 1}{"P" if peru else ""}', fill='white', font=fuente)
        hoja.save(f'{REVISION}/hoja_{i // 12 + 1:02d}.jpg', quality=80)

    with open(f'{REVISION}/candidatos.txt', 'w', encoding='utf-8') as f:
        f.write('\n'.join(lista_candidatos) + '\n')
    if solo and os.path.exists('docs/fuentes/imagenes_peru.tsv'):
        nuevas = {f[0] for f in filas}
        previas = [tuple(l.rstrip('\n').split('\t')) for l in open('docs/fuentes/imagenes_peru.tsv', encoding='utf-8')][1:]
        filas = [f for f in previas if f[0] not in nuevas and f[0] not in solo] + filas
    with open('docs/fuentes/imagenes_peru.tsv', 'w', encoding='utf-8') as f:
        f.write('slug\tnombre\tarchivo_commons\tbusqueda\n')
        for fila in filas:
            f.write('\t'.join(fila) + '\n')

    valores = ',\n'.join(
        "  ('{}', 'https://commons.wikimedia.org/wiki/Special:FilePath/{}?width=500')".format(
            nombre.replace("'", "''"), urllib.parse.quote(archivo.replace(' ', '_')).replace("'", "''"))
        for _, nombre, archivo, _ in filas)
    with open('docs/supabase/imagenes_peru.sql', 'w', encoding='utf-8') as f:
        f.write(
            '-- Reemplaza la imagen de cada alimento por una foto real del producto (de Peru cuando existe una buena).\n'
            '-- Ejecutar en Supabase: SQL Editor > New query > pegar todo > Run.\n'
            'UPDATE alimento a\nSET imagen_url = x.url\nFROM (VALUES\n' + valores + '\n) AS x (nombre, url)\n'
            "WHERE lower(translate(a.nombre, 'áéíóúñÁÉÍÓÚÑ', 'aeiounAEIOUN'))\n"
            "    = lower(translate(x.nombre, 'áéíóúñÁÉÍÓÚÑ', 'aeiounAEIOUN'))\n"
            'RETURNING a.nombre, a.imagen_url;\n')
    print(f'\n{len(filas)} imagenes elegidas de {len(resumen)} alimentos')


if __name__ == '__main__':
    main()
