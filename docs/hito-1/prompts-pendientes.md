# Prompts para las fases 2 a 6 de `plan-pendientes.md`

Cada fase es un prompt independiente, para pegar en una sesión nueva de Claude Code (Sonnet 5.5) abierta en
`coretech/`. Van en orden: no empieces una fase sin haber confirmado (commit) la anterior. La fase 1 ya está hecha.

Todas comparten el bloque «Reglas comunes»: pégalo al principio de cada prompt.

---

## Reglas comunes (pegar al inicio de cada prompt)

```text
Trabajas en el proyecto CoreTech (coretech/). Antes de tocar nada lee coretech/CLAUDE.md completo y
prototipo/docs/hito-1/plan-pendientes.md (la fase que te pido y la sección «Resultado de la comprobación»).

Reglas que no se rompen:
- Todo en español: código de dominio, comentarios, mensajes, documentación. El repositorio git está en
  coretech/prototipo/. NO hagas commit ni push: al final me das el comando de commit (mensaje corto, en
  imperativo, en español) y yo lo ejecuto.
- Java 17 fijo (no subir de versión). Spring Boot 3.5. React 18 (no subir a 19).
- NUNCA edites un archivo de backend/src/main/resources/db/migration/ que ya exista (ni un comentario): Flyway
  compara el checksum y la API de producción no arrancaría. Si hace falta un cambio de base, es una migración nueva.
- No cambies reglas de negocio ni textos visibles. Si algo de la fase choca con CLAUDE.md o con la documentación,
  detente y pregúntame.
- Comandos: backend desde prototipo/backend con ./mvnw; frontend desde prototipo/frontend con npm. Ejecuta
  `npm test` desde PowerShell (en Git Bash Vitest falla con "failed to find the current suite"). Docker debe estar
  encendido para las pruebas del backend (Testcontainers) y los E2E.
- Si dejas corriendo el backend de desarrollo (puerto 8080), reinícialo al terminar para que yo vea los cambios.
- No te conectes a la VM de Azure ni a ninguna cuenta (Azure, Google, GitHub). Lo que se haga en el servidor me lo
  dejas como instrucciones.
- Informa los resultados tal cual: si una prueba falla, muéstrame la salida; si algo no lo verificaste, dilo.
- Al terminar: actualiza prototipo/docs/hito-1/PROGRESO.md (tabla de RNF y una nota fechada en «Notas para la
  próxima sesión») y marca la fase en plan-pendientes.md, como se hizo con la fase 1.
```

---

## Fase 2 · React Router 7 y `destinoSeguro`

**Qué se va a hacer:** subir el enrutador de la SPA de React Router 6.30.6 a la 7, que es donde están los arreglos
de los 4 avisos de `npm audit` (1 alto). La SPA ya activa las banderas `future` de la v7, así que el cambio debería
ser casi solo de imports. Además se endurece `destinoSeguro`.

```text
[Reglas comunes]

Fase 2 de plan-pendientes.md: subir React Router de 6.30.6 a la 7 (modo librería, sin el framework ni SSR).

Estado actual (comprobado):
- package.json: "react-router-dom": "^6.30.6". 40 archivos importan de 'react-router-dom' (src/ y e2e/).
  Se usa: Link (28), useSearchParams, useLocation, useParams, useNavigate, Outlet, useBlocker, RouterProvider,
  RouteObject, matchPath (src/layouts/LayoutPanel.tsx), createMemoryRouter (pruebas), createBrowserRouter,
  ScrollRestoration, Navigate, NavLink.
- src/rutas/enrutador.tsx ya pasa a createBrowserRouter las banderas v7_relativeSplatPath, v7_fetcherPersist,
  v7_normalizeFormMethod, v7_partialHydration y v7_skipActionErrorRevalidation; src/main.tsx pasa
  future={{ v7_startTransition: true }} a RouterProvider.

Pasos:
1. Antes de cambiar nada corre `npm test` y `npm run build` y anota el resultado (línea base).
2. Lee la guía oficial de migración de la v6 a la v7 (reactrouter.com, "Upgrading from v6") y sigue la parte de
   modo librería ("data router").
3. Desinstala react-router-dom e instala react-router@7 (la última 7.x que `npm audit` no marque). Cambia todos
   los imports de 'react-router-dom' a 'react-router'. RouterProvider en modo DOM sale de 'react-router/dom'
   (revisa la guía). Busca también en e2e/, vite.config.ts y src/pruebas/.
4. Quita las banderas `future` de enrutador.tsx y main.tsx (en la v7 ya son el comportamiento normal).
5. Revisa el comportamiento que cambia en la v7 y afecta a esta SPA: useBlocker, ScrollRestoration,
   useSearchParams, matchPath en LayoutPanel y las rutas con splat. No cambies rutas ni textos.
6. src/sesion/rutas.ts → destinoSeguro: además de lo que ya rechaza (vacío, sin '/', '//', '/\'), rechaza
   cualquier carácter de control o espacio en blanco (tabulador, salto de línea, \u0000-\u001F, \u007F) y
   cualquier barra invertida. Agrega pruebas en el archivo de prueba que ya tenga rutas.ts (o créalo):
   "/\t/evil.com", "/\n/evil.com", "/cliente\\..\\x", y que "/cliente/proyectos/P-0031?x=1" siga pasando.
7. Corre `npm test`, `npm run build` y `npm audit --omit=dev` (debe quedar sin avisos altos ni moderados del
   enrutador). Luego los E2E: `npx playwright test` (necesita `docker compose up -d` en prototipo/; tarda unos
   15 min). Si una prueba de pantalla falla solo por tiempo con toda la suite, córrela sola antes de concluir.
8. Arranca `npm run dev` y revisa en el navegador: iniciar sesión, el panel del cliente, el del administrador, un
   detalle de proyecto, el aviso al salir de un formulario con cambios (useBlocker) y volver atrás (scroll).

Terminado cuando: 0 imports de react-router-dom, `npm audit --omit=dev` sin avisos del enrutador, las pruebas y
los E2E con el mismo resultado que la línea base, y CLAUDE.md actualizado donde dice "React Router 6"
(sección Frontend P04) y en el Stack.
```

