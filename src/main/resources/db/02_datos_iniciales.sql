-- =====================================================================
-- Peru de Estacion - Datos iniciales
-- Ejecutar DESPUES de 01_esquema.sql, en Supabase > SQL Editor.
-- Los datos provienen de fuentes oficiales; el detalle de cada fuente esta en la tabla
-- fuente_dato (db/04_fuentes.sql) y en la pagina Fuentes de la aplicacion.
-- =====================================================================

-- 24 departamentos + Provincia Constitucional del Callao (region natural predominante)
INSERT INTO departamento (codigo, nombre, region_natural) VALUES
('AMA','Amazonas','SELVA'), ('ANC','Ancash','SIERRA'), ('APU','Apurimac','SIERRA'),
('ARE','Arequipa','SIERRA'), ('AYA','Ayacucho','SIERRA'), ('CAJ','Cajamarca','SIERRA'),
('CAL','Callao','COSTA'), ('CUS','Cusco','SIERRA'), ('HUV','Huancavelica','SIERRA'),
('HUC','Huanuco','SIERRA'), ('ICA','Ica','COSTA'), ('JUN','Junin','SIERRA'),
('LAL','La Libertad','COSTA'), ('LAM','Lambayeque','COSTA'), ('LIM','Lima','COSTA'),
('LOR','Loreto','SELVA'), ('MDD','Madre de Dios','SELVA'), ('MOQ','Moquegua','SIERRA'),
('PAS','Pasco','SIERRA'), ('PIU','Piura','COSTA'), ('PUN','Puno','SIERRA'),
('SAM','San Martin','SELVA'), ('TAC','Tacna','COSTA'), ('TUM','Tumbes','COSTA'),
('UCA','Ucayali','SELVA');

-- Alimentos. Las imagenes son de Wikimedia Commons (licencias libres; autor y licencia en la pagina de cada archivo).
-- Si una imagen no carga, el frontend usa frontend/public/img/alimentos/<nombre>.jpg y luego un dibujo de reemplazo.
INSERT INTO alimento (nombre, categoria, descripcion, imagen_url) VALUES
('Mango','FRUTA','Fruta tropical; Piura y Lambayeque concentran la cosecha (MIDAGRI).','https://commons.wikimedia.org/wiki/Special:FilePath/Mangos_-_single_and_halved.jpg?width=500'),
('Limon','FRUTA','Citrico de uso diario; Piura concentra cerca del 63 % de la produccion nacional.','https://commons.wikimedia.org/wiki/Special:FilePath/Key_lime.jpg?width=500'),
('Platano','FRUTA','Fruta de cosecha continua en costa norte y selva.','https://commons.wikimedia.org/wiki/Special:FilePath/A_bunch_of_bananas.jpg?width=500'),
('Uva','FRUTA','Uva de mesa de Ica, Piura, Lambayeque y La Libertad (MIDAGRI).','https://commons.wikimedia.org/wiki/Special:FilePath/Table_grapes_on_white.jpg?width=500'),
('Tomate','VERDURA','Hortaliza de alta rotacion en mercados.','https://commons.wikimedia.org/wiki/Special:FilePath/Solanum_lycopersicum_-_Fruits.jpg?width=500'),
('Cebolla roja','VERDURA','Hortaliza basica; Ica, Arequipa y La Libertad concentran la cosecha (MIDAGRI).','https://commons.wikimedia.org/wiki/Special:FilePath/Red_onions.jpg?width=500'),
('Zanahoria','VERDURA','Hortaliza de raiz.','https://commons.wikimedia.org/wiki/Special:FilePath/Fresh_orange_carrots.jpg?width=500'),
('Papa amarilla','TUBERCULO','Tuberculo andino; campana grande con siembra desde agosto y cosecha hasta junio.','https://commons.wikimedia.org/wiki/Special:FilePath/Papa_amarilla.jpg?width=500'),
('Camote','TUBERCULO','Tuberculo de costa.','https://commons.wikimedia.org/wiki/Special:FilePath/Camote_tuber.jpg?width=500'),
('Yuca','TUBERCULO','Raiz de selva y costa norte.','https://commons.wikimedia.org/wiki/Special:FilePath/Cassava_root_(4626690699).jpg?width=500'),
('Bonito','PESCADO','Pescado azul del litoral.','https://commons.wikimedia.org/wiki/Special:FilePath/Sarda_sarda_1.jpg?width=500'),
('Perico','PESCADO','Pesca artesanal; temporada del 1 de octubre al 30 de abril (RM 245-2014-PRODUCE).','https://commons.wikimedia.org/wiki/Special:FilePath/Dolphinfish_(Coryphaena_hippurus).jpg?width=500'),
('Palta','FRUTA','La Libertad, Lima, Ica y Ancash entre las principales regiones productoras (MIDAGRI).','https://commons.wikimedia.org/wiki/Special:FilePath/Avocado_Hass_-_single_and_halved.jpg?width=500'),
('Mandarina','FRUTA','Lima (54 %) e Ica (28 %) concentran la produccion nacional (MIDAGRI, 2025).','https://commons.wikimedia.org/wiki/Special:FilePath/Mandarin_Oranges_(Citrus_Reticulata).jpg?width=500'),
('Arandano','FRUTA','La Libertad, Lambayeque y Ancash concentran la cosecha (MIDAGRI).','https://commons.wikimedia.org/wiki/Special:FilePath/Blueberries.jpg?width=500');

