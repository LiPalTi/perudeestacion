-- Alimentos de Lima cuyas variedades tienen precios muy distintos (la mas cara cuesta 1,5 veces o mas que la mas barata).
-- Son candidatos a separarse en alimentos distintos, como se hizo con el zapallo. Solo consulta; no cambia nada.
WITH v AS (
  SELECT a.nombre AS alimento,
         lower(trim(regexp_replace(p.fuente, '^(GMML|EMMSA): | \(fecha inferida\)', '', 'g'))) AS variedad,
         percentile_cont(0.5) WITHIN GROUP (ORDER BY p.precio_kg) AS mediana,
         count(*) AS precios
  FROM precio_referencia p
  JOIN alimento a ON a.id = p.alimento_id
  JOIN departamento d ON d.id = p.departamento_id
  WHERE d.codigo = 'LIM' AND p.fecha >= CURRENT_DATE - INTERVAL '365 days'
  GROUP BY 1, 2
)
SELECT alimento,
       count(*) AS variedades,
       round((max(mediana) / min(mediana))::numeric, 1) AS veces,
       string_agg(variedad || ': S/ ' || round(mediana::numeric, 2) || ' (' || precios || ' precios)', ' | ' ORDER BY mediana) AS detalle
FROM v
GROUP BY alimento
HAVING count(*) > 1 AND max(mediana) / min(mediana) >= 1.5
ORDER BY veces DESC;