---

## Fase 3 · Calidad medible (RNF-06)

**Qué se va a hacer:** que la cobertura y el análisis estático salgan solos con `./mvnw verify`, agregar ESLint al
frontend y dejar listo el análisis de dependencias. Es lo que le falta a RNF-06 para pasar de Parcial a Cumple.

```text
[Reglas comunes]

Fase 3 de plan-pendientes.md: cobertura, análisis estático y dependencias (RNF-06: "0 problemas críticos en el
análisis estático" y cobertura ≥ 70 % en servicios).

Estado actual (comprobado): el pom.xml no tiene JaCoCo, SpotBugs, PMD, Checkstyle ni dependency-check; el
frontend no tiene ESLint. La cobertura se midió el 2026-11-21 con el comando largo que está en PROGRESO.md (RNF-06).

Pasos:
1. JaCoCo 0.8.13 en el pom.xml: prepare-agent + report en `verify` + check que falle si la capa service
   (paquetes co/coretech/portal/*/service/**) baja de 70 % de líneas. Excluye solo los clientes HTTP de Google y
   Microsoft (ClienteGoogleHttp, ClienteIdentidadExternaHttp), que las pruebas simulan a propósito; justifícalo en
   un comentario del pom.
2. SpotBugs (spotbugs-maven-plugin, con la versión de SpotBugs compatible con Java 17) en `verify`, umbral High.
   Córrelo y clasifica cada hallazgo: si es un error real, corrígelo con una prueba; si es un falso positivo,
   exclúyelo en un spotbugs-exclude.xml con un comentario que explique por qué (por clase y patrón, nunca
   excluir paquetes completos). No cambies comportamiento para "callar" al analizador.
3. Dependencias del backend: agrega OWASP dependency-check-maven en un perfil aparte `-Pdependencias` (no en
   `verify`, porque baja la base de la NVD). Lee la clave de la variable de entorno NVD_API_KEY; documenta en el
   README cómo pedirla. No lo corras si no tengo la clave: dímelo. Alternativa sin clave: deja un
   .github/dependabot.yml para maven (prototipo/backend) y npm (prototipo/frontend), semanal.
4. ESLint en el frontend (configuración plana, eslint.config.js): typescript-eslint, eslint-plugin-react-hooks y
   eslint-plugin-jsx-a11y. Script "lint" en package.json. Corrige los errores; las advertencias solo si son de
   hooks o accesibilidad. No reformatees archivos completos ni agregues Prettier.
5. Corre `./mvnw verify` completo (todas las pruebas, más de 1100) y `npm run lint`, `npm test`, `npm run build`.
6. PROGRESO.md, RNF-06: la cobertura nueva (líneas y ramas de la capa service y total), el resultado de SpotBugs
   y de ESLint, y quita el comando largo de JaCoCo (ahora basta `./mvnw verify`, informe en target/site/jacoco).
   Actualiza la sección "Pruebas y revisiones" de prototipo/README.md.

Opcional (pregúntame antes): sacar más validaciones puras de ServicioCambiosPlan (661 líneas) y
ServicioProyectos (588) a ReglasCambioPlan y ReglasProyecto, sin cambiar mensajes ni comportamiento.

Terminado cuando: `./mvnw verify` corre JaCoCo y SpotBugs y pasa; `npm run lint` pasa sin errores; RNF-06
actualizado con cifras medidas hoy.
```