-- =====================================================================
-- Temporadas por departamento (fuentes en la tabla fuente_dato, script 04_fuentes.sql).
-- Criterio: ALTA = meses de cosecha o de pesca que indica la fuente; MEDIA = mes anterior y
-- posterior a ese periodo (transicion, criterio del proyecto); BAJA = resto del anio.
-- Solo se registran los departamentos que la fuente nombra como productores.
-- Tomate, zanahoria, camote, yuca, platano y bonito no tienen calendario oficial publicado:
-- quedan en el catalogo (con precio) pero sin temporada hasta contar con una fuente.
-- =====================================================================
INSERT INTO temporada (alimento_id, departamento_id, mes, nivel)
SELECT a.id, d.id, m.mes,
       CASE WHEN m.mes = ANY (x.alta) THEN 'ALTA'
            WHEN m.mes = ANY (x.media) THEN 'MEDIA' ELSE 'BAJA' END
FROM (VALUES
        -- MIDAGRI, calendario de cosecha (dic. 2025): enero-marzo y noviembre-diciembre; Piura y Lambayeque
        ('Mango',         ARRAY['PIU','LAM'],                         ARRAY[1,2,3,11,12],          ARRAY[4,10]),
        -- MIDAGRI: uva de mesa enero-marzo y setiembre-diciembre; Ica, Piura, Lambayeque y La Libertad
        ('Uva',           ARRAY['ICA','PIU','LAM','LAL'],             ARRAY[1,2,3,9,10,11,12],     ARRAY[4,8]),
        -- MIDAGRI: limon febrero-setiembre; Piura (63 % de la produccion) y Tumbes
        ('Limon',         ARRAY['PIU','TUM'],                         ARRAY[2,3,4,5,6,7,8,9],      ARRAY[1,10]),
        -- MIDAGRI: mandarina febrero-setiembre; Lima e Ica
        ('Mandarina',     ARRAY['LIM','ICA'],                         ARRAY[2,3,4,5,6,7,8,9],      ARRAY[1,10]),
        -- MIDAGRI: palta febrero-mayo y setiembre-diciembre; La Libertad, Lima, Ica y Ancash
        ('Palta',         ARRAY['LAL','LIM','ICA','ANC'],             ARRAY[2,3,4,5,9,10,11,12],   ARRAY[1,6,8]),
        -- MIDAGRI: arandano agosto-marzo; La Libertad, Lambayeque y Ancash
        ('Arandano',      ARRAY['LAL','LAM','ANC'],                   ARRAY[8,9,10,11,12,1,2,3],   ARRAY[4,7]),
        -- MIDAGRI: cebolla en los meses centrales del anio (mayo-agosto); Ica, Arequipa y La Libertad
        ('Cebolla roja',  ARRAY['ICA','ARE','LAL'],                   ARRAY[5,6,7,8],              ARRAY[4,9]),
        -- El Peruano (2024): campana grande de papa, siembra desde agosto y cosecha hasta junio (marzo-junio);
        -- Puno, Huanuco, Cusco, Cajamarca, Huancavelica y Junin
        ('Papa amarilla', ARRAY['PUN','HUC','CUS','CAJ','HUV','JUN'], ARRAY[3,4,5,6],              ARRAY[2,7]),
        -- PRODUCE, RM 245-2014-PRODUCE: temporada de pesca del perico del 1 de octubre al 30 de abril
        ('Perico',        ARRAY['PIU','TUM'],                         ARRAY[10,11,12,1,2,3,4],     ARRAY[]::int[])
     ) AS x (alimento, deps, alta, media)
JOIN alimento a ON a.nombre = x.alimento
JOIN departamento d ON d.codigo = ANY (x.deps)
CROSS JOIN generate_series(1, 12) AS m (mes);

