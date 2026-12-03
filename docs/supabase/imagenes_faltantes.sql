-- Imagen referencial para los alimentos que aun no tienen una.
-- Pegar en Supabase > SQL Editor > Run. Solo cambia los alimentos sin imagen; se puede ejecutar varias veces.
UPDATE alimento a
SET imagen_url = x.url
FROM (VALUES
  ('Aji panca', 'https://commons.wikimedia.org/wiki/Special:FilePath/Habanero_chile_-_fruits_%28aka%29.jpg?width=500'),
  ('Aji amarillo seco', 'https://commons.wikimedia.org/wiki/Special:FilePath/Aj%C3%AD_amarillo.jpg?width=500'),
  ('Aji limo', 'https://commons.wikimedia.org/wiki/Special:FilePath/Habanero_chile_-_fruits_%28aka%29.jpg?width=500'),
  ('Berenjena', 'https://commons.wikimedia.org/wiki/Special:FilePath/Solanum_melongena_24_08_2012_%281%29.JPG?width=500'),
  ('Oca', 'https://commons.wikimedia.org/wiki/Special:FilePath/Oxalis_tuberosa_above_ground.jpg?width=500'),
  ('Kiwi', 'https://commons.wikimedia.org/wiki/Special:FilePath/Actinidia_fruits.jpg?width=500'),
  ('Aceituna', 'https://commons.wikimedia.org/wiki/Special:FilePath/Olivesfromjordan.jpg?width=500'),
  ('Perejil', 'https://commons.wikimedia.org/wiki/Special:FilePath/Petroselinum.jpg?width=500'),
  ('Huacatay', 'https://commons.wikimedia.org/wiki/Special:FilePath/Starr-120608-7386-Tagetes_minuta-flowers-Ulupalakua_Ranch-Maui_%2825145434025%29.jpg?width=500'),
  ('Oregano', 'https://commons.wikimedia.org/wiki/Special:FilePath/Origanum_vulgare_-_harilik_pune.jpg?width=500'),
  ('Menta', 'https://commons.wikimedia.org/wiki/Special:FilePath/Mentha_spicata-IMG_6186.jpg?width=500'),
  ('Hinojo', 'https://commons.wikimedia.org/wiki/Special:FilePath/Foeniculum_July_2011-1a.jpg?width=500'),
  ('Romero', 'https://commons.wikimedia.org/wiki/Special:FilePath/Rosemary_in_bloom.JPG?width=500'),
  ('Tuna', 'https://commons.wikimedia.org/wiki/Special:FilePath/Dikenli_%C4%B0ncir_%28Opuntia_ficus-indica%29_Gaziantep_Turkey.IMG_1104.jpg?width=500'),
  ('Guanabana', 'https://commons.wikimedia.org/wiki/Special:FilePath/Annona_muricata_1.jpg?width=500'),
  ('Achiote', 'https://commons.wikimedia.org/wiki/Special:FilePath/Achiote_pj.JPG?width=500')
) AS x (nombre, url)
WHERE a.nombre = x.nombre
  AND (a.imagen_url IS NULL OR a.imagen_url = '');

-- Alimentos que siguen sin imagen (la web les muestra el dibujo de reemplazo).
-- Para ponerles una, edita el alimento en el panel de administracion y pega un enlace en "URL de imagen".
SELECT id, nombre, categoria FROM alimento WHERE imagen_url IS NULL OR imagen_url = '' ORDER BY nombre;
