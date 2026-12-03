#!/usr/bin/env bash
# Exporta cada tabla a docs/pruebas/datos/*.csv (lo usa el flujo "Actualizar recursos").
# Requiere PGHOST, PGUSER, PGPASSWORD y PGDATABASE de una base cargada con db/01 a db/04.
set -euo pipefail
D=docs/pruebas/datos
mkdir -p "$D"
exp() { psql -v ON_ERROR_STOP=1 -c "\copy ($2) TO '$D/$1.csv' WITH CSV HEADER"; }
exp 01_departamento "SELECT id, codigo, nombre, region_natural FROM departamento ORDER BY id"
exp 02_alimento "SELECT id, nombre, categoria, descripcion, imagen_url FROM alimento ORDER BY id"
exp 03_temporada "SELECT t.id, a.nombre AS alimento, d.codigo AS departamento, t.mes, t.nivel, t.alimento_id, t.departamento_id FROM temporada t JOIN alimento a ON a.id = t.alimento_id JOIN departamento d ON d.id = t.departamento_id ORDER BY t.id"
exp 04_precio_referencia "SELECT p.id, a.nombre AS alimento, d.codigo AS departamento, p.precio_kg, p.fecha, p.fuente, p.alimento_id, p.departamento_id FROM precio_referencia p JOIN alimento a ON a.id = p.alimento_id JOIN departamento d ON d.id = p.departamento_id ORDER BY p.id"
exp 05_consejo_conservacion "SELECT c.id, a.nombre AS alimento, c.metodo, c.descripcion, c.duracion_dias, c.alimento_id FROM consejo_conservacion c JOIN alimento a ON a.id = c.alimento_id ORDER BY c.id"
exp 06_alerta_nino "SELECT id, comunicado, fecha, estado, magnitud, vigente FROM alerta_nino ORDER BY id"
exp 07_impacto_region "SELECT i.id, i.alerta_id, d.codigo AS departamento, i.sector, i.nivel_riesgo, i.descripcion, i.departamento_id FROM impacto_region i JOIN departamento d ON d.id = i.departamento_id ORDER BY i.id"
exp 08_impacto_alimento "SELECT x.id, x.impacto_id, d.codigo AS departamento, a.nombre AS alimento, x.riesgo_alza, x.alimento_id FROM impacto_alimento x JOIN impacto_region i ON i.id = x.impacto_id JOIN departamento d ON d.id = i.departamento_id JOIN alimento a ON a.id = x.alimento_id ORDER BY x.id"
exp 09_programa_apoyo "SELECT id, nombre, entidad, url_oficial, fecha_revision FROM programa_apoyo ORDER BY id"
exp 10_requisito "SELECT r.id, p.nombre AS programa, r.orden, r.descripcion, r.programa_id FROM requisito r JOIN programa_apoyo p ON p.id = r.programa_id ORDER BY r.id"
exp 11_centro_apoyo "SELECT c.id, c.nombre, p.nombre AS programa, d.codigo AS departamento, c.direccion, c.distrito, c.telefono, c.programa_id, c.departamento_id FROM centro_apoyo c JOIN programa_apoyo p ON p.id = c.programa_id JOIN departamento d ON d.id = c.departamento_id ORDER BY c.id"
exp 12_simulacion "SELECT s.id, d.codigo AS departamento, s.adultos, s.ninos, s.adultos_mayores, s.dias, s.tipo_vivienda, s.capacidad_economica, s.kcal_total, s.costo_estimado, s.creado_en FROM simulacion s JOIN departamento d ON d.id = s.departamento_id ORDER BY s.id"
exp 13_parametro_simulador "SELECT clave, valor, descripcion FROM parametro_simulador ORDER BY clave"
exp 14_fuente_dato "SELECT id, tema, institucion, titulo, url, fecha, uso FROM fuente_dato ORDER BY id"
echo "CSV exportados en $D"