-- =====================================================================
-- Precios mayoristas de Lima publicados por MIDAGRI (Agencia Andina, 13 y 25 de mayo de 2026).
-- Verduras y tuberculos: Gran Mercado Mayorista de Lima. Frutas: Mercado de Frutas N.o 2.
-- Son precios al por mayor; el precio al consumidor es mayor.
-- =====================================================================
INSERT INTO precio_referencia (alimento_id, departamento_id, precio_kg, fecha, fuente)
SELECT a.id, d.id, x.precio, x.fecha, x.fuente
FROM (VALUES
        ('Mango',         3.35, DATE '2026-05-13', 'MIDAGRI, mango kent, Mercado de Frutas N.o 2 (Andina)'),
        ('Mango',         3.85, DATE '2026-05-25', 'MIDAGRI, mango kent, Mercado de Frutas N.o 2 (Andina)'),
        ('Limon',         1.83, DATE '2026-05-13', 'MIDAGRI, limon en bolsa, GMML (Andina)'),
        ('Limon',         1.72, DATE '2026-05-25', 'MIDAGRI, limon en bolsa, GMML (Andina)'),
        ('Uva',           3.30, DATE '2026-05-13', 'MIDAGRI, uva italia, Mercado de Frutas N.o 2 (Andina)'),
        ('Uva',           3.88, DATE '2026-05-25', 'MIDAGRI, uva italia, Mercado de Frutas N.o 2 (Andina)'),
        ('Tomate',        2.36, DATE '2026-05-13', 'MIDAGRI, tomate katia, GMML (Andina)'),
        ('Tomate',        2.50, DATE '2026-05-25', 'MIDAGRI, tomate katia, GMML (Andina)'),
        ('Cebolla roja',  2.65, DATE '2026-05-13', 'MIDAGRI, cebolla cabeza roja, GMML (Andina)'),
        ('Cebolla roja',  2.83, DATE '2026-05-25', 'MIDAGRI, cebolla cabeza roja, GMML (Andina)'),
        ('Zanahoria',     0.73, DATE '2026-05-13', 'MIDAGRI, zanahoria, GMML (Andina)'),
        ('Zanahoria',     0.77, DATE '2026-05-25', 'MIDAGRI, zanahoria, GMML (Andina)'),
        ('Papa amarilla', 2.15, DATE '2026-05-13', 'MIDAGRI, papa amarilla, GMML (Andina)'),
        ('Papa amarilla', 2.13, DATE '2026-05-25', 'MIDAGRI, papa amarilla, GMML (Andina)'),
        ('Camote',        2.00, DATE '2026-05-13', 'MIDAGRI, camote amarillo, GMML (Andina)'),
        ('Camote',        1.50, DATE '2026-05-25', 'MIDAGRI, camote amarillo, GMML (Andina)'),
        ('Yuca',          2.73, DATE '2026-05-13', 'MIDAGRI, yuca amarilla, GMML (Andina)'),
        ('Yuca',          2.45, DATE '2026-05-25', 'MIDAGRI, yuca amarilla, GMML (Andina)'),
        ('Palta',         1.94, DATE '2026-05-13', 'MIDAGRI, palta criolla, Mercado de Frutas N.o 2 (Andina)'),
        ('Palta',         2.06, DATE '2026-05-25', 'MIDAGRI, palta criolla, Mercado de Frutas N.o 2 (Andina)'),
        ('Mandarina',     1.65, DATE '2026-05-13', 'MIDAGRI, mandarina satsuma, Mercado de Frutas N.o 2 (Andina)'),
        ('Mandarina',     1.98, DATE '2026-05-25', 'MIDAGRI, mandarina satsuma, Mercado de Frutas N.o 2 (Andina)')
     ) AS x (alimento, precio, fecha, fuente)
JOIN alimento a ON a.nombre = x.alimento
JOIN departamento d ON d.codigo = 'LIM';

INSERT INTO consejo_conservacion (alimento_id, metodo, descripcion, duracion_dias)
SELECT a.id, x.metodo, x.descripcion, x.dias
FROM (VALUES
        ('Mango','Maduracion a temperatura ambiente','Madurar fuera de la refrigeradora y refrigerar recien maduro.',5),
        ('Limon','Refrigeracion','Guardar en bolsa cerrada dentro de la refrigeradora.',21),
        ('Tomate','Lugar fresco','Conservar fuera de la refrigeradora hasta madurar, sin apilar.',7),
        ('Papa amarilla','Lugar oscuro y ventilado','Evitar la luz para que no se ponga verde; no refrigerar.',30),
        ('Bonito','Congelacion','Limpiar, porcionar y congelar el mismo dia de la compra.',90),
        ('Palta','Maduracion a temperatura ambiente','Madurar fuera de la refrigeradora; una vez madura, refrigerar entera.',4)
     ) AS x (alimento, metodo, descripcion, dias)
