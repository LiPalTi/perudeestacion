#!/usr/bin/env bash
# Une el reinicio y los scripts db/01 a db/05 en un solo archivo para pegar en el SQL Editor de Supabase.
# Uso: bash docs/supabase/generar_script.sh   (lo ejecuta tambien la integracion continua para validarlo)
set -euo pipefail
cd "$(dirname "$0")/../.."
S=docs/supabase/actualizar_datos_supabase.sql
{
  echo "-- ====================================================================="
  echo "-- Peru de Estacion - Actualizar TODOS los datos en Supabase"
  echo "-- Pegar completo en Supabase > SQL Editor > New query > Run."
  echo "-- Borra las 15 tablas del proyecto y las vuelve a crear con los datos de db/01 a db/05"
  echo "-- (fuentes oficiales y precios del Gran Mercado Mayorista de Lima)."
  echo "-- Despues reinicia la API (en Render: Manual Deploy > Restart service) para que vuelva"
  echo "-- a crear el usuario administrador. Generado por docs/supabase/generar_script.sh"
  echo "-- ====================================================================="
  echo "BEGIN;"
  grep -v '^--' docs/pruebas/reiniciar_datos.sql
  for f in 01_esquema 02_datos_iniciales 03_simulaciones_prueba 04_fuentes 05_lima_gmml; do
    echo; echo "-- ===== db/$f.sql ====="
    cat "src/main/resources/db/$f.sql"
  done
  echo; echo "COMMIT;"
} > "$S"
echo "Generado $S ($(wc -c < "$S") bytes)"
