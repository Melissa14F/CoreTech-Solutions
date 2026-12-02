# Plan de ejecución · Examen final (Hito 3)

Plan para que otra sesión de Claude (Sonnet 5.5) deje lista la entrega final. Lo armó la revisión del 2026-12-02,
que comparó el enunciado del examen con el repositorio (`prototipo/`). Cada tarea dice **qué hay**, **qué hacer**,
**dónde** y **cómo saber que quedó bien**. Hazlas en orden: las últimas dependen de las primeras.

---

## 0. Antes de empezar (obligatorio)

1. Lee `CLAUDE.md` (en `coretech/`, la carpeta de arriba de `prototipo/`) completo. Sus reglas valen aquí. Las que más pesan:
   - En **español**: código de dominio, mensajes al usuario, comentarios, commits y documentación. **No todo se traduce:** los nombres técnicos (`Dockerfile`, `ci.yml`, `openapi.yaml`, `@WebMvcTest`) y los paquetes de capas (`controller`, `dto`, `service`, `domain`, `repository`) se quedan en inglés.
   - **Java 17 y PostgreSQL 15 NO se cambian** (decidido por la usuaria el 2026-12-02; ver la tarea 7, sección 6, que lo justifica en el documento).
   - **Nunca se edita una migración ya aplicada** (V1 a V22). Un cambio en la base es una migración nueva.
   - **No hagas commit ni push**: la usuaria hace los commits. Al final, dale la lista de commits sugeridos (tarea 10).
   - **No entres a la VM de Azure.** Si algo toca la API, Nginx o el frontend, recuérdale que falta desplegar (`docs/operacion-servidor.md`, sección 5).
   - `npm test` se corre desde **PowerShell** (en Git Bash, Vitest falla).
   - Swagger fue solo para un taller: no lo uses para verificar. El backend se verifica con pruebas y lo visual en el navegador. Usar springdoc para **generar** el `openapi.yaml` sí está bien (tarea 5).
   - Después de cambiar el backend, reinicia el backend local (detén el `java` del 8080 y lanza `./mvnw spring-boot:run` en segundo plano) para que la usuaria lo vea.
2. Hay cambios sin confirmar de una sesión anterior. Están bien y **no se tocan**:
   - **De la corrección de V22:** `V22__orden_permiso_horario.sql`, `AdministracionTest.java`, `05-base-datos.md`, `diccionario-datos.md` y `PROGRESO.md`.
   - **Previos, de la usuaria:** `README.md` y `docs/operacion-servidor.md`.
3. Enunciado del examen, resumido:
   - **Pruebas:** `mvn test` en verde, ≥ 3 pruebas unitarias AAA con Mockito y ≥ 1 `@WebMvcTest`.
   - **Docker:** `backend/Dockerfile` y `frontend/Dockerfile` multietapa, y `docker-compose.yml` con la pila completa, red interna, volumen, healthcheck y `depends_on`. Secretos en `.env` y una plantilla `.env.example`.
   - **CI:** `.github/workflows/ci.yml` en push y PR a `main`.
   - **Auditoría:** OWASP Top 5 asistida por IA, con antes y después.
   - **Documento:** un PDF con portada, trazabilidad, 4 evidencias, la bitácora OWASP y la argumentación.
   - **Artefactos del Hito 1 y el Hito 2 en `/docs`:** historias de usuario en **Gherkin**, RN, RNF, **`openapi.yaml`**, C4, diccionario, SOLID y ADR.

## Diagnóstico (punto de partida)