JOIN alimento a ON a.nombre = x.alimento;

-- Alerta vigente segun el Comunicado Oficial ENFEN N.o 20-2026 (13 de noviembre de 2026).
INSERT INTO alerta_nino (comunicado, fecha, estado, magnitud, vigente)
VALUES ('ENFEN 20-2026', DATE '2026-11-13', 'Alerta de El Nino Costero', 'Extraordinaria', TRUE);

-- Impactos por departamento citados en el comunicado ENFEN 20-2026 (Lima: costa central y rios Chillon, Rimac y Lurin).
INSERT INTO impacto_region (alerta_id, departamento_id, sector, nivel_riesgo, descripcion)
SELECT al.id, d.id, x.sector, x.nivel, x.descripcion
FROM alerta_nino al
CROSS JOIN (VALUES
        ('TUM','ALTO','Rios y lluvias','Caudales muy superiores a lo normal en el rio Tumbes y lluvias sobre lo normal en la costa norte, mas intensas y frecuentes en el verano de 2027.'),
        ('PIU','ALTO','Rios y lluvias','Caudales muy superiores a lo normal en el rio Piura y lluvias sobre lo normal en la costa norte, mas intensas y frecuentes en el verano de 2027.'),
        ('LAM','ALTO','Agua para riego','El embalse Tinajones no alcanzaria sus niveles normales de operacion; rios de la costa norte, como La Leche, con caudales superiores a lo normal.'),
        ('LIM','MEDIO','Lluvias, rios y calor','Lluvias sobre lo normal en la costa central y temperatura del aire muy superior a lo habitual; desde enero de 2027, caudales sobre lo normal en los rios Chillon, Rimac y Lurin.')
     ) AS x (dep, nivel, sector, descripcion)
JOIN departamento d ON d.codigo = x.dep
WHERE al.vigente;

-- Riesgo de alza (criterio del proyecto):
-- costa norte: cultivos expuestos a lluvias y caudales altos;
-- Lima: alimentos con las mayores alzas de noviembre de 2026 segun el INEI (zanahoria +65,56 %, bonito +24,09 %).
INSERT INTO impacto_alimento (impacto_id, alimento_id, riesgo_alza)
SELECT i.id, a.id, x.riesgo
FROM impacto_region i
JOIN departamento d ON d.id = i.departamento_id
JOIN (VALUES ('TUM','Limon','ALTO'), ('TUM','Mango','MEDIO'), ('TUM','Uva','MEDIO'),
             ('PIU','Limon','ALTO'), ('PIU','Mango','MEDIO'), ('PIU','Uva','MEDIO'),
             ('LAM','Limon','ALTO'), ('LAM','Mango','MEDIO'), ('LAM','Uva','MEDIO'),
             ('LIM','Zanahoria','ALTO'), ('LIM','Bonito','MEDIO')) AS x (dep, alimento, riesgo) ON x.dep = d.codigo
JOIN alimento a ON a.nombre = x.alimento;

-- Programas de apoyo y requisitos (verificar en la URL oficial antes de cada entrega).
INSERT INTO programa_apoyo (nombre, entidad, url_oficial, fecha_revision) VALUES
('Clasificacion socioeconomica (SISFOH)','MIDIS - Municipalidad (ULE)','https://www.gob.pe/445-sistema-de-focalizacion-de-hogares-sisfoh-solicitar-la-clasificacion-socioeconomica-de-mi-hogar', DATE '2026-11-04'),
('Ayuda humanitaria','INDECI - Municipalidad distrital','https://www.gob.pe/indeci', DATE '2026-11-04'),
('Bono de Arrendamiento para Emergencias (BAE)','Ministerio de Vivienda','https://www.gob.pe/vivienda', DATE '2026-11-04'),
('Comedores populares (PCA)','MIDIS - Municipalidad','https://www.gob.pe/midis', DATE '2026-11-04'),
('Ollas comunes (PCA)','MIDIS - Municipalidad','https://www.gob.pe/midis', DATE '2026-11-04');

