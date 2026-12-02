import { defineConfig, devices } from '@playwright/test';

/**
 * Pruebas de punta a punta (P23). Levantan SOLAS la API (puerto 8090, base `coretech_e2e` nueva con los datos demo)
 * y la SPA (puerto 5174). Solo hace falta tener encendido `docker compose up -d db correo` en prototipo/ (y CORETECH_DB_CLAVE en .env).
 * Correr: `npx playwright test` (desde prototipo/frontend).
 */
export default defineConfig({
  testDir: './e2e',
  testMatch: '**/*.e2e.ts',
  // Los flujos comparten una sola base: se ejecutan uno tras otro y cada archivo crea sus propios datos
  workers: 1,
  fullyParallel: false,
  timeout: 90_000,
  expect: { timeout: 10_000 },
  reporter: [['list']],
  use: {
    baseURL: 'http://localhost:5174',
    locale: 'es-CO',
    timezoneId: 'America/Bogota',
    trace: 'retain-on-failure',
    screenshot: 'only-on-failure',
  },
  // RNF-08 (compatibilidad). Edge usa el mismo motor que Chromium, así que no tiene proyecto propio; 'webkit' es el motor
  // de Safari (escritorio y iOS) y 'movil' emula un Android (Chrome en un Pixel 7: pantalla táctil de 412 px).
  //
  // Un solo proyecto por corrida: todos comparten la base `coretech_e2e` (cada corrida la crea nueva) y los flujos
  // gastan el cupo de 3 proyectos activos de cada equipo, así que una segunda pasada sobre la misma base fallaría por eso.
  //   npx playwright test --project=firefox        (y lo mismo con webkit, movil y chromium)
  projects: [
    { name: 'chromium', use: { ...devices['Desktop Chrome'] } },
    { name: 'firefox', use: { ...devices['Desktop Firefox'] } },
    { name: 'webkit', use: { ...devices['Desktop Safari'] } },
    {
      // Microsoft Edge instalado en el equipo (no el Chromium de Playwright). Mismo motor que Chromium, así que axe y
      // el desborde (07) darían lo mismo: aquí se comprueban los flujos en el navegador real.
      name: 'edge',
      use: { ...devices['Desktop Edge'], channel: 'msedge' },
      testIgnore: /07-accesibilidad-y-adaptable/,
    },
    {
      name: 'movil',
      use: { ...devices['Pixel 7'] },
      // 07 (axe y desborde) crea sus propios contextos con `browser.newContext`, que no heredan el dispositivo:
      // en este proyecto sería idéntico a 'chromium' de escritorio. Los flujos sí usan `page` y respetan el Pixel 7.
      testIgnore: /07-accesibilidad-y-adaptable/,
    },
  ],
  webServer: [
    {
      command: 'node e2e/arrancar-api.mjs',
      url: 'http://localhost:8090/api/v1/servicios',
      timeout: 300_000,
      reuseExistingServer: false,
      stdout: 'pipe',
    },
    {
      command: 'npx vite --port 5174 --strictPort',
      url: 'http://localhost:5174',
      timeout: 60_000,
      reuseExistingServer: false,
      env: { CORETECH_API_DESTINO: 'http://localhost:8090' },
    },
  ],
});