| Requisito | Estado | Tarea |
|---|---|---|
| Pruebas unitarias AAA + Mockito (≥ 3, flujo principal + 2 RN) | ✅ `agenda/ServicioCitasUnitarioTest` (15 pruebas, `// Arrange / Act / Assert`, RN-01 a RN-03) | — (solo citarlas) |
| `@WebMvcTest` con 201/409/422 y formato de error | ✅ `agenda/controller/ControladorCitasWebMvcTest` | — (solo citarlas) |
| `mvn test` en verde | ✅ según `PROGRESO.md` (1162 pruebas); falta la corrida de evidencia | 8 |
| `backend/Dockerfile` multietapa, JRE Alpine, sin root | ✅ (Java 17, justificado) | 7 |
| `frontend/Dockerfile` multietapa + Nginx con proxy a `/api/v1/` | ⚠️ existe como `nginx/Dockerfile` (HTTPS de producción) | 2 |
| `docker-compose.yml` con toda la pila, red interna, healthchecks | ⚠️ hoy solo trae `db` + Mailpit; la pila completa está en `docker-compose.prod.yml` (exige certificado) | 2 |
| Sin contraseñas quemadas | ⚠️ `docker-compose.yml` trae `POSTGRES_PASSWORD: coretech_dev` y `application.yml` (dev) la repite | 2 |
| `.env` ignorado + `.env.example` | ✅ | 2 (agregar variables nuevas) |
| `.github/workflows/ci.yml` | ❌ solo hay `dependabot.yml` | 1 |
| Auditoría OWASP con antes/después | ❌ no hay bitácora; hallazgo real detectado (ver tarea 3) | 3 |
| `openapi.yaml` en `/docs` | ❌ | 5 |
| Historias de usuario en Gherkin | ❌ están en tablas | 4 |
| C4 nivel 3 y diccionario al día | ⚠️ faltan los módulos `especialidad` y `dashboard`, la flecha de `acceso` está mal y faltan 2 tablas | 6 |
| Documento PDF | ❌ | 7, 8 y 9 |

---

## Tarea 1 · Pipeline de GitHub Actions

**Dónde:** `prototipo/.github/workflows/ci.yml`. El repositorio de GitHub es `prototipo/` y la rama es `main`.

**Qué hacer:**
- Que se ejecute en `push` y en `pull_request` hacia `main`. Agrega también `workflow_dispatch`.
- **Job `backend`** (`ubuntu-latest`, `working-directory: backend`):
  - `actions/checkout@v4` y `actions/setup-java@v4` con `distribution: temurin`, `java-version: '17'` y `cache: maven`.
  - Corre `./mvnw -B clean test`. `mvnw` ya está con LF y es ejecutable en git; si falla por permisos, usa `bash mvnw`.
  - Las pruebas usan Testcontainers (PostgreSQL 15). `ubuntu-latest` trae Docker, así que no hace falta configurar nada más.
  - Las pruebas de `MedicionCorreos*` se omiten solas sin Mailpit.
  - Sube `backend/target/surefire-reports` como artefacto **solo si falla** (`if: failure()`).
- **Job `frontend`** (`working-directory: frontend`): `actions/setup-node@v4` con `node-version: '22'`, `cache: npm` y `cache-dependency-path: frontend/package-lock.json`. Después `npm ci`, `npm run lint`, `npm test` y `npm run build`.
- **Opcional, recomendado:** un job `docker` que construya las dos imágenes (`docker build backend` y `docker build frontend`) sin publicarlas, para probar los Dockerfile en cada PR.
- `concurrency` por rama con `cancel-in-progress: true`. Permisos mínimos: `permissions: contents: read`.
- Comentarios en español al inicio de cada job.

**Comprobar:**
- Valida el YAML (por ejemplo con `npx --yes @action-validator/cli .github/workflows/ci.yml`, o al menos revisa la sintaxis a mano).
- La prueba real ocurre cuando la usuaria hace push. Dile que revise la pestaña **Actions** y que esa captura es la evidencia 4.
- El backend tarda unos 8 a 10 minutos en CI.

---

## Tarea 2 · Docker según el enunciado (sin tocar producción)

`docker-compose.prod.yml` y `nginx/` son lo que corre en Azure. **No los cambies.** Lo nuevo es para que el evaluador levante todo con un solo comando y por HTTP en su equipo.

### 2.1 `frontend/Dockerfile` (nuevo)
- **Etapa 1:** `node:22-alpine`, `npm ci` y `npm run build`.
- **Etapa 2:** `nginx:1.27-alpine` con `COPY --from=... /app/dist /usr/share/nginx/html` y la configuración `frontend/nginx.conf`.
- El contexto de construcción es `frontend/`. Agrega `frontend/.dockerignore` con `node_modules`, `dist`, `test-results`, `playwright-report` y `e2e`.

### 2.2 `frontend/nginx.conf` (nuevo, solo HTTP, puerto 80)
- Copia lo útil de `nginx/coretech.conf`:
  - SPA con `try_files $uri /index.html`.
  - `/assets/` con caché larga.
  - `location = /salud` con 200 (para el healthcheck).
  - gzip para el JS y el CSS, **no** para la API.
  - `client_max_body_size 30m`.
  - `server_tokens off`.
