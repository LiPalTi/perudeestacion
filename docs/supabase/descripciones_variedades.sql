-- Agrega a la descripcion de cada alimento las variedades con precio en el mercado mayorista de Lima.
-- Una sola variedad: "Variedad en el mercado de Lima: X."; varias: "Variedades en el mercado de Lima: X, Y."
-- Reemplaza la lista anterior si ya existia, asi que se puede ejecutar cuantas veces se quiera.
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
