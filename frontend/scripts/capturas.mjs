// Toma capturas de la aplicacion en marcha (evidencias del informe). Uso: node scripts/capturas.mjs <carpeta>
// Requiere la API en API_BASE (por defecto http://localhost:8080) y el frontend en BASE_URL.
import { mkdirSync, writeFileSync } from 'node:fs';
import { abrirNavegador, clic, elemento, escribir, esperarTexto, ingresar, ir, seleccionar } from '../e2e/ayuda.mjs';

const dir = process.argv[2] ?? 'capturas';
const API = process.env.API_BASE ?? 'http://localhost:8080';
mkdirSync(dir, { recursive: true });
const d = await abrirNavegador();
const pausa = (ms) => new Promise((r) => setTimeout(r, ms));
async function foto(nombre, alto = 1400, ancho = 1280) {
  await d.manage().window().setRect({ width: ancho, height: alto });
  await pausa(1500);
  writeFileSync(`${dir}/${nombre}.png`, await d.takeScreenshot(), 'base64');
  console.log('captura', nombre);
}
try {
  await ir(d, '/');
  await seleccionar(d, '#sel-departamento', 'Piura');
  await seleccionar(d, '#sel-mes', 'Noviembre');
  await clic(d, '#btn-buscar');
  await elemento(d, '[data-alimento="Mango"]');
  await foto('01_inicio_piura_noviembre', 1200);

  await clic(d, '[data-alimento="Mango"]');
  await esperarTexto(d, '#nombre-ficha', 'Mango');
  await foto('02_ficha_mango', 1100);

  await ir(d, '/el-nino');
  await esperarTexto(d, 'main', '20-2026');
  await foto('04_el_nino', 1200);

  await ir(d, '/simulador');
  await seleccionar(d, '#sim-departamento', 'Piura');
  await escribir(d, '#sim-adultos', 4);
  await escribir(d, '#sim-dias', 7);
  await seleccionar(d, '#sim-vivienda', 'Adobe');
  await clic(d, 'label[for="cap-BAJA"]');
  await clic(d, '#btn-calcular');
  await elemento(d, '#resultado-simulacion');
  await foto('05_simulador', 1500);

  if (!process.env.SIN_ADMIN) {
    await ingresar(d);
    await ir(d, '/admin/alimentos');
    await elemento(d, 'tr[data-nombre="Mango"]');
    await foto('06_admin_alimentos', 1400);
  } else {
    await ir(d, '/login');
    await elemento(d, '#login-email');
    await foto('06_login', 900);
  }

  await d.get(`${API}/swagger-ui.html`);
  await pausa(3000);
  await foto('07_swagger', 1600);

  await d.get(`${API}/actuator/health`);
  await foto('08_health', 500);

  await d.manage().window().setRect({ width: 390, height: 844 });
  await ir(d, '/');
  await seleccionar(d, '#sel-departamento', 'Lima');
  await seleccionar(d, '#sel-mes', 'Noviembre');
  await clic(d, '#btn-buscar');
  await pausa(2500);
  await foto('09_movil_lima_noviembre', 1600, 390);
  await d.manage().window().setRect({ width: 1280, height: 2600 });
  await pausa(1500);
  await foto('10_lima_noviembre', 2600);
} finally {
  await d.quit();
}