- `location /api/v1/` con `proxy_pass http://api:8080;`. **Sobrescribe** `X-Forwarded-For` con `$remote_addr` (no uses `$proxy_add_x_forwarded_for`; el porqué está en `nginx/coretech.conf`). Agrega `gzip off`.
- Encabezados de seguridad: los de `nginx/encabezados-seguridad.conf` **sin** `Strict-Transport-Security` y **sin** `upgrade-insecure-requests` en la CSP. Por HTTP, el navegador intentaría pasar a HTTPS y la pantalla se rompería. Ponlos en línea dentro de este archivo, no en el snippet de producción.

### 2.3 `docker-compose.yml` con la pila completa
- Servicios:
  - **`db`:** `postgres:15`, con volumen `datos_pg`, healthcheck `pg_isready` y el puerto `5432:5432` (lo sigue usando el desarrollo local).
  - **`correo`:** Mailpit, con los puertos 1025 y 8025.
  - **`api`:** `build: ./backend`.
  - **`frontend`:** `build: ./frontend`, con el puerto `8088:80`.
- **Red interna** declarada, por ejemplo `networks: { interna: {} }`, y todos los servicios en ella.
- **`api`:**
  - `SPRING_PROFILES_ACTIVE=dev,docker`. **El perfil `docker` es nuevo** en `application.yml`:
    - `spring.datasource.url: jdbc:postgresql://db:5432/coretech`
    - `spring.mail.host: correo`
    - `coretech.url-portal: http://localhost:8088`
    - `coretech.origenes-permitidos: http://localhost:8088`
    - `coretech.archivos.directorio: /datos/archivos`
  - Con `dev` se cargan los datos demo, así el evaluador puede entrar con las cuentas demo (contraseña `Prueba#12345`; ver `docs/hito-1/07-prototipo.md`).
  - El `Dockerfile` del backend fija `SPRING_PROFILES_ACTIVE=prod`; aquí se sobrescribe con la variable de entorno.
  - Volumen `archivos:/datos/archivos`.
  - `depends_on: db: condition: service_healthy` (y `correo`).
  - Healthcheck con **GET** (no HEAD; ver P24): `wget -q -O /dev/null http://localhost:8080/api/v1/servicios || exit 1`, con `start_period: 60s`.
  - **Sin `ports`:** solo el frontend le habla. Así tampoco choca con el `spring-boot:run` local del 8080.
- **`frontend`:** `depends_on: api: condition: service_healthy` y healthcheck `wget -q -O /dev/null http://127.0.0.1/salud || exit 1`.
- **Secretos sin valores quemados:** `POSTGRES_PASSWORD: ${CORETECH_DB_CLAVE:?Falta CORETECH_DB_CLAVE en .env}`. La API recibe `SPRING_DATASOURCE_PASSWORD: ${CORETECH_DB_CLAVE}` y, si existen, `CORETECH_SESION_SECRETO` y `CORETECH_CIFRADO_CLAVE`.
- En el perfil `dev` de `application.yml`, cambia `password: coretech_dev` por `password: ${CORETECH_DB_CLAVE}` (el perfil `dev` ya importa `../.env`).
- Agrega `CORETECH_DB_CLAVE` a `.env.example` con un comentario y **sin valor real**.
- **Aviso para la usuaria:** su volumen de desarrollo ya existe con la clave `coretech_dev` (PostgreSQL ignora la variable después de crear la base). En su `.env` local debe poner `CORETECH_DB_CLAVE=coretech_dev`. Díselo y **no edites su `.env` sin que te lo pida**.
- Comprueba que el perfil `e2e` siga funcionando: también parte de `dev`, así que lee la clave del `.env`.

### 2.4 Documentar el cambio de uso
- Para desarrollar ahora se levanta solo la base y el correo: `docker compose up -d db correo`. Así no corre una segunda API contra la misma base: las tareas programadas y la cola de correos se duplicarían.
- Actualiza esa instrucción en:
  - `README.md`, **con cuidado**: tiene cambios sin confirmar de la usuaria. Edita solo la línea necesaria.
  - El comentario de `frontend/playwright.config.ts`.
  - La cabecera de `docker-compose.yml`.
  - `CLAUDE.md`, en «Pruebas E2E» y donde diga `docker compose up -d`.
