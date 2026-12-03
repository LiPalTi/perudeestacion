#!/usr/bin/env bash
# Para cada alimento de docs/fuentes/articulos_wikipedia.txt busca la imagen principal del articulo de
# Wikipedia (API pageimages), la descarga de Wikimedia Commons a frontend/public/img/alimentos/<slug>.jpg
# y anota el archivo de Commons en docs/fuentes/imagenes_wikipedia.tsv (lo usa generar_sql_lima.py).
set -euo pipefail
UA="PeruDeEstacion/1.0 (proyecto academico UPN; https://github.com/LiPalTi/perudeestacion)"
DEST=frontend/public/img/alimentos
SALIDA=docs/fuentes/imagenes_wikipedia.tsv
: > "$SALIDA"
grep -v '^#' docs/fuentes/articulos_wikipedia.txt | while IFS='|' read -r slug articulo; do
  [ -z "$slug" ] && continue
  archivo=$(curl -fsS -A "$UA" -G "https://en.wikipedia.org/w/api.php" \
      --data-urlencode "action=query" --data-urlencode "format=json" --data-urlencode "redirects=1" \
      --data-urlencode "prop=pageimages" --data-urlencode "piprop=name" --data-urlencode "pilicense=free" \
      --data-urlencode "titles=$articulo" \
    | python3 -c "import json,sys; p=json.load(sys.stdin)['query']['pages']; print(next(iter(p.values())).get('pageimage',''))" || true)
  if [ -z "$archivo" ]; then echo "SIN IMAGEN $slug ($articulo)"; printf '%s\t\t%s\n' "$slug" "$articulo" >> "$SALIDA"; continue; fi
  url="https://commons.wikimedia.org/wiki/Special:FilePath/$(python3 -c "import urllib.parse,sys; print(urllib.parse.quote(sys.argv[1]))" "$archivo")?width=500"
  if curl -fsSL -A "$UA" --retry 2 -o "$DEST/$slug.tmp" "$url" && file --mime-type -b "$DEST/$slug.tmp" | grep -q '^image/'; then
    python3 -c "
from PIL import Image; import sys
im=Image.open(sys.argv[1]).convert('RGB'); im.thumbnail((500,500)); im.save(sys.argv[2], quality=85)" "$DEST/$slug.tmp" "$DEST/$slug.jpg"
    rm -f "$DEST/$slug.tmp"; echo "OK    $slug <- $archivo"
    printf '%s\t%s\t%s\n' "$slug" "$archivo" "$articulo" >> "$SALIDA"
  else
    rm -f "$DEST/$slug.tmp"; echo "FALLO $slug <- $archivo"; printf '%s\t\t%s\n' "$slug" "$articulo" >> "$SALIDA"
  fi
  sleep 0.3
done