INSERT INTO requisito (programa_id, descripcion, orden)
SELECT p.id, x.descripcion, x.orden
FROM (VALUES
        ('Clasificacion socioeconomica (SISFOH)','DNI de todos los integrantes del hogar',1),
        ('Clasificacion socioeconomica (SISFOH)','Ultimo recibo de luz',2),
        ('Clasificacion socioeconomica (SISFOH)','Formulario S100 llenado en la ULE',3),
        ('Ayuda humanitaria','Estar empadronado como damnificado o afectado tras la evaluacion de danos de la municipalidad',1),
        ('Bono de Arrendamiento para Emergencias (BAE)','Vivienda colapsada o inhabitable registrada en el padron de damnificados',1),
        ('Bono de Arrendamiento para Emergencias (BAE)','No tener otra vivienda en la region',2),
        ('Bono de Arrendamiento para Emergencias (BAE)','Residir en un distrito declarado en emergencia',3),
        ('Comedores populares (PCA)','Acudir a un comedor reconocido por la municipalidad del distrito',1),
        ('Ollas comunes (PCA)','Olla comun con un minimo de 15 usuarios',1),
        ('Ollas comunes (PCA)','Los usuarios no deben recibir otro servicio del PCA',2)
     ) AS x (programa, descripcion, orden)
JOIN programa_apoyo p ON p.nombre = x.programa;

-- Centros de PRUEBA: verificar direccion y telefono reales en cada municipalidad.
INSERT INTO centro_apoyo (programa_id, departamento_id, nombre, direccion, distrito, telefono)
SELECT p.id, d.id, x.nombre, x.direccion, x.distrito, NULL
FROM (VALUES
        ('Clasificacion socioeconomica (SISFOH)','PIU','ULE - Municipalidad Provincial de Piura','Sede de la Municipalidad Provincial de Piura','Piura'),
        ('Clasificacion socioeconomica (SISFOH)','TUM','ULE - Municipalidad Provincial de Tumbes','Sede de la Municipalidad Provincial de Tumbes','Tumbes'),
        ('Clasificacion socioeconomica (SISFOH)','LAM','ULE - Municipalidad Provincial de Chiclayo','Sede de la Municipalidad Provincial de Chiclayo','Chiclayo'),
        ('Ayuda humanitaria','PIU','Oficina de Gestion del Riesgo de Desastres - Piura','Sede de la Municipalidad Provincial de Piura','Piura')
     ) AS x (programa, dep, nombre, direccion, distrito)
JOIN programa_apoyo p ON p.nombre = x.programa
JOIN departamento d ON d.codigo = x.dep;

-- Parametros del simulador (editables con PUT /api/v1/parametros-simulador/{clave}).
INSERT INTO parametro_simulador (clave, valor, descripcion) VALUES
('KCAL_PERSONA_DIA', 2100, 'Energia minima por persona y dia (PMA/WFP)'),
('FACTOR_NINO', 0.70, 'Factor preliminar para ninos, a validar con nutricionista'),
('FACTOR_ADULTO_MAYOR', 0.90, 'Factor preliminar para adultos mayores, a validar con nutricionista'),
('P_CEREALES_TUBERCULOS', 0.55, 'Proporcion de energia: cereales y tuberculos'),
('P_MENESTRAS', 0.15, 'Proporcion de energia: menestras'),
('P_ACEITE', 0.15, 'Proporcion de energia: aceite vegetal'),
('P_CONSERVAS_PESCADO', 0.10, 'Proporcion de energia: conservas de pescado'),
('P_AZUCAR', 0.05, 'Proporcion de energia: azucar'),
('KCAL_KG_CEREALES_TUBERCULOS', 3500, 'kcal por kg (referencial, validar con Tablas Peruanas INS)'),
('KCAL_KG_MENESTRAS', 3400, 'kcal por kg (referencial, validar con Tablas Peruanas INS)'),
('KCAL_KG_ACEITE', 8840, 'kcal por kg (referencial, validar con Tablas Peruanas INS)'),
('KCAL_KG_CONSERVAS_PESCADO', 1900, 'kcal por kg (referencial, validar con Tablas Peruanas INS)'),
('KCAL_KG_AZUCAR', 3870, 'kcal por kg (referencial, validar con Tablas Peruanas INS)'),
('PRECIO_KG_CEREALES_TUBERCULOS', 4.50, 'Precio referencial S/ por kg (actualizar)'),
('PRECIO_KG_MENESTRAS', 7.00, 'Precio referencial S/ por kg (actualizar)'),
('PRECIO_KG_ACEITE', 9.00, 'Precio referencial S/ por kg (actualizar)'),
('PRECIO_KG_CONSERVAS_PESCADO', 12.00, 'Precio referencial S/ por kg (actualizar)'),
('PRECIO_KG_AZUCAR', 4.00, 'Precio referencial S/ por kg (actualizar)');

-- El usuario administrador NO se inserta aqui: lo crea la aplicacion al arrancar
-- con ADMIN_EMAIL y ADMIN_PASSWORD del archivo .env (la contrasena se guarda con BCrypt).