- Para la pila completa: `docker compose up --build -d` y luego `docker ps`. El portal queda en `http://localhost:8088`.

**Comprobar:**
- `docker compose config` es válido.
- `docker compose up --build -d` deja los 4 contenedores `healthy` en `docker ps`.
- En `http://localhost:8088` se puede iniciar sesión con una cuenta demo y agendar una cita.
- `docker compose exec db psql -U coretech -d coretech -c "select codigo, estado from citas order by created_at desc limit 3"` muestra la cita.
- El desarrollo local sigue funcionando: `docker compose up -d db correo` + `./mvnw spring-boot:run` + `npm run dev`.
- `./mvnw test` sigue en verde (el perfil `test` no usa la clave).

---

## Tarea 3 · Auditoría OWASP asistida por IA (con un hallazgo real)

**Alcance:** `acceso/controller/ControladorAuditoria` + `acceso/service/ServicioAuditoria` + `acceso/repository/ConsultaAuditoriaJdbc`. Para BOLA, agrega también `agenda/controller/ControladorCitas` + `ServicioCitas`.

### 3.1 Revisar las 5 categorías y dejar evidencia de cada una
Para cada categoría, cita el archivo y la línea:

| Categoría | Qué revisar | Lo que ya se vio |
|---|---|---|
| BOLA / IDOR | Que un cliente no vea la cita o el proyecto de otro (404, no 403) y que la auditoría pida `seguridad.auditoria` | Prueba existente en `ServicioCitasUnitarioTest` / `CitasTest` (búscala) e `InventarioEndpointsTest` |
| Exposición de secretos | `.env` en `.gitignore`, `toString()` sin contraseñas, nada en el historial | `SeguridadTransversalTest`; `git log --all --name-only` sin `.env` ni llaves. **Hallazgo:** `POSTGRES_PASSWORD: coretech_dev` quemada en `docker-compose.yml` (se corrige en la tarea 2: es el segundo antes/después) |
| Inyección SQL/JPQL | Consultas con parámetros `?`; el `LIKE` escapa `%`, `_` y `\` | `ConsultaAuditoriaJdbc.donde()` |
| Validación de entradas | `@Valid`, límites (`q` de máximo 80, rango de un año, máximo 10.000 filas) | `ServicioAuditoria.filtro()` |
| Fuga de stack traces | Manejador global con `catch` genérico que no devuelve el mensaje; perfil `prod` con `include-stacktrace: never` | `ManejadorGlobalErrores.otros()` y `application.yml` |

### 3.2 Hallazgo real que hay que corregir: inyección de fórmulas en el CSV (CWE-1236, OWASP A03 Injection)
- **Dónde:** `ServicioAuditoria.celda()`, cerca de la línea 273. Solo neutraliza celdas que empiezan con `=`, `+`, `-` o `@`.
- **El problema:** la guía de OWASP («CSV Injection») también incluye el **tabulador (0x09)** y el **retorno de carro (0x0D)**, y Excel trata igual los signos de ancho completo `＝ ＋ － ＠`.
- **Cómo se explota:** el nombre de un cliente (que él mismo escribe al registrarse) o un valor de `cambios` llega tal cual al CSV que descarga la administradora. Un cliente que se registre con un nombre que empiece con tabulador o con `＝` seguido de una fórmula logra que la celda se evalúe al abrir el archivo en Excel.
- **Pruebas primero** (patrón AAA, unitarias, sin Spring): en `src/test/java/co/coretech/portal/acceso/service/`, por ejemplo `CeldaCsvTest` (`celda` es `static` y de paquete). Casos:
  - `"=1+1"`, `"+1"`, `"-1"`, `"@SUMA(A1)"` → empiezan con `'`.
  - `"\t=1+1"`, `"\r=1+1"`, `"＝1+1"`, `"＋1"`, `"－1"`, `"＠x"` → empiezan con `'`. **Estos fallan antes del arreglo: guarda la salida como evidencia del «antes».**
  - Comillas: `a"b` → `"a""b"`.
  - Texto normal sin cambios: `"Laura Gómez"` → `"Laura Gómez"`.
  - `null` → `""`.