---

## Fase 4 · Navegadores, tamaños y Lighthouse (RNF-03, RNF-04, RNF-07, RNF-08)

**Qué se va a hacer:** correr los E2E también en Firefox, WebKit (el motor de Safari) y un Android emulado,
probar los anchos de 320 y 2560 px, y medir Lighthouse sobre el portal de Azure.

```text
[Reglas comunes]

Fase 4 de plan-pendientes.md: compatibilidad (RNF-08), anchos extremos (RNF-03) y Lighthouse (RNF-04 LCP < 2,5 s
en 4G y RNF-07 accesibilidad ≥ 90).

Estado actual (comprobado): prototipo/frontend/playwright.config.ts solo tiene el proyecto 'chromium'
(workers: 1, levanta la API en el 8090 y Vite en el 5174). e2e/07-accesibilidad-y-adaptable.e2e.ts usa
ANCHOS_AXE = [375, 1440] y ANCHOS_DESBORDE = [375, 768, 1024, 1280, 1440]. No hay nada de Lighthouse.

Pasos:
1. playwright.config.ts: agrega los proyectos 'firefox' (Desktop Firefox), 'webkit' (Desktop Safari) y 'movil'
   (devices['Pixel 7']); deja 'chromium' como está. Instala los navegadores con `npx playwright install firefox
   webkit`. Edge es Chromium: no hace falta otro proyecto, anótalo así en PROGRESO.
2. Corre los E2E por proyecto (`npx playwright test --project=firefox`, etc.). Si algo falla solo en un
   navegador, averigua si es un error real del portal (corrígelo) o de la prueba (por ejemplo, un tiempo o un
   atajo de teclado distinto en WebKit); no saltes pruebas sin explicarlo. Si una prueba no tiene sentido en
   móvil, usa test.skip con el motivo.
3. 07-accesibilidad-y-adaptable: agrega 320 y 2560 a ANCHOS_DESBORDE. Si una pantalla se desborda a 320, corrige
   el CSS de esa vista solo con los tokens existentes, sin cambiar el diseño a otros anchos.
4. Lighthouse: con `npx lighthouse` (modo móvil, el 4G simulado por defecto) sobre
   https://coretech-melissa.northcentralus.cloudapp.azure.com en las páginas públicas: /, /servicios (o la ruta
   real del catálogo, mírala en src/rutas/mapa.ts), /ingresar y /registro. Las páginas con sesión no las midas en
   producción (no uses cuentas reales): mídelas en local con `npm run build` + `npx vite preview` y el backend
   de desarrollo, con una cuenta demo de 07-prototipo.md. Guarda los informes HTML en
   prototipo/docs/hito-1/lighthouse/ y un resumen (rendimiento, accesibilidad, buenas prácticas, LCP) en PROGRESO.
5. Si alguna puntuación queda bajo 90 o el LCP pasa de 2,5 s, no lo arregles todavía: anota la causa que da
   Lighthouse y propónme el cambio.

Terminado cuando: los E2E pasan en los cuatro proyectos (o cada excepción está explicada), 320 y 2560 px sin
desborde, informes de Lighthouse guardados y RNF-03, RNF-04, RNF-07 y RNF-08 actualizados en PROGRESO. Lo que
sigue faltando de verdad es probar en un iPhone y un Android reales y la prueba con 5 personas: déjalo escrito
como pendiente mío.
```

---

## Fase 5 · Operación en la VM (instrucciones para la usuaria)

**Qué se va a hacer:** Claude no entra al servidor. Prepara los scripts y una guía paso a paso para que la usuaria
compruebe y programe en la VM la renovación del certificado y el respaldo diario, cierre el puerto 22 y conecte
Gmail. Ella ejecuta y le cuenta los resultados.

