-- =====================================================================
-- Peru de Estacion - Separar la papa (blanca y nativa) y el ajo pelado,
-- y poner en cada alimento las variedades que incluye.
-- Ejecutar una vez en Supabase: SQL Editor > New query > pegar todo > Run.
-- Se puede volver a ejecutar sin duplicar nada.
-- =====================================================================
BEGIN;

-- 1. "Papa" pasa a ser "Papa blanca" (conserva su id y sus precios)
UPDATE alimento SET nombre = 'Papa blanca'
WHERE nombre = 'Papa' AND NOT EXISTS (SELECT 1 FROM alimento WHERE nombre = 'Papa blanca');

-- 2. Imagen de los alimentos nuevos o separados (crea Papa nativa y Ajo pelado si no existen)
INSERT INTO alimento (nombre, categoria, descripcion, imagen_url) VALUES
  ('Papa blanca', 'TUBERCULO', NULL, 'https://commons.wikimedia.org/wiki/Special:FilePath/Hillview_Farms_white_potatoes.jpg?width=500'),
  ('Papa nativa', 'TUBERCULO', NULL, 'https://commons.wikimedia.org/wiki/Special:FilePath/Peru_-_Cusco_107_-_Peruvian_papas_%287360326900%29.jpg?width=500'),
  ('Ajo pelado', 'VERDURA', NULL, 'https://commons.wikimedia.org/wiki/Special:FilePath/Peeled_garlic.JPG?width=500')
ON CONFLICT (nombre) DO UPDATE SET imagen_url = EXCLUDED.imagen_url;

-- 3. Mover los precios a su alimento (la variedad esta en la columna fuente)
UPDATE precio_referencia
SET alimento_id = (SELECT id FROM alimento WHERE nombre = 'Papa nativa')
WHERE alimento_id = (SELECT id FROM alimento WHERE nombre = 'Papa blanca')
  AND fuente ~* '(huayro|peruanita|huamantanga|negra|nativa|color)';

UPDATE precio_referencia
SET alimento_id = (SELECT id FROM alimento WHERE nombre = 'Ajo pelado')
WHERE alimento_id = (SELECT id FROM alimento WHERE nombre = 'Ajo') AND fuente ILIKE '%pelado%';

-- 4. Temporada de Lima de estos alimentos, calculada con sus precios del ultimo ano:
--    mediana del mes frente al promedio de cada variedad; <= 0,92 ALTA, >= 1,08 BAJA, resto MEDIA
--    (con menos de 3 meses de datos, MEDIA)
DELETE FROM temporada t
USING alimento a, departamento d
WHERE t.alimento_id = a.id AND t.departamento_id = d.id AND d.codigo = 'LIM'
  AND a.nombre IN ('Papa blanca', 'Papa nativa', 'Ajo', 'Ajo pelado');

INSERT INTO temporada (alimento_id, departamento_id, mes, nivel)
WITH base AS (
  SELECT p.alimento_id, p.departamento_id, p.fuente, EXTRACT(MONTH FROM p.fecha)::int AS mes, p.precio_kg
  FROM precio_referencia p
  JOIN alimento a ON a.id = p.alimento_id
  JOIN departamento d ON d.id = p.departamento_id
  WHERE d.codigo = 'LIM' AND a.nombre IN ('Papa blanca', 'Papa nativa', 'Ajo', 'Ajo pelado')
    AND p.fecha >= CURRENT_DATE - INTERVAL '365 days'
), medianas AS (
  SELECT alimento_id, departamento_id, fuente, mes,
         percentile_cont(0.5) WITHIN GROUP (ORDER BY precio_kg) AS mediana
  FROM base GROUP BY alimento_id, departamento_id, fuente, mes
), indices AS (
  SELECT alimento_id, departamento_id, mes,
         mediana / avg(mediana) OVER (PARTITION BY alimento_id, fuente) AS indice
  FROM medianas
), meses AS (
  SELECT alimento_id, departamento_id, mes, avg(indice) AS indice,
         count(*) OVER (PARTITION BY alimento_id) AS n_meses
  FROM indices GROUP BY alimento_id, departamento_id, mes
)
SELECT alimento_id, departamento_id, mes,
       CASE WHEN n_meses < 3 THEN 'MEDIA' WHEN indice <= 0.92 THEN 'ALTA' WHEN indice >= 1.08 THEN 'BAJA' ELSE 'MEDIA' END
FROM meses;

-- 5. Descripcion de cada alimento con sus variedades en el mercado de Lima
--    (una sola: "Variedad en el mercado de Lima: X."; varias: "Variedades en el mercado de Lima: X, Y.")
WITH v AS (
  SELECT DISTINCT ON (p.alimento_id, lower(x.nombre)) p.alimento_id, x.nombre
  FROM precio_referencia p
  JOIN departamento d ON d.id = p.departamento_id AND d.codigo = 'LIM'
  CROSS JOIN LATERAL (
    SELECT upper(left(s.t, 1)) || lower(substr(s.t, 2)) AS nombre
    FROM (SELECT trim(regexp_replace(regexp_replace(p.fuente, '^(GMML|EMMSA): ', ''), '\s*\(.*$', '')) AS t) s
  ) x
  WHERE p.fuente ~ '^(GMML|EMMSA): '
  ORDER BY p.alimento_id, lower(x.nombre)
), l AS (
  SELECT alimento_id, count(*) AS n, string_agg(nombre, ', ' ORDER BY nombre) AS lista
  FROM v GROUP BY alimento_id
)
UPDATE alimento a
SET descripcion = trim(
  regexp_replace(coalesce(a.descripcion, ''),
                 '\s*Variedad(es)? (en el mercado (mayorista|de Lima)|con precio en el GMML):.*$', '')
  || CASE WHEN l.n = 1 THEN ' Variedad en el mercado de Lima: ' ELSE ' Variedades en el mercado de Lima: ' END
  || l.lista || '.')
FROM l
WHERE l.alimento_id = a.id;

COMMIT;

-- Resultado: variedades de cada alimento
SELECT nombre, descripcion FROM alimento ORDER BY nombre;