- **Arreglo:** amplía el conjunto de caracteres peligrosos con `\t`, `\r`, `＝`, `＋`, `－` y `＠`. Actualiza el Javadoc (en español) citando OWASP.
- **No cambies** el formato del CSV (BOM, separador, `\r\n`), porque lo usan las pruebas de HU-22.
- Guarda el **antes y el después**: el fragmento original (`git show HEAD:backend/src/main/java/co/coretech/portal/acceso/service/ServicioAuditoria.java`), el `git diff` y la salida de la prueba roja y luego verde.

### 3.3 Bitácora
`docs/hito-3/auditoria-owasp.md` con:
1. **El prompt estructurado** que se usó: rol, alcance (archivos), las 5 categorías, formato de salida (hallazgo, severidad, archivo:línea, evidencia, corrección propuesta) y restricciones (no cambiar el contrato de la API, pruebas primero).
2. La tabla de la sección 3.1.
3. **Dos hallazgos corregidos, con su antes y después:**
   - La inyección de fórmulas en el CSV: código vulnerable, código corregido, prueba y explicación del riesgo.
   - La clave quemada en `docker-compose.yml` (tarea 2).
4. **Hallazgos ya corregidos en el historial** (como contexto, citando el commit si se encuentra con `git log -S`):
   - Contraseñas en el `toString()` de los records (P24).
   - 403 que no quedaban en la auditoría (P24).
   - `X-Forwarded-For` falsificable (P24).
   - `destinoSeguro` con tabuladores (2026-12-01).

**Comprobar:** `./mvnw test -Dtest=CeldaCsvTest,AdministracionTest` en verde. Reinicia el backend local.

---

## Tarea 4 · Historias de usuario en Gherkin

**Dónde:** `docs/hito-1/gherkin/`, un `.feature` por módulo:
- `agenda.feature` (HU-01, 08, 09 y 10)
- `proyectos.feature` (HU-02, 17, 27, 28, 29 y 30)
- `seguimiento.feature` (HU-03, 04, 11, 12 y 13)
- `acceso.feature` (HU-05, 06, 20, 21 y 22)
- `comunicacion.feature` (HU-14, 15, 16 y 24)
- `catalogo.feature` (HU-07, 18 y 19)
- `especialidad.feature` (HU-25 y 26)
- `dashboard.feature` (HU-23)

**Reglas:**
- Gherkin en español: `# language: es` y las palabras clave `Característica`, `Antecedentes`, `Escenario`, `Esquema del escenario`, `Dado`, `Cuando`, `Entonces`, `Y`, `Pero` y `Ejemplos`.
- **Traducción fiel de `docs/hito-1/03-historias-usuario.md`:** por cada HU, un escenario del camino feliz y un escenario por cada excepción, con su código HTTP y el mensaje exacto. **No inventes reglas.** Si algo no está claro, deja un comentario `# Duda:` y avísalo.
- Etiquetas `@HU-01 @RN-01` en cada escenario, para la trazabilidad.
- Agrega en `03-historias-usuario.md` una línea al inicio que remita a `gherkin/`.

**Comprobar:** que cada HU de la tabla índice tenga su `Característica` o sus escenarios, y que los mensajes coincidan con los del código (búscalos en los servicios con `grep`).

---

## Tarea 5 · Contrato `openapi.yaml`

- Con el backend local corriendo (perfil `dev`, Swagger activo): `curl -s http://localhost:8080/v3/api-docs.yaml -o docs/hito-1/openapi.yaml`.
- Revisa que tenga los **113** endpoints (cuenta las operaciones) y el título y la versión de la API. Si `info` sale genérico, agrega un `@OpenAPIDefinition` en español (título «API del portal CoreTech Solutions», versión, descripción) en una clase de configuración de `compartido` y vuelve a generar.
- Si `curl` no está disponible: `Invoke-WebRequest` en PowerShell.
- En `04-api.md`, una línea que diga que el contrato generado está en `openapi.yaml` y que `04-api.md` sigue siendo la referencia de reglas y mensajes.

---

## Tarea 6 · C4 y diccionario de datos al día

