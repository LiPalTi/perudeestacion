# Despliegue en Render (plan gratuito)

La aplicación se publica como dos servicios de Render conectados a la base de Supabase:

| Servicio | Tipo en Render | Dirección esperada | Qué contiene |
|---|---|---|---|
| `perudeestacion-api` | Web Service (Docker) | `https://perudeestacion-api.onrender.com` | API Spring Boot, Swagger y `/actuator/health` |
| `perudeestacion` | Static Site | `https://perudeestacion.onrender.com` | Frontend Angular compilado |
| Base de datos | Supabase (ya existente) | Session pooler, puerto 5432 | Tablas y datos; la API los crea si faltan |

Todo se define en `render.yaml` (Blueprint), así que no hace falta configurar los servicios a mano.

## Antes de empezar

1. El proyecto de Supabase debe estar activo (si dice Paused, pulsa **Resume project**).
2. Ten a mano los mismos valores del archivo `.env`: `DB_URL`, `DB_USER`, `DB_PASSWORD` y la contraseña de administrador que quieras usar.
3. Crea una cuenta en [render.com](https://render.com) con **Sign in with GitHub** y autoriza el acceso al repositorio `perudeestacion`.

## Datos de Supabase

Antes del primer despliegue, actualiza los datos de tu proyecto de Supabase: en **SQL Editor > New query** pega todo el contenido de `docs/supabase/actualizar_datos_supabase.sql` y pulsa **Run** (tarda unos segundos). El script borra las tablas del proyecto y las vuelve a crear con las fuentes oficiales y los precios del Gran Mercado Mayorista de Lima. El usuario administrador lo crea la API al arrancar.

## Pasos

| Paso | Dónde | Qué hacer |
|---|---|---|
| 1 | Render, botón **New** | Elige **Blueprint** |
| 2 | Connect a repository | Selecciona `LiPalTi/perudeestacion`, rama `main` |
| 3 | Pantalla del Blueprint | Render lee `render.yaml` y muestra los dos servicios |
| 4 | Variables pedidas | `DB_URL`: `jdbc:postgresql://aws-…pooler.supabase.com:5432/postgres?sslmode=require&prepareThreshold=0`; `DB_USER`: `postgres.<ref>`; `DB_PASSWORD`; `ADMIN_PASSWORD` |
| 5 | Botón **Apply** | Render construye la imagen Docker de la API (5 a 8 minutos) y compila Angular (2 a 3 minutos) |
| 6 | Panel de cada servicio | Espera el estado **Live** en ambos |

Render genera `JWT_SECRET` automáticamente y nunca se guarda en GitHub. Las variables quedan en **Environment** de cada servicio y se pueden cambiar después.

## Si Render asigna otros nombres

Si los nombres `perudeestacion` o `perudeestacion-api` ya están ocupados, Render agrega un sufijo (por ejemplo `perudeestacion-api-x1y2.onrender.com`). En ese caso actualiza dos variables y vuelve a desplegar:

| Servicio | Variable | Valor |
|---|---|---|
| `perudeestacion` (sitio) | `API_URL` | `https://<direccion-real-de-la-api>/api/v1` |
| `perudeestacion-api` | `CORS_ORIGINS` | `https://<direccion-real-del-sitio>` |

Después pulsa **Manual Deploy > Deploy latest commit** en el sitio estático para que Angular se compile con la dirección nueva.

## Verificación

| Comprobación | Dirección | Resultado esperado |
|---|---|---|
| Estado de la API | `https://perudeestacion-api.onrender.com/actuator/health` | `{"status":"UP"}` |
| Datos | `…/api/v1/departamentos` | 25 departamentos |
| Fuentes | `…/api/v1/fuentes` | 13 fuentes |
| Documentación | `…/swagger-ui.html` | Swagger UI con las operaciones agrupadas |
| Frontend | `https://perudeestacion.onrender.com` | Lima y noviembre muestran más de 30 alimentos con precio "desde" del GMML; Piura y noviembre muestran Mango, Uva y Perico |
| Rutas de Angular | Recargar `https://perudeestacion.onrender.com/simulador` | La página carga (regla de reescritura a `index.html`) |
| Seguridad | Ingresar con `admin@perudeestacion.pe` y tu `ADMIN_PASSWORD` | Panel de administración |

Guarda capturas de estas comprobaciones como evidencia del despliegue (panel de Render en Live, `/actuator/health`, Swagger y la página principal).

## Problemas frecuentes

| Síntoma | Causa | Solución |
|---|---|---|
| La primera consulta tarda cerca de un minuto | El plan gratuito suspende la API tras 15 minutos sin uso | Es normal; luego responde rápido |
| La API responde 503 | Supabase pausado o credenciales erróneas | Revisa **Logs** del servicio: la API indica la causa probable |
| El frontend dice "No se puede conectar con la API" | La API despierta, o `API_URL` no coincide | Espera un minuto; si sigue, revisa `API_URL` y vuelve a desplegar el sitio |
| Error de CORS en la consola del navegador | `CORS_ORIGINS` no incluye la dirección del sitio | Agrega la dirección exacta, con `https://` y sin `/` final |
| El build de la API falla por memoria | Compilación Maven en el plan gratuito | Vuelve a lanzar el deploy; la CI de GitHub ya comprueba que la imagen compila |

## Seguridad en el despliegue

- Las contraseñas y la clave JWT solo existen como variables de entorno de Render; `render.yaml` las marca con `sync: false` o `generateValue`.
- El contenedor ejecuta la API con un usuario sin privilegios y Render publica todo con HTTPS.
- CORS solo acepta el dominio del frontend y `localhost:4200`.
- El sitio estático envía las cabeceras `X-Frame-Options: DENY` y `X-Content-Type-Options: nosniff`.
