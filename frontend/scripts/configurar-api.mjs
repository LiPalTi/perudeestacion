// Se ejecuta solo antes de "npm run build" (prebuild). Si existe la variable API_URL,
// escribe esa direccion en src/environments/environment.production.ts.
// Render la define en render.yaml; la integracion continua usa http://localhost:8080/api/v1.
import { writeFileSync } from 'node:fs';

const url = process.env.API_URL?.trim();
if (!url) {
  console.log('API_URL no definida: se usa la direccion de src/environments/environment.production.ts');
} else if (!/^https?:\/\/[^\s'"]+$/.test(url)) {
  console.error(`API_URL no es una direccion valida: ${url}`);
  process.exit(1);
} else {
  const archivo = new URL('../src/environments/environment.production.ts', import.meta.url);
  writeFileSync(archivo, `// Generado por scripts/configurar-api.mjs a partir de API_URL.\nexport const environment = {\n  apiUrl: '${url.replace(/\/$/, '')}',\n};\n`);
  console.log(`API de produccion: ${url}`);
}