- **`docs/hito-2/c4/3-componentes.mmd`:**
  - Agrega los subgrafos de los módulos `especialidad` (`ControladorDesarrolladores`, `ControladorEquipos` → `ServicioDesarrolladores`, `ServicioEquipos` → `EquipoConsultasJdbc`…) y `dashboard` (`ControladorDashboard` → `ServicioDashboard` → `DashboardJdbc`, solo lectura).
  - Agrega a `agenda` `ServicioConfiguracionAgenda` y `FestivosColombia`, y a `acceso` `ServicioVerificacionCorreo`.
  - **Corrige la flecha:** `acceso` NO publica `AvisoSolicitado`. Publica `ClienteRegistrado`, que convierte `AvisosDeAcceso` (D-52). Quita `Acceso` de la línea `publishEvent(AvisoSolicitado)` y agrega `Acceso -.->|"ClienteRegistrado"| ComSrv`.
  - Saca los nombres reales con `ls` de cada paquete, no los inventes.
- **Regenera las imágenes:** `npx -y @mermaid-js/mermaid-cli -i docs/hito-2/c4/3-componentes.mmd -o docs/hito-2/img/3-componentes.svg` (y `.png`).
- **`docs/hito-2/diccionario-datos.md`:** agrega `desarrolladores` e `integrantes_equipo`, con columnas y restricciones sacadas de las migraciones (`grep -n "CREATE TABLE desarrolladores" -A30`).
- Avisa a la usuaria que el Word `Parcial2-CoreTech-Documento-Maestro.docx` es del 25 de noviembre y no tiene estos cambios. No lo edites salvo que lo pida.

---

## Tarea 7 · Documento de entrega (borrador en Markdown)

**Dónde:** `docs/hito-3/entrega-final.md`. Las capturas van en `docs/hito-3/evidencias/` (las toma la usuaria; tarea 9). Secciones, en el orden del enunciado:

1. **Portada:**
   - Nombre del proyecto: «CoreTech Solutions — Portal de seguimiento de proyectos».
   - Integrantes: **pregúntale a la usuaria**, no los inventes.
   - Repositorio: `https://github.com/Melissa14F/CoreTech-Solutions`. Pregúntale si es público.
   - Portal desplegado: `https://coretech-melissa.northcentralus.cloudapp.azure.com`.
2. **Trazabilidad Hito 1 → Hito 2 → Hito 3:**
   - Resumen ejecutivo: el problema, en 1 párrafo, tomado de `CLAUDE.md` y `01-requerimientos.md`.
   - La arquitectura: monolito modular con 9 módulos y capas, citando el ADR-001.
   - **La tabla RN → prueba:** copia y adapta la de `PROGRESO.md`, sección «Reglas de negocio → clase y prueba», con las 31 reglas. Verifica que cada prueba citada exista (`grep`).
   - Lo nuevo del Hito 3: CI, Docker, OWASP, Gherkin y `openapi.yaml`.
3. **Evidencias:** 4 subsecciones con el comando exacto, la captura (`![…](evidencias/…png)`) y un comentario de 2 a 3 líneas sobre qué demuestra:
   1. `mvn test` con `BUILD SUCCESS`.
   2. `docker compose up --build -d` + `docker ps` en `healthy`.
   3. El flujo de punta a punta en el navegador + la consulta en PostgreSQL.
   4. La pestaña Actions en verde.
4. **Bitácora OWASP:** un resumen de `auditoria-owasp.md` con el prompt, los dos hallazgos, el antes y el después, y el riesgo mitigado.
5. **Argumentación arquitectónica:** las 3 preguntas, respondidas con ejemplos concretos del repositorio:
   - **Cómo el Hito 1 y el Hito 2 guiaron a la IA:**
     - `CLAUDE.md` como memoria del proyecto.
     - Las HU con sus excepciones y códigos HTTP.
     - `ModularidadTest` y `CapasDelModuloTest`, que hacen fallar el build si se rompe una capa o un módulo.
     - `InventarioEndpointsTest`, que obliga a declarar el permiso de cada endpoint.
     - Los ADR.
     - Los mensajes exactos de las HU usados en las pruebas.
   - **Mockito frente a MockMvc:**
     - Mockito aísla el servicio y prueba reglas puras con un reloj fijo, sin Spring ni base. Ejemplo: `ServicioCitasUnitarioTest`.
     - `@WebMvcTest` levanta solo la capa web: serialización, `@Valid`, el manejador global, los códigos HTTP y el formato `{errores:[…]}`. Ejemplo: `ControladorCitasWebMvcTest`.
     - Además hay pruebas de integración con Testcontainers contra un PostgreSQL real (disparadores, restricciones).
   - **Qué resuelven el Dockerfile multietapa, el healthcheck y CI:**
     - Imagen sin JDK ni Maven: más pequeña y con menos superficie de ataque, y usuario sin root.
     - Healthcheck + `depends_on: service_healthy`: la API no arranca antes de que la base acepte conexiones, y Nginx no recibe tráfico hasta que la API responde (en P24 se aprendió que el healthcheck debe usar GET).
     - CI: nada llega a `main` sin compilar ni pasar las pruebas.
