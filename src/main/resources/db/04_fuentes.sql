-- =====================================================================
-- Peru de Estacion - Fuentes de los datos
-- La aplicacion ejecuta este script al arrancar si la tabla fuente_dato no existe
-- (tambien en una base que ya tenia datos). Se puede correr a mano en el SQL Editor de Supabase.
-- =====================================================================
CREATE TABLE IF NOT EXISTS fuente_dato (
    id           BIGSERIAL PRIMARY KEY,
    tema         VARCHAR(40)  NOT NULL,
    institucion  VARCHAR(120) NOT NULL,
    titulo       VARCHAR(250) NOT NULL,
    url          VARCHAR(400) NOT NULL,
    fecha        DATE,
    uso          VARCHAR(300) NOT NULL
);

INSERT INTO fuente_dato (tema, institucion, titulo, url, fecha, uso)
SELECT x.tema, x.institucion, x.titulo, x.url, x.fecha, x.uso
FROM (VALUES
  ('El Nino', 'ENFEN (IMARPE, SENAMHI, DHN, IGP, ANA, INDECI)', 'Comunicado Oficial ENFEN N.o 20-2026',
   'https://enfen.imarpe.gob.pe/downloads/comunicados/', DATE '2026-11-13',
   'Alerta de El Nino Costero de magnitud extraordinaria hasta febrero de 2027 e impactos en Tumbes, Piura, Lambayeque y Lima'),
  ('Temporadas', 'MIDAGRI (diario oficial El Peruano)', 'Midagri presenta calendario de cosecha de 17 productos claves para la planificacion comercial',
   'https://elperuano.pe/noticia/285391-midagri-presenta-calendario-de-cosecha-de-17-productos-claves-para-la-planificacion-comercial', DATE '2025-12-22',
   'Meses de cosecha de mango, uva de mesa, limon, mandarina, palta, arandano y cebolla, y sus regiones'),
  ('Temporadas', 'Diario oficial El Peruano', 'Peru: cuna de la papa y tesoro alimentario mundial',
   'https://www.elperuano.pe/noticia/244319-peru-cuna-de-la-papa-y-tesoro-alimentario-mundial', DATE '2024-05-27',
   'Campana grande de papa (siembra desde agosto, cosecha hasta junio) y departamentos productores'),
  ('Temporadas', 'PRODUCE (Actualidad Ambiental)', 'Inicia la temporada de pesca del perico: del 1 de octubre al 30 de abril',
   'https://www.actualidadambiental.pe/inicia-la-temporada-de-pesca-del-perico-del-1-de-octubre-al-30-de-abril/', DATE '2024-10-01',
   'Temporada de pesca del perico segun la RM 245-2014-PRODUCE'),
  ('Regiones', 'MIDAGRI (Agraria.pe)', 'Piura concentra el 63 % de la produccion nacional de limon',
   'https://agraria.pe/noticias/piura-concentra-el-63-de-la-produccion-nacional-de-limon-y-e-43419', DATE '2026-11-05',
   'Region principal del limon'),
  ('Regiones', 'MIDAGRI (diario oficial El Peruano)', 'Midagri: productores de Tumbes comercializan 16 toneladas de limon para la agroindustria',
   'https://elperuano.pe/noticia/297533-midagri-productores-de-tumbes-comercializan-16-toneladas-de-limon-para-la-agroindustria', NULL,
   'Tumbes como region productora de limon'),
  ('Regiones', 'MIDAGRI (Diario Correo)', 'Ica lidera la produccion y exportacion de mandarinas en el Peru',
   'https://diariocorreo.pe/edicion/ica/ica-lidera-la-produccion-y-exportacion-de-mandarinas-en-el-peru-noticia/', DATE '2026-06-18',
   'Lima (54 %) e Ica (28 %) en la produccion de mandarina'),
  ('Regiones', 'MIDAGRI (Agraria.pe)', 'Produccion peruana de palta alcanzo las 1 227 819 toneladas',
   'https://agraria.pe/noticias/produccion-peruana-de-palta-alcanzo-las-1-227-819-toneladas--42924', DATE '2026-08-24',
   'Principales regiones productoras de palta'),
  ('Precios', 'MIDAGRI (Agencia Andina)', 'Conoce los precios de los productos de primera necesidad en mercados mayoristas de Lima',
   'https://andina.pe/agencia/noticia-conoce-los-precios-los-productos-primera-necesidad-mercados-mayoristas-lima-1074905.aspx', DATE '2026-05-13',
   'Precios mayoristas por kg en el Gran Mercado Mayorista de Lima y el Mercado de Frutas N.o 2'),
  ('Precios', 'MIDAGRI (Agencia Andina)', 'Conoce los precios de los productos de primera necesidad en mercados mayoristas de Lima',
   'https://andina.pe/agencia/noticia-conoce-los-precios-los-productos-primera-necesidad-mercados-mayoristas-lima-1076550.aspx', DATE '2026-05-25',
   'Precios mayoristas por kg en el Gran Mercado Mayorista de Lima y el Mercado de Frutas N.o 2'),
  ('Precios', 'INEI (Agencia Andina)', 'INEI: precios al consumidor de Lima Metropolitana subieron 1,08 % en noviembre de 2026',
   'https://andina.pe/agencia/noticia-inei-precios-al-consumidor-lima-metropolitana-subieron-108-noviembre-2026-1102119.aspx', DATE '2026-12-01',
   'Tendencia reciente: zanahoria +65,56 %, bonito +24,09 %, tomate -4,81 % en noviembre de 2026'),
  ('Imagenes', 'Wikimedia Commons', 'Fotografias de alimentos con licencias libres',
   'https://commons.wikimedia.org/', NULL,
   'Imagenes de los alimentos; autor y licencia en la pagina de cada archivo')
) AS x (tema, institucion, titulo, url, fecha, uso)
WHERE NOT EXISTS (SELECT 1 FROM fuente_dato);
