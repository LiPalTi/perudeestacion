-- =====================================================================
-- Peru de Estacion - Separar el zapallo en macre, loche e italiano
-- Ejecutar una vez en Supabase: SQL Editor > New query > pegar todo > Run.
-- Se puede volver a ejecutar sin duplicar nada.
-- =====================================================================
BEGIN;

-- 1. El alimento "Zapallo" pasa a ser "Zapallo macre" (conserva su id y sus precios)
UPDATE alimento SET nombre = 'Zapallo macre'
WHERE nombre = 'Zapallo' AND NOT EXISTS (SELECT 1 FROM alimento WHERE nombre = 'Zapallo macre');

-- 2. Imagen y descripcion de las tres variedades (crea loche e italiano si no existen)
INSERT INTO alimento (nombre, categoria, descripcion, imagen_url) VALUES
  ('Zapallo macre', 'VERDURA', 'Zapallo grande de cascara verde grisacea y pulpa anaranjada; el de menor precio en el mercado mayorista.',
   'https://commons.wikimedia.org/wiki/Special:FilePath/Zapallo_macre.jpg?width=500'),
  ('Zapallo loche', 'VERDURA', 'Zapallo alargado de cascara verde con manchas, tipico de Lambayeque; de mayor precio que el macre.',
   'https://commons.wikimedia.org/wiki/Special:FilePath/Zapallo_loche.jpg?width=500'),
  ('Zapallo italiano', 'VERDURA', 'Calabacin alargado de cascara verde, tambien llamado zucchini.',
   'https://commons.wikimedia.org/wiki/Special:FilePath/Cucurbita_pepo_%27Grey_Zucchini%27_%28top%29_and_%27Black_Zucchini%27_%28bottom%29.jpg?width=500')
ON CONFLICT (nombre) DO UPDATE SET descripcion = EXCLUDED.descripcion, imagen_url = EXCLUDED.imagen_url;

-- 3. Los precios de loche e italiano pasan a su propio alimento (la variedad esta en la columna fuente)
UPDATE precio_referencia
SET alimento_id = (SELECT id FROM alimento WHERE nombre = 'Zapallo loche')
WHERE alimento_id = (SELECT id FROM alimento WHERE nombre = 'Zapallo macre') AND fuente ILIKE '%loche%';

UPDATE precio_referencia
SET alimento_id = (SELECT id FROM alimento WHERE nombre = 'Zapallo italiano')
WHERE alimento_id = (SELECT id FROM alimento WHERE nombre = 'Zapallo macre') AND fuente ILIKE '%italiano%';

-- 4. Temporada de Lima de las tres variedades, calculada con sus precios del ultimo ano:
--    mediana del mes frente al promedio de cada variedad; <= 0,92 ALTA, >= 1,08 BAJA, resto MEDIA
--    (con menos de 3 meses de datos, MEDIA)
DELETE FROM temporada t
USING alimento a, departamento d
WHERE t.alimento_id = a.id AND t.departamento_id = d.id AND d.codigo = 'LIM'
  AND a.nombre IN ('Zapallo macre', 'Zapallo loche', 'Zapallo italiano');

INSERT INTO temporada (alimento_id, departamento_id, mes, nivel)
WITH base AS (
  SELECT p.alimento_id, p.departamento_id, p.fuente, EXTRACT(MONTH FROM p.fecha)::int AS mes, p.precio_kg
  FROM precio_referencia p
  JOIN alimento a ON a.id = p.alimento_id
  JOIN departamento d ON d.id = p.departamento_id
  WHERE d.codigo = 'LIM' AND a.nombre IN ('Zapallo macre', 'Zapallo loche', 'Zapallo italiano')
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

COMMIT;

-- Resultado: cuantos precios y meses de temporada quedaron en cada variedad
SELECT a.nombre,
       (SELECT count(*) FROM precio_referencia p WHERE p.alimento_id = a.id) AS precios,
       (SELECT count(*) FROM temporada t WHERE t.alimento_id = a.id) AS meses_temporada
FROM alimento a WHERE a.nombre ILIKE 'zapallo%' ORDER BY a.nombre;
