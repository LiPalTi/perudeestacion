#!/usr/bin/env bash
# Descarga las imagenes de Wikimedia Commons a frontend/public/img (copia local por si el enlace externo falla).
# Lo usa el flujo "Actualizar recursos". Cada linea: nombre-de-archivo-local | archivo en Commons.
set -euo pipefail
UA="PeruDeEstacion/1.0 (proyecto academico UPN; https://github.com/LiPalTi/perudeestacion)"
DEST=frontend/public/img/alimentos
mkdir -p "$DEST"
fallos=0
bajar() { # $1 destino, $2 archivo en Commons, $3 ancho
  local url="https://commons.wikimedia.org/wiki/Special:FilePath/$2?width=$3"
  if curl -fsSL -A "$UA" --retry 2 -o "$1.tmp" "$url" && file --mime-type -b "$1.tmp" | grep -q '^image/'; then
    mv "$1.tmp" "$1"; echo "OK    $1  <- $2"
  else
    rm -f "$1.tmp"; echo "FALLO $1  <- $2"; fallos=$((fallos+1))
  fi
}
while IFS='|' read -r local commons; do
  [ -z "$local" ] && continue
  bajar "$DEST/$local.jpg" "$commons" 500
done <<'LISTA'
mango|Mangos_-_single_and_halved.jpg
limon|Key_lime.jpg
platano|A_bunch_of_bananas.jpg
uva|Table_grapes_on_white.jpg
tomate|Solanum_lycopersicum_-_Fruits.jpg
cebolla-roja|Red_onions.jpg
zanahoria|Fresh_orange_carrots.jpg
papa-amarilla|Papa_amarilla.jpg
camote|Camote_tuber.jpg
yuca|Yuca_(Manihot_esculenta).jpg
bonito|Sarda_chiliensis.jpg
perico|Dolphinfish_(Coryphaena_hippurus).jpg
palta|Avocado_Hass_-_single_and_halved.jpg
mandarina|Mandarin_Oranges_(Citrus_Reticulata).jpg
arandano|Blueberries.jpg
LISTA
bajar frontend/public/img/portada.jpg "Mercado_in_Urubamba,_Per%C3%BA.jpg" 1280
echo "Imagenes con fallo: $fallos"