6. **Decisión de versiones (Java 17 y PostgreSQL 15 en lugar de JDK 21 y PostgreSQL 16):**
   - RNF-11 del Parcial fija Java 17 y está en `01-requerimientos.md`.
   - El portal ya está en producción en Azure con PostgreSQL 15: un cambio de versión mayor exige `pg_dump`/`pg_restore` (no es compatible en caliente).
   - Testcontainers prueba contra la misma versión de producción (paridad entre desarrollo y producción).
   - Spring Boot 3.5 soporta 17 y 21, así que subir después es un cambio aislado de `java.version` y de la imagen base.
   - Java 21 ya se había evaluado y descartado (ver `CLAUDE.md`, «Java 17»).
   - Termina con lo que haría falta para migrar, en 3 pasos.

---

## Tarea 8 · Verificación completa

En este orden, guardando la salida para el documento:
1. `cd backend; ./mvnw clean test`: `BUILD SUCCESS`, 0 fallos. Anota el número de pruebas.
2. `cd frontend; npm run lint; npm test; npm run build` (desde PowerShell).
3. `docker compose up --build -d` y `docker ps`: 4 contenedores `healthy`.
4. En el navegador (herramienta de navegador de la sesión), en `http://localhost:8088`: iniciar sesión con una cuenta demo de cliente, agendar una cita y verla en «Mis citas». Luego la consulta `psql` de la tarea 2.
5. `docker compose down` (sin `-v`) y vuelve a dejar el desarrollo como estaba: `docker compose up -d db correo` y reinicia el backend local.
6. Actualiza `PROGRESO.md` con una sección «Hito 3 (examen final, 2026-12-xx)»: qué se hizo, las cifras y lo que falta.
7. Agrega a `CLAUDE.md` la fila de la tabla «Dónde está cada cosa» que apunte a `prototipo/docs/hito-3/`.

---

## Tarea 9 · Lo que hace la usuaria (dáselo como lista)

1. Poner `CORETECH_DB_CLAVE=coretech_dev` en su `.env` local (tarea 2).
2. Hacer los commits (tarea 10) y el push a `main`.
3. **Capturas** para `docs/hito-3/evidencias/`, con estos nombres:
   - `1-mvn-test.png`
   - `2-docker-ps.png`
   - `3a-flujo-navegador.png` y `3b-postgres.png`
   - `4-actions.png`
4. Darte los nombres de los integrantes y confirmar que el repositorio es público.
5. Volver a desplegar en Azure si quiere que producción tenga V22 y la corrección del CSV (`docs/operacion-servidor.md`, sección 5).

Cuando estén las capturas: genera el **PDF** de `entrega-final.md` con la habilidad de PDF (o con `npx -y md-to-pdf docs/hito-3/entrega-final.md`). Revisa que se vean las imágenes y las tablas, y guárdalo como `docs/hito-3/Entrega-Final-CoreTech.pdf`.

## Tarea 10 · Commits sugeridos (los hace la usuaria)

1. `Corrige el orden del permiso de horario en la matriz de permisos` (V22, ya hecho).
2. `Agrega el pipeline de integración continua`
3. `Agrega el Dockerfile del frontend y la pila completa en docker-compose`
4. `Neutraliza todas las fórmulas en el CSV de la auditoría (OWASP)`
5. `Agrega las historias de usuario en Gherkin y el contrato openapi.yaml`
6. `Actualiza el C4 y el diccionario de datos`
7. `Agrega el documento y la bitácora del examen final`

Recuerda: no incluyas `README.md` ni `docs/operacion-servidor.md` en un commit sin preguntarle. Tienen cambios suyos.