```text
[Reglas comunes]

Fase 5 de plan-pendientes.md: operación del servidor. Yo ejecuto todo en la VM de Azure; tú preparas scripts e
instrucciones y NO te conectas al servidor.

Datos (comprobados desde fuera el 2026-12-01): VM de Azure con prototipo/docker-compose.prod.yml (nginx, api,
db); https://coretech-melissa.northcentralus.cloudapp.azure.com; certificado de Let's Encrypt que vence el
2027-02-27; Nginx monta ./nginx/certs en /etc/nginx/certs (fullchain.pem y privkey.pem) y coretech.conf no
tiene location para /.well-known/acme-challenge/. Puertos abiertos: 443 y 22; cerrados: 5433 y 9443.

Pasos:
1. Escribe prototipo/docs/operacion-servidor.md con una sección por tarea. Cada sección: cómo comprobar si ya
   está hecho (comandos de solo lectura, por ejemplo `sudo certbot certificates`, `systemctl list-timers |
   grep certbot`, `crontab -l`), qué hacer si no lo está y cómo comprobar que quedó bien.
2. Renovación del certificado: elige el método que no exige bajar el portal: agrega a nginx/coretech.conf, en el
   server del puerto 80, `location /.well-known/acme-challenge/ { root /var/www/certbot; }` ANTES de la redirección
   a HTTPS, monta ese directorio en el servicio nginx de docker-compose.prod.yml y escribe
   scripts/renovar-certificado.sh (certbot --webroot, copia fullchain.pem y privkey.pem a nginx/certs/ y hace
   `docker compose -f docker-compose.prod.yml exec nginx nginx -s reload`). Incluye la línea de cron (dos veces
   al día). Si en la VM ya hay certbot con otro método, la guía dice cómo verlo y no duplicarlo. Prueba el
   cambio de Nginx en local con `docker compose -f docker-compose.prod.yml config` y levantando nginx con el
   certificado autofirmado (scripts/certificado-local.sh): HTTP debe seguir redirigiendo a HTTPS salvo esa ruta.
3. Respaldo diario: usa scripts/respaldo.sh tal cual (lee su cabecera: variables para el compose de producción).
   La guía da la línea de cron (por ejemplo, 2:30 a. m. hora de Colombia), dónde queda el log y cómo copiar los
   respaldos fuera de la VM (por ejemplo, a un contenedor de Azure Storage con azcopy o con scp a mi equipo).
   Incluye una prueba de restauración con scripts/restaurar.sh en una base nueva.
4. Puerto 22: pasos en el portal de Azure (grupo de seguridad de red → regla de entrada de SSH → origen = mi IP)
   y cómo no quedarme fuera (probar una sesión nueva antes de cerrar la actual; Azure Bastion o "Run command"
   como plan B).
5. Gmail en producción: resume la sección 4 del README para el dominio de Azure (las dos URI de redirección con
   https://coretech-melissa.northcentralus.cloudapp.azure.com), la app de Google «En producción», conectar en
   /admin/correo y qué correos revisar (restablecer contraseña y una cita), incluido spam.
6. Volver a desplegar: los comandos para traer los cambios de las fases 2 a 4 (git pull, `docker compose -f
   docker-compose.prod.yml up -d --build`, ver que los tres servicios queden healthy) y cómo volver atrás si
   algo falla.
7. Mediciones en el servidor (RNF-04 y RNF-13): cómo correr prototipo/carga/ contra el servidor SIN tocar los
   datos reales. Si la carga necesita sembrar datos (sembrar.mjs), NO la propongas contra producción: dime que
   hace falta una copia de la VM o medir solo los GET públicos con pocas peticiones.

Terminado cuando: operacion-servidor.md completo, los cambios de Nginx y compose probados en local y el script
de renovación listo. En PROGRESO anota que la fase quedó preparada y que la ejecución depende de mí.
```

---

## Fase 6 · Cierre

**Qué se va a hacer:** correr todas las pruebas una última vez, dejar las cifras reales en `PROGRESO.md` y marcar
cada RNF con su estado final.

```text
[Reglas comunes]

Fase 6 de plan-pendientes.md: cierre. No agregues funciones nuevas.

Pasos:
1. Corre, en este orden, y guarda la salida resumida de cada uno:
   - prototipo/backend: `./mvnw verify` (pruebas, JaCoCo, SpotBugs).
   - prototipo/frontend (PowerShell): `npm run lint`, `npm test`, `npm run build`, `npm audit --omit=dev`.
   - prototipo/frontend: `npx playwright test` (todos los proyectos; con `docker compose up -d`).
2. Si algo falla, detente y muéstrame la salida antes de corregir.
3. PROGRESO.md: cifras nuevas (número de pruebas por suite, cobertura, E2E por navegador), la tabla de RNF con el
   estado real de cada uno (Cumple solo si el criterio de 01-requerimientos.md se midió), y la línea «Paso actual».
   Lo que dependa de mí (VM, Gmail, 5 personas, dispositivos reales) queda como pendiente mío con el nombre de la
   tarea en operacion-servidor.md.
4. Revisa que CLAUDE.md, prototipo/README.md, plan-pendientes.md y hito-2/ no se contradigan con lo anterior
   (versiones, comandos, número de endpoints con `InventarioEndpointsTest`, que escribe
   backend/target/inventario-endpoints.md).
5. Dame el comando de commit y la lista de lo que hay que volver a desplegar en Azure.

Terminado cuando: todas las suites pasan, PROGRESO.md refleja cifras medidas hoy y plan-pendientes.md tiene
cada fase marcada como hecha o como pendiente mía, con el motivo.
```
