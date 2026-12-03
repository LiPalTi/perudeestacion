# Perú de Estación: aplicación web integrada (entrega final)

[![CI](https://github.com/LiPalTi/perudeestacion/actions/workflows/ci.yml/badge.svg)](https://github.com/LiPalTi/perudeestacion/actions/workflows/ci.yml)

Aplicación web que indica qué alimentos están en temporada por departamento y mes, con precios mayoristas de referencia, el módulo piloto El Niño (Tumbes, Piura, Lambayeque y Lima), un simulador de ración mínima y un directorio de programas de apoyo. Backend en Spring Boot con PostgreSQL (Supabase) y frontend en Angular, listos para desplegar en Render.

| Exigencia de la entrega final | Dónde está |
|---|---|
| Aplicación integrada | Angular (`frontend/`) consumiendo la API Spring Boot: 8 pantallas, CRUD de alimentos y temporadas |
| Documentación de la API | Swagger UI en `/swagger-ui.html` y OpenAPI 3 en `/v3/api-docs` (sección Documentación de la API) |
| Pruebas de integración | 19 pruebas Selenium del frontend, colección de Postman de 38 peticiones y CI en cada cambio |
| Seguridad básica | JWT con rol ADMIN, BCrypt, CORS por variable, secretos fuera del código y contenedor sin privilegios |
| Despliegue | `Dockerfile` y `render.yaml` (Blueprint de Render); guía en [`docs/DESPLIEGUE.md`](docs/DESPLIEGUE.md) |
| Datos con fuentes confiables | MIDAGRI, PRODUCE, ENFEN e INEI; tabla `fuente_dato` (sección Fuentes de los datos) |
| Limitaciones y ODS 9 | Secciones finales de este archivo |

## Prueba rápida

Necesitas Java 21 o superior, una base PostgreSQL (un proyecto gratuito de Supabase sirve) y Postman.

1. **Base de datos.** En supabase.com crea un proyecto (New project, región São Paulo). Luego pulsa Connect, elige JDBC y Session pooler, y copia el host, el usuario `postgres.<ref>` y la contraseña.
2. **Credenciales.** Copia `.env.example` como `.env`, junto al `pom.xml`, y completa `DB_URL`, `DB_USER` y `DB_PASSWORD`.
3. **Ejecutar.** En la carpeta del proyecto: `./mvnw spring-boot:run` (en Windows, `mvnw.cmd spring-boot:run`). También puedes usar Run As, Spring Boot App en Spring Tool Suite.
4. **Comprobar.** La consola muestra `Base de datos lista` y `Tomcat started on port 8080`. En el navegador, `http://localhost:8080/api/v1/departamentos` devuelve los 25 departamentos.
5. **Probar.** En Postman importa la colección `docs/postman/PeruDeEstacion.postman_collection.json` y el entorno `docs/postman/PeruDeEstacion.postman_environment.json`. Elige el entorno "Peru de Estacion - local" y pulsa Run collection: deben pasar las 38 peticiones.

No hace falta crear tablas ni cargar datos a mano. Si la base está vacía, la aplicación crea las 14 tablas y carga los datos de prueba al arrancar. También sirve cualquier PostgreSQL local: en ese caso, `DB_URL=jdbc:postgresql://localhost:5432/postgres`.

## Frontend Angular

Con la API corriendo, en otra terminal:

```
cd frontend
npm install
npm start
```

Abre `http://localhost:4200` (necesitas Node.js 22 o superior). Para el panel de administración pulsa Ingresar y usa el usuario de prueba.

| Pantalla | Qué muestra |
|---|---|
| Temporada (`/`) | Alimentos en temporada por departamento y mes, con precio y filtro por categoría |
| Ficha (`/alimentos/:id`) | Precio, calendario de 12 meses y cómo conservarlo |
| El Niño, Simulador y Apoyo | Módulo piloto, ración mínima del hogar y programas del Estado |
| Administración (`/admin`) | CRUD de alimentos y temporadas; solo con sesión iniciada |

**Imágenes.** La forma más sencilla de poner o cambiar la imagen de un alimento es copiar el archivo en `frontend/public/img/alimentos/` con el nombre del alimento en minúsculas, sin tildes y con guiones (`mango.webp`, `cebolla-roja.jpg`). La otra es pegar un enlace en el campo "URL de imagen" del panel de administración. Hay un ejemplo incluido (`mango.webp`) y el detalle está en [`frontend/README.md`](frontend/README.md).

## Documentación de la API

Con la API en marcha, abre `http://localhost:8080/swagger-ui.html` (en Render, `https://perudeestacion-api.onrender.com/swagger-ui.html`). Swagger agrupa las operaciones por tema y permite probarlas desde el navegador. Para las operaciones de administración, ejecuta primero `POST /api/v1/auth/login`, copia el `token`, pulsa **Authorize** y pégalo. La especificación OpenAPI 3 en JSON está en `/v3/api-docs` y se puede importar en Postman.

## Fuentes de los datos

| Dato | Fuente | Cómo se usa |
|---|---|---|
| Temporadas de mango, uva, limón, mandarina, palta, arándano y cebolla | MIDAGRI, calendario de cosecha (El Peruano, diciembre de 2025) | Meses de cosecha = Alta; mes anterior y posterior = Media; resto = Baja |
| Temporada de papa | El Peruano: campaña grande, siembra desde agosto y cosecha hasta junio | Marzo a junio = Alta en Puno, Huánuco, Cusco, Cajamarca, Huancavelica y Junín |
| Temporada de perico | PRODUCE, RM 245-2014-PRODUCE: pesca del 1 de octubre al 30 de abril | Octubre a abril = Alta; mayo a setiembre = Baja (veda) |
| Regiones productoras | MIDAGRI (Agraria.pe, Correo, El Peruano) | Solo se cargan los departamentos que la fuente nombra |
| Precios de Lima (jun-dic 2026) | Gran Mercado Mayorista de Lima (GMML, EMMSA), "Precios del día" en su cuenta oficial @gmmloficial: 715 precios de 110 productos del 30 de junio al 2 de diciembre de 2026 | Precio "desde" por kg con su fecha y variedad; transcripción en `docs/fuentes/gmml_precios_2026.csv` |
| Precios de mayo de 2026 | MIDAGRI, mercados mayoristas de Lima (Agencia Andina, 13 y 25 de mayo de 2026) | Mismo mercado, meses anteriores |
| Temporada de Lima | Calendario oficial (MIDAGRI, PRODUCE) para 9 alimentos; para los demás, deducida de los precios del GMML | Mediana del mes frente al promedio del periodo: 8 % o más barato = Alta; 8 % o más caro = Baja; resto = Media |
| El Niño | Comunicado Oficial ENFEN N.° 20-2026 (13 de noviembre de 2026) | Alerta de El Niño Costero, magnitud extraordinaria hasta febrero de 2027 |
| Imágenes | Wikimedia Commons (licencias libres) | Enlace al archivo, con autor y licencia, en cada ficha |

**Alcance.** Lima es el caso completo: 76 alimentos, precios del mercado mayorista hasta el 2 de diciembre de 2026 y temporada para todos los alimentos con datos. En provincias se muestra la temporada oficial disponible (14 departamentos) sin precios locales; la aplicación indica en cada consulta hasta qué fecha llegan los precios.

La lista completa con enlaces está en `GET /api/v1/fuentes`, y en `src/main/resources/db/04_fuentes.sql`. Tomate, zanahoria, camote, yuca, plátano y bonito tienen precio, pero no calendario, porque no se encontró uno oficial publicado.

**Actualizar una base que ya tenía los datos anteriores** (por ejemplo, tu Supabase): pega `docs/supabase/actualizar_datos_supabase.sql` completo en el SQL Editor, ejecútalo y reinicia la API para que vuelva a crear el usuario administrador. Si no lo ejecutas, la API agrega sola al arrancar lo que falte (tabla de fuentes y precios de Lima), pero conserva los datos antiguos.

**Precios semanales de EMMSA (automático).** El flujo de GitHub Actions "Precios EMMSA semanal" (`.github/workflows/precios-emmsa.yml`) corre todos los viernes a las 09:23 de Lima. Consulta los precios diarios del Gran Mercado Mayorista de Lima publicados por EMMSA, los agrupa por alimento (la variedad queda en la columna `fuente`, por ejemplo `EMMSA: Ajo criollo o napuri`), los guarda en Supabase y recalcula la temporada de Lima. La web los muestra sin volver a desplegar. Requiere los secretos `DB_URL`, `DB_USER` y `DB_PASSWORD` en **Settings > Secrets and variables > Actions** (los mismos valores de Render). Para cargar el historial, ejecútalo a mano con **Run workflow** y la fecha `2026-01-01`; volver a ejecutarlo reemplaza las fechas, no las duplica.

**Agregar precios nuevos del GMML.** Añade las filas a `docs/fuentes/gmml_precios_2026.csv`, ejecuta `python3 docs/fuentes/generar_sql_lima.py` y `bash docs/supabase/generar_script.sh`, y sube los cambios; también se puede registrar un precio suelto desde `POST /api/v1/precios`.

## Datos para pruebas

Todo está en el proyecto. El detalle completo está en [`docs/pruebas/README.md`](docs/pruebas/README.md).

| Qué | Dónde |
|---|---|
| Scripts que cargan la base (la app los ejecuta sola) | `src/main/resources/db/01_esquema.sql`, `02_datos_iniciales.sql`, `03_simulaciones_prueba.sql` |
| Los mismos datos en CSV, una tabla por archivo | `docs/pruebas/datos/` |
| Cuerpos JSON de ejemplo para cada operación | `docs/pruebas/peticiones/` |
| Colección y entorno de Postman | `docs/postman/` |
| Script para volver a los datos iniciales | `docs/pruebas/reiniciar_datos.sql` |

**Usuario de prueba:** `admin@perudeestacion.pe` / `CambiaEstaClave2026`, los valores de `.env.example`. La aplicación lo crea al arrancar con `ADMIN_EMAIL` y `ADMIN_PASSWORD`.

| Tabla | Registros | Tabla | Registros |
|---|---|---|---|
| departamento | 25 | alerta_nino | 1 |
| alimento | 12 | impacto_region / impacto_alimento | 3 / 12 |
| temporada | 360 | programa_apoyo / requisito | 5 / 10 |
| precio_referencia | 10 | centro_apoyo | 4 |
| consejo_conservacion | 5 | parametro_simulador | 18 |
| simulacion | 8 | usuario_admin | 1 |

Consultas con resultado asegurado:
- `GET /api/v1/temporadas?departamento=PIU&mes=11` devuelve mango y plátano en temporada alta, junto con la alerta de El Niño.
- `GET /api/v1/departamentos/PIU` devuelve los impactos en Piura.
- `POST /api/v1/simulaciones/racion` con 4 adultos y 7 días calcula 58 800 kcal y S/ 108,83.

Los precios, temporadas y centros son datos de prueba. En producción se reemplazan con datos de SISAP-MIDAGRI desde el CRUD.

## Guía de consumo para Angular

### Conexión

```ts
// src/environments/environment.ts
export const environment = { apiUrl: 'http://localhost:8080/api/v1' };
```

La API ya acepta peticiones desde `http://localhost:4200` (CORS). Para un dominio desplegado, agrégalo en `CORS_ORIGINS`, separado por comas.

### Autenticación

1. `POST /auth/login` con `{ "email": "...", "password": "..." }` responde `{ "token": "...", "tipo": "Bearer", "expiraEnSegundos": 3600 }`.
2. Guarda el token (por ejemplo, en `sessionStorage`) y envíalo en cada escritura con la cabecera `Authorization: Bearer <token>`.
3. Si la API responde 401, el token venció o falta: vuelve a la pantalla de login.

```ts
// Interceptor que agrega el token a las peticiones hacia la API
export const tokenInterceptor: HttpInterceptorFn = (req, next) => {
  const token = sessionStorage.getItem('token');
  return next(token ? req.clone({ setHeaders: { Authorization: `Bearer ${token}` } }) : req);
};
```

Las consultas GET, el login y el simulador son públicos. Crear, editar y eliminar, y también ver los parámetros del simulador, exigen el rol ADMIN.

### Errores

Todos los errores tienen el mismo formato (`application/problem+json`). Cuando falla una validación, `errores` trae el mensaje por campo, listo para mostrarlo debajo de cada input:

```json
{
  "type": "https://perudeestacion.pe/errores/validacion",
  "title": "Datos invalidos",
  "status": 400,
  "detail": "Uno o mas campos no cumplen las validaciones",
  "errores": { "dias": "dias debe ser al menos 3 (caja de reserva INDECI)" }
}
```

| Código | Cuándo | Qué hacer en la interfaz |
|---|---|---|
| 400 | Datos inválidos | Mostrar `errores[campo]` junto a cada campo |
| 401 | Sin token, token vencido o credenciales incorrectas | Ir al login |
| 403 | Token sin permiso u origen no permitido | Mensaje de acceso denegado |
| 404 | El registro no existe | Mensaje "no encontrado" y volver a la lista |
| 409 | Duplicado, segunda alerta vigente o registro en uso | Mostrar `detail` |
| 503 | La base de datos no responde | Mensaje "intente en unos minutos" |
| 500 | Error inesperado | Mensaje genérico |

### Validaciones

El backend aplica estas reglas; si el formulario Angular las replica, el usuario ve el error antes de enviar.

| Formulario | Campo | Regla |
|---|---|---|
| Login | email, password | Obligatorios; email con formato válido |
| Simulador | departamento | Código de 3 letras (PIU, TUM, LAM...) |
| Simulador | adultos, ninos, adultosMayores | Entre 0 y 20; al menos una persona en total |
| Simulador | dias | Entre 3 y 30 |
| Simulador | tipoVivienda | MATERIAL_NOBLE, ADOBE, QUINCHA, ESTERA o MADERA |
| Simulador | capacidadEconomica | BAJA, MEDIA o ALTA |
| Alimento | nombre | Obligatorio, hasta 80 caracteres, sin repetir |
| Alimento | categoria | FRUTA, VERDURA, TUBERCULO o PESCADO |
| Alimento | imagenUrl | Opcional; debe empezar con http:// o https:// |
| Temporada | mes | Entre 1 y 12 |
| Temporada | nivel | ALTA, MEDIA o BAJA; una sola por alimento, departamento y mes |
| Precio | precioKg | Mayor que 0, con 2 decimales como máximo |
| Precio | fecha, fuente | Fecha no futura; fuente obligatoria |

### Respuesta de la consulta principal

`GET /temporadas?departamento=PIU&mes=11` (resumida):

```json
{
  "departamento": { "id": 20, "codigo": "PIU", "nombre": "Piura", "regionNatural": "COSTA" },
  "mes": 11,
  "alertaVigente": { "id": 1, "comunicado": "ENFEN 19-2026", "fecha": "2026-10-30",
                     "estado": "Alerta de El Nino Costero", "magnitud": "Extraordinaria", "vigente": true },
  "resultados": [
    { "alimentoId": 1, "nombre": "Mango", "categoria": "FRUTA", "imagenUrl": null,
      "nivelTemporada": "ALTA", "riesgoAlza": "MEDIO", "precioRefKg": 3.50,
      "fuentePrecio": "Dato de prueba (reemplazar con SISAP-MIDAGRI)", "fechaPrecio": "2026-10-20" }
  ]
}
```

## Endpoints

Base: `http://localhost:8080/api/v1`.

| Método | Path | Acceso | Descripción |
|---|---|---|---|
| POST | /auth/login | Público | Devuelve el token JWT (60 min) |
| GET | /departamentos, /departamentos/{codigo} | Público | Lista y detalle con alerta e impactos |
| GET | /alimentos?categoria=&q=, /alimentos/{id} | Público | Lista con filtros y ficha con consejos y precios |
| GET | /alimentos/{id}/calendario?departamento= | Público | Nivel de temporada en los 12 meses |
| GET | /temporadas?departamento=&mes=&categoria=, /temporadas/{id} | Público | Consulta principal, ordenada por nivel |
| GET | /precios?alimento=&departamento= | Público | Precios de referencia |
| GET | /alertas?vigente=, /alertas/{id}, /alertas/{id}/impactos | Público | Alertas ENFEN e impactos |
| GET | /impactos/{id} | Público | Impacto con alimentos afectados |
| GET | /programas-apoyo, /programas-apoyo/{id} | Público | Programas con requisitos |
| GET | /centros-apoyo?departamento=&programa= | Público | Centros de apoyo |
| POST | /simulaciones/racion | Público | Calcula la ración mínima y la guarda |
| POST, PUT, DELETE | /alimentos, /temporadas, /precios, /alertas, /impactos, /programas-apoyo, /centros-apoyo (y /{id}) | ADMIN | CRUD |
| GET, PUT | /parametros-simulador, /parametros-simulador/{clave} | ADMIN | Parámetros del simulador |
| GET | /fuentes | Público | Fuentes de temporadas, precios, El Niño e imágenes |

Fuera de `/api/v1`: `/swagger-ui.html` (documentación interactiva), `/v3/api-docs` (OpenAPI 3) y `/actuator/health` (estado para Render).

Crear responde 201 con la cabecera `Location`, actualizar responde 200 y eliminar responde 204.

## Pruebas de integración

| Prueba | Cómo se ejecuta | Qué cubre |
|---|---|---|
| Frontend con Selenium | `npm run test:e2e` en `frontend/` | Consulta y filtros, ficha, Lima con precios mayoristas, simulador (validaciones y cálculo), ruta protegida, login fallido y correcto, CRUD de alimentos y temporadas con duplicados (409) |
| Colección de Postman | Postman, Run collection | 38 peticiones y 69 aserciones: consultas, login, CRUD con token, validaciones (400), sin token (401), no encontrado (404), duplicados (409), simulador y CORS |
| Integración continua | Automática en cada cambio (pestaña Actions) | Compila, crea una base PostgreSQL limpia, carga los datos de prueba, comprueba que las entidades coinciden con las tablas, publica Swagger, compila Angular, corre las pruebas Selenium y la colección de Postman, construye y prueba la imagen Docker de Render, y verifica que con la base caída la API responde 503 |
| Prueba unitaria | `./mvnw test` | Validaciones del simulador |

## Si algo falla

La consola indica la causa probable de los errores de conexión. Los casos que pueden quedar:

| Situación | Solución |
|---|---|
| La API responde 503 y la consola dice "No hay conexión con Supabase" | En Supabase pulsa Resume project y vuelve a probar |
| La consola menciona el usuario o la contraseña | Revisa `DB_USER` (debe ser `postgres.<ref>`) y `DB_PASSWORD` en `.env` |
| `Could not resolve placeholder 'DB_URL'` | El archivo `.env` debe estar junto al `pom.xml` |
| El puerto 8080 está ocupado | Agrega `PORT=8081` al `.env` y cambia `baseUrl` en el entorno de Postman y `apiUrl` en `frontend/src/environments/environment.ts` |
| El frontend muestra "No se puede conectar con la API" | En local: la API no está corriendo o usa otro puerto. En Render: la API está despertando; espera un minuto y reintenta |

## Estructura del proyecto

```
perudeestacion/
  pom.xml, .env.example
  src/main/java/pe/upn/perudeestacion/
    config/        seguridad (JWT, CORS) y preparación automática de la base
    controller/    11 controladores REST
    dto/           datos de entrada (con validaciones) y de salida
    entity/        14 entidades JPA
    exception/     errores en formato ProblemDetail
    repository/    acceso a datos con Spring Data JPA
    security/      login, tokens y administrador inicial
    service/       reglas de negocio
  src/main/resources/db/   esquema y datos de prueba (01, 02 y 03)
  frontend/        aplicación Angular (pantallas, panel de administración, imágenes y pruebas Selenium)
  docs/pruebas/    datos en CSV, peticiones de ejemplo y script de reinicio
  docs/postman/    colección y entorno de pruebas
  docs/gestion/    backlog y plan del proyecto
  .github/         integración continua y tarea para mantener Supabase activo
```

## Despliegue en Render

El repositorio incluye todo lo necesario para publicar la aplicación en el plan gratuito de Render:

| Archivo | Qué hace |
|---|---|
| `Dockerfile` | Compila la API con Maven y la ejecuta con Java 21 y un usuario sin privilegios |
| `render.yaml` | Blueprint: crea el servicio `perudeestacion-api` (Docker) y el sitio estático `perudeestacion` (Angular) |
| `frontend/scripts/configurar-api.mjs` | Antes de compilar Angular escribe la dirección de la API a partir de `API_URL` |

Pasos resumidos: en render.com, **New > Blueprint**, elige este repositorio y completa `DB_URL`, `DB_USER`, `DB_PASSWORD` y `ADMIN_PASSWORD` (las mismas del `.env`). Render genera `JWT_SECRET`. La guía completa, con la verificación y los problemas frecuentes, está en [`docs/DESPLIEGUE.md`](docs/DESPLIEGUE.md). La integración continua construye la imagen Docker y la prueba contra una base real en cada cambio.

## Limitaciones

| Limitación | Efecto | Mitigación |
|---|---|---|
| Plan gratuito de Render | La API se suspende tras 15 minutos sin uso; la primera consulta tarda cerca de un minuto | El frontend muestra un aviso y basta con reintentar |
| Plan gratuito de Supabase | El proyecto se pausa tras una semana sin actividad | Flujo diario "Mantener Supabase activo" y respuesta 503 en lugar de caída |
| Precios de mayo de 2026 y solo de Lima | No reflejan alzas recientes (INEI: zanahoria +65,56 % en noviembre de 2026) | Cada precio muestra su fecha y fuente; se actualizan desde el panel o con `POST /precios` |
| Calendarios oficiales incompletos | Seis alimentos sin temporada; la temporada Media es un criterio del proyecto | Se documenta en este README |
| Simulador | Factores para niños y adultos mayores preliminares | Validar con un nutricionista y las Tablas Peruanas de Composición de Alimentos (INS) |
| Imágenes externas | Dependen de Wikimedia Commons | Copia local en `frontend/public/img/alimentos/` y dibujo de reemplazo |
| Un solo rol | Solo existe el administrador | Suficiente para el alcance académico |

## ODS 9: industria, innovación e infraestructura

El proyecto aporta a la meta 9.c (aumentar el acceso a las tecnologías de la información y las comunicaciones) al reunir en una aplicación web gratuita información pública que hoy está dispersa en MIDAGRI, PRODUCE, ENFEN e INEI. También se relaciona con la meta 9.1 (infraestructura fiable y resiliente): la arquitectura orientada a servicios separa la API del frontend, documenta un contrato abierto (OpenAPI) que otras instituciones o aplicaciones pueden reutilizar, y se despliega en contenedores sobre servicios en la nube que se recuperan solos ante fallas. El módulo El Niño apoya además la preparación de los hogares de la costa norte ante emergencias, en línea con la resiliencia que promueve el ODS 9 junto con los ODS 2 (hambre cero) y 11 (ciudades resilientes).

## Plan gratuito de Supabase

Supabase pausa los proyectos gratuitos con poca actividad durante 7 días. Para evitarlo, el flujo "Mantener Supabase activo" hace dos consultas de lectura al día. Se activa creando el secreto `SUPABASE_DB_URL` en Settings, Secrets and variables, Actions, con la cadena URI del Session pooler (`postgresql://postgres.<ref>:<contraseña>@<host>:5432/postgres`).
