<div class="portada" align="center">

<p style="margin:0; line-height:16pt;"><b>EXAMEN FINAL<br>PROYECTO INTEGRADOR – HITO 3<br>CORETECH SOLUTIONS: PORTAL DE SEGUIMIENTO DE PROYECTOS</b></p>
<p style="margin:128pt 0 0; line-height:16pt;"><b>ELABORADO POR:</b></p>
<p style="margin:6pt 0 0; line-height:16pt;"><b>MELISSA FERNANDA BELTRAN REMOLINA</b></p>
<p style="margin:114pt 0 0; line-height:16pt;"><b>DOCENTE:<br>YAN CARLOS ANGARITA</b></p>
<p style="margin:98pt 0 0; line-height:19pt;"><b>TECNOLÓGICO DE ANTIOQUIA INSTITUCIÓN UNIVERSITARIA<br>FACULTAD DE INGENIERÍA<br>INGENIERÍA DE SOFTWARE II</b></p>
<p style="margin:122pt 0 0; line-height:19pt;"><b>CÚCUTA<br>2026</b></p>

</div>

## 1. Trazabilidad Hito 1 → Hito 2 → Hito 3

### 1.1 Resumen ejecutivo

CoreTech Solutions es una empresa de software de Cúcuta que construye sistemas nuevos para otras empresas. El portal
cubre su recorrido con el cliente sin pedirle conocimientos técnicos: el cliente agenda una cita, el equipo arma un plan
de trabajo con su cotización, el cliente lo aprueba y sigue el avance de su proyecto por fases hasta la garantía. Los
roles son cliente, desarrollador (Product Owner) y administrador.

- **Repositorio:** <https://github.com/Melissa14F/CoreTech-Solutions>
- **Portal desplegado:** <https://coretech-melissa.northcentralus.cloudapp.azure.com>

### 1.2 Arquitectura

Monolito modular con capas internas ([ADR-001](../hito-2/adr/ADR-001-monolito-modular.md)): API en Java 17 con
Spring Boot 3.5, PostgreSQL 15 y una SPA en React 18 servida por Nginx. Nueve módulos (`acceso`, `agenda`, `proyectos`,
`seguimiento`, `comunicacion`, `catalogo`, `especialidad`, `dashboard`, `compartido`) con las capas `controller`, `dto`,
`service`, `domain` y `repository`. `ModularidadTest` y `CapasDelModuloTest` hacen fallar la compilación si se rompe un
límite.

![Diagrama C4 de componentes](../hito-2/img/3-componentes.png)

### 1.3 Artefactos de los Hitos 1 y 2

| Artefacto | Ubicación en el repositorio (`docs/`) |
|---|---|
| Historias de usuario en Gherkin (HU-01 a HU-30) | `hito-1/gherkin/` (fuente: `hito-1/03-historias-usuario.md`) |
| Reglas de negocio (RN-01 a RN-31) | `hito-1/02-reglas-negocio.md` |
| Requerimientos funcionales y no funcionales (RNF-01 a RNF-14) | `hito-1/01-requerimientos.md` |
| Contrato de la API | `hito-1/openapi.yaml` (113 operaciones) y `hito-1/04-api.md` |
| C4 (contexto, contenedores y componentes) | `hito-2/c4/` e `hito-2/img/` |
| Diccionario de datos | `hito-2/diccionario-datos.md` |
| SOLID y patrones | `hito-2/solid-y-patrones.md` |
| Decisiones de arquitectura (ADR-001 a ADR-004) | `hito-2/adr/` |

### 1.4 Reglas de negocio → código → prueba

El texto de cada regla está en `docs/hito-1/02-reglas-negocio.md`. Las clases están bajo `co.coretech.portal` y las
pruebas bajo `backend/src/test/java/co/coretech/portal`.

| RN | Dónde se cumple | Prueba |
|---|---|---|
| RN-01 | `agenda.service.ServicioDisponibilidad.esFranjaAgendable`, `agenda.repository.HorarioLaboral` | `DisponibilidadTest`, `CitasTest`, `ServicioCitasUnitarioTest` (límites de 24 h y 30 días con reloj fijo) |
| RN-02 | índice `ux_cita_franja`; `ServicioCitas` (`saveAndFlush`) | `CitaRepositorioDataJpaTest`, `GestionCitasTest` |
| RN-03 | `ServicioCitas`, `CitaRepositorio` | `CitasTest`, `CitaRepositorioDataJpaTest` |
| RN-04 | `proyectos.service.ServicioProyectos` + `CitasParaProyectosJdbc` | `ProyectosTest` |
| RN-05 | `ServicioProyectos` + `EquipoConsultas.bloquear/activo` (`FOR UPDATE`) | `ProyectosTest.elEquipoSinCupoNoRecibeOtroProyecto`, `PlanTrabajoTest` (el rechazo libera el cupo), `EspecialidadTest` (cupo 1 a 3) |
| RN-06 | `ServicioProyectos`, `PlanesJdbc` (copia de la plantilla) | `ProyectosTest` |
| RN-07 | `ServicioSeguimiento`, `ControladorPasos` (Product Owner del equipo; otro: 403) | `SeguimientoTest`, `MensajesTest` |
| RN-08 | `seguimiento.service.ServicioFases`, `tg_recalcular_avance` | `FasesTest` |
| RN-09 | `ServicioSeguimiento` (nota de 20 a 400; corrección de 20 a 500); disparadores de inmutabilidad | `SeguimientoTest.laNotaDebeTenerDe20A400…`, `…unaCorreccionAdmite…500…`, `InmutabilidadTest` |
| RN-10 | `NoEncontradoException` (404) en cada controlador de proyecto, con auditoría | `SeguimientoTest`, `InventarioEndpointsTest` |
| RN-11 | `ServicioCitas.cancelar`, `ServicioGestionCitas.cancelarComoAdmin` | `CitasTest`, `GestionCitasTest` |
| RN-12 | `ServicioGestionCitas` (confirmar con enlace si es virtual) | `GestionCitasTest` |
| RN-13 | `ServicioFases`, `TareasSeguimiento` (garantía y cierre) | `FasesTest`, `TareasSeguimientoTest` |
| RN-14 | `comunicacion.service.ServicioMensajes`, `ServicioReuniones` | `MensajesTest`, `ReunionesTest` |
| RN-15 | `ServicioReuniones`, `SolicitudesReunionJdbc` | `ReunionesTest` |
| RN-16 | `ServicioFases`, `ServicioSeguimiento`, `SeguimientoJdbc` | `FasesTest` |
| RN-17 | `ServicioFases`, `TareasSeguimiento` (aprobación automática a 3 días hábiles) | `FasesTest`, `TareasSeguimientoTest` |
| RN-18 | `acceso.service.ServicioUsuarios`, `especialidad.service.ServicioEquipos`, `ServicioAutenticacion` | `AccesoTest.ContrasenaTemporal`, `EspecialidadTest`, `AdministracionTest` |
| RN-19 | `acceso.service.ServicioPermisos`, `PermisosJdbc`; base de datos | `AdministracionTest.Permisos` (celdas fijas por RN-07 y por el administrador), `TraductorErroresBaseDatosTest` |
| RN-20 | `compartido.service.RegistroAuditoria`; disparadores de la auditoría | `RegistroAuditoriaTest`, `AdministracionTest.laAuditoriaNoSeEditaNiSeBorra`, `InmutabilidadTest` |
| RN-21 | `catalogo.service` (ocultar en vez de borrar), `CitasDeServicios`, `PlanesDeServicios` | `CatalogoTest` |
| RN-22 | `acceso.service.PoliticaContrasena` | `AccesoTest.Registro.contrasenaQueNoCumpleRn22Da422`, `…contrasenasDistintasDa422…`, `…masDe72BytesDa422…` |
| RN-23 | `agenda.service.ServicioDisponibilidad`, `PaisesYZonas`, `DtoCitas` (dos horas) | `DisponibilidadTest` (Nueva York, Madrid, Sídney, Los Ángeles), `CitasTest`, `GestionCitasTest` |
| RN-24 | `ServicioGestionCitas`, `CuestionarioCitaRepositorio` (tabla inmutable) | `GestionCitasTest`, `InmutabilidadTest` |
| RN-25 | `ServicioDesarrolladores`, `ServicioEquipos` | `EspecialidadTest` |
| RN-26 | `ServicioDesarrolladores`, `ServicioEquipos`, `ServicioUsuarios` | `EspecialidadTest`, `AdministracionTest` |
| RN-27 | `ServicioPlan`, `ServicioPlantillas`, `ServicioProyectos` | `PlanTrabajoTest`, `PlantillasTest`, `ProyectosTest`, `MigracionV3Test` |
| RN-28 | `ServicioPlantillas.validar` (se reutiliza para el plan), restricciones de la base | `PlantillasTest`, `PlanTrabajoTest`, `CatalogoTest` |
| RN-29 | `ServicioPlan`, `PlanesJdbc`, `TareasPlan` | `PlanTrabajoTest`, `TareasPlanTest`, `CalendarioHabilTest` |
| RN-30 | `proyectos.service.ServicioCambiosPlan`, `CambiosPlanJdbc` | `CambiosPlanTest` (los cinco tipos de punta a punta) |
| RN-31 | `ServicioFases`, `TareasSeguimiento`, `DashboardJdbc` | `FasesTest`, `TareasSeguimientoTest` |

### 1.5 Qué agrega el Hito 3

- **Integración continua:** `.github/workflows/ci.yml` (pruebas del backend; lint, pruebas y build del frontend; y
  construcción de las dos imágenes) en cada push y Pull Request hacia `main`.
- **Contenedores:** `frontend/Dockerfile` multietapa y `docker-compose.yml` con la pila completa, red interna,
  volúmenes, healthchecks y `depends_on`; la contraseña de la base sale de `.env`.
- **Seguridad:** auditoría OWASP asistida por IA con tres hallazgos corregidos.
- **Documentación:** historias en Gherkin, `openapi.yaml`, C4 de componentes y diccionario al día.

---

## 2. Evidencias

Para repetirlas: copiar `.env.example` a `.env`, poner un valor en `CORETECH_DB_CLAVE` y tener Docker encendido.

### Cuentas de prueba

Sirven en el entorno local (`docker compose up --build -d`, http://localhost:8088). Todas usan la contraseña `Prueba#12345` y solo existen en el perfil `dev`, no en el portal desplegado.

| Rol | Persona | Correo |
|---|---|---|
| Cliente | Laura Gómez | `laura.gomez@correo.com` |
| Desarrollador (Product Owner) | Andrés Pérez | `andres.perez@coretechsolutions.co` |
| Administradora | Patricia León | `patricia.leon@coretechsolutions.co` |

### 2.1 Pruebas automáticas

```powershell
cd backend; .\mvnw.cmd clean test
```

![mvn test con BUILD SUCCESS](evidencias/1-mvn-test.png)

![La misma corrida en la terminal](evidencias/1b-mvn-test-terminal.png)

La corrida de la captura (2026-12-02) ejecutó 1.176 pruebas del backend sin fallos ni omitidas (y 408 del frontend con `npm test`); con las 3 pruebas que se agregaron después por la auditoría son 1.179, también sin fallos. Incluyen pruebas unitarias AAA con Mockito (por ejemplo `ServicioCitasUnitarioTest`), pruebas
`@WebMvcTest` (`ControladorCitasWebMvcTest`) y pruebas de integración contra PostgreSQL 15 con Testcontainers.

### 2.2 Contenedores

```powershell
docker compose up --build -d
```

```powershell
docker ps
```

![docker compose up construye las imágenes y levanta los servicios](evidencias/2a-docker-compose-up.png)

![docker ps con los cuatro contenedores healthy](evidencias/2-docker-ps.png)

Un solo comando levanta la base, el correo de pruebas, la API y la SPA. Los cuatro contenedores se reportan
`healthy`. La API no publica puerto: solo se llega a ella a través de Nginx (<http://localhost:8088>).

### 2.3 Flujo de punta a punta

En <http://localhost:8088> se inicia sesión con una cuenta demo de cliente (`docs/hito-1/07-prototipo.md`), se agenda
una cita y se consulta en la base:

```powershell
docker compose exec db psql -U coretech -d coretech -c "select codigo, estado, fecha_hora, modalidad from citas order by created_at desc limit 3"
```

![Cita agendada en el navegador](evidencias/3a-flujo-navegador.png)

![La misma cita en PostgreSQL](evidencias/3b-postgres.png)

La cita que muestra la pantalla es la que quedó guardada: el recorrido pasa por la SPA, Nginx, la API y PostgreSQL.

### 2.4 Pipeline de CI

![Pestaña Actions con la ejecución CI #2 en verde](evidencias/4-actions.png)

![Los tres trabajos de la ejecución CI #2 en verde](evidencias/4b-actions-ejecucion.png)

Los tres trabajos (backend, frontend e imágenes de Docker) terminan en verde en un equipo limpio. La primera ejecución
(CI #1) falló: dos clases de prueba compartían datos y en Linux corren en otro orden. Se aislaron y la CI #2 pasó; en la
lista, la #1 aparece en cola por una falla de GitHub Actions de ese día.

---

## 3. Bitácora de auditoría OWASP

La versión completa está en [auditoria-owasp.md](auditoria-owasp.md).

**Prompt estructurado usado:**

```text
Rol: eres auditor de seguridad de aplicaciones web (Java 17, Spring Boot 3.5, PostgreSQL 15).

Alcance:
- Controlador, servicio y repositorio de la auditoría: ControladorAuditoria, ServicioAuditoria, ConsultaAuditoriaJdbc.
- Para BOLA/IDOR, además: ControladorCitas y ServicioCitas.
- Configuración relacionada: application.yml, docker-compose.yml, ManejadorGlobalErrores.

Revisa cinco categorías: BOLA/IDOR, exposición de secretos, inyección (SQL/JPQL y fórmulas en exportaciones),
validación de entradas y fuga de stack traces.

Formato de salida por hallazgo: severidad, archivo:línea, evidencia, cómo se explota, corrección propuesta.
Por categoría sin hallazgo: la defensa que existe y la prueba que la cubre.

Restricciones:
- No cambies el contrato de la API ni el formato del CSV.
- Antes de corregir, escribe la prueba que falla (patrón AAA).
- No des por buena una defensa que no hayas visto en el código.
```

### Resultado por categoría

Rutas relativas a `backend/src/`; `…` = `java/co/coretech/portal`.

| Categoría | Resultado | Evidencia en el código | Prueba que lo cubre |
|---|---|---|---|
| BOLA / IDOR (A01) | Sin hallazgo | La cita se busca por id **y** dueño: `main/…/agenda/service/ServicioCitas.java:178` (`findByIdAndClienteId`); la ajena responde 404. La auditoría exige `seguridad.auditoria`: `main/…/acceso/controller/ControladorAuditoria.java:29` | `ServicioCitasUnitarioTest.cancelarUnaCitaAjenaEs404`, `AdministracionTest.Auditoria.sinElPermisoSeguridadAuditoriaDa403`, `InventarioEndpointsTest` (todo endpoint declara su permiso) |
| Exposición de secretos (A05/A07) | **Hallazgos 2 y 3** (media) | `docker-compose.yml` y `application.yml` traían escritas la contraseña de la base y claves de desarrollo; ya no queda ninguna | `ClavesFueraDelRepositorioTest`; `docker compose config` sin la clave de la base falla con un mensaje claro |
| Inyección SQL/JPQL (A03) | Sin hallazgo | Todo valor va con `?`; el `LIKE` escapa `\`, `%` y `_`: `main/…/acceso/repository/ConsultaAuditoriaJdbc.java:114-136` | Pruebas de HU-22 en `AdministracionTest.Auditoria` |
| Inyección de fórmulas en CSV (A03, CWE-1236) | **Hallazgo 1** (media) | `main/…/acceso/service/ServicioAuditoria.java`, método `celda()` | `CeldaCsvTest` |
| Validación de entradas | Sin hallazgo; **refuerzo** en las citas | Auditoría: texto de máximo 80 caracteres (`ServicioAuditoria.java:192`), rango de máximo un año, exportación de máximo 10 000 filas (`:41`); filtros con valores fuera de lista → 422. Citas: `@Valid` en `ControladorCitas` y topes `@Size` en `DtoCitas` | `AdministracionTest.Auditoria`, `ControladorCitasWebMvcTest` |
| Fuga de stack traces (A05) | Sin hallazgo | El error inesperado responde un mensaje fijo y la traza solo va al registro: `main/…/compartido/controller/ManejadorGlobalErrores.java:186-198`; en producción `include-stacktrace: never` (`main/resources/application.yml`, perfil `prod`) | `ManejadorGlobalErroresTest.unErrorInesperadoDevuelve500SinElDetalleInterno` |

### Hallazgos corregidos

#### Hallazgo 1 · Inyección de fórmulas en el CSV de la auditoría

**Riesgo.** La administradora descarga la auditoría como CSV y la abre en una hoja de cálculo. El CSV incluye texto que
escriben otras personas (por ejemplo, el nombre que un cliente puso al registrarse). La función solo neutralizaba los
inicios `=`, `+`, `-` y `@`. La guía «CSV Injection» de OWASP incluye además el tabulador y el retorno de carro, y las
hojas de cálculo pueden tratar igual los signos de ancho completo (`＝ ＋ － ＠`). Un texto así podía llegar a evaluarse
como fórmula en el equipo de quien abre el archivo (enlaces que sacan datos de la hoja, o comandos si se aceptan los
avisos del programa).

**Antes** (`ServicioAuditoria.java`):

```java
/** Celda CSV entre comillas; una fórmula (=, +, -, @) se antepone con ' para que Excel no la ejecute. */
static String celda(String valor) {
    String v = valor == null ? "" : valor;
    if (!v.isEmpty() && "=+-@".indexOf(v.charAt(0)) >= 0) {
        v = "'" + v;
    }
    return "\"" + v.replace("\"", "\"\"") + "\"";
}
```

**Después:**

```java
/**
 * Inicios que una hoja de cálculo puede tratar como fórmula, según la guía «CSV Injection» de OWASP: = + - @,
 * tabulador, retorno de carro y los signos de ancho completo (U+FF1D, U+FF0B, U+FF0D y U+FF20).
 */
private static final String INICIOS_DE_FORMULA = "=+-@\t\r＝＋－＠";

/** Celda CSV entre comillas; si podría ser una fórmula se antepone ' para que no se ejecute (CWE-1236). */
static String celda(String valor) {
    String v = valor == null ? "" : valor;
    if (!v.isEmpty() && INICIOS_DE_FORMULA.indexOf(v.charAt(0)) >= 0) {
        v = "'" + v;
    }
    return "\"" + v.replace("\"", "\"\"") + "\"";
}
```

**Prueba** (`CeldaCsvTest`), escrita antes del arreglo:

| Momento | Resultado de `mvnw test -Dtest=CeldaCsvTest` |
|---|---|
| Antes | `Tests run: 13, Failures: 6` (tabulador, retorno de carro y los cuatro signos de ancho completo) |
| Después | `Tests run: 13, Failures: 0` |

El formato del CSV (BOM, comas, `\r\n`) no cambió.

#### Hallazgo 2 · Contraseña de la base escrita en el repositorio

**Riesgo.** Quien lee el repositorio conoce la contraseña, y es fácil que se reutilice en otro entorno.

**Antes:**

```yaml
# docker-compose.yml
      POSTGRES_PASSWORD: coretech_dev
# application.yml (perfil dev)
    password: coretech_dev
```

**Después:** la contraseña sale de `.env` (ignorado por git; plantilla `.env.example` sin valor).

```yaml
# docker-compose.yml
      POSTGRES_PASSWORD: ${CORETECH_DB_CLAVE:?Falta CORETECH_DB_CLAVE en .env (ver .env.example)}
# application.yml (perfil dev)
    password: ${CORETECH_DB_CLAVE}
```

El valor antiguo sigue en el historial de git. Solo protegía la base local de desarrollo (producción usa otra clave,
que nunca estuvo en el repositorio), así que no se reescribió el historial.

### Hallazgo 3 · Claves de desarrollo escritas en `application.yml`

**Riesgo.** El perfil `dev` traía valores por defecto para la clave que firma las sesiones y la que cifra el permiso de
correo, y los perfiles de pruebas traían los suyos. Eran públicos: un entorno con el perfil `dev` expuesto a la red
permitiría falsificar sesiones. Producción (perfil `prod`) no los usaba.

**Antes:**

```yaml
    secreto: ${CORETECH_SESION_SECRETO:clave-solo-para-desarrollo-local-no-usar-en-produccion}
    clave: ${CORETECH_CIFRADO_CLAVE:clave-de-cifrado-solo-para-desarrollo-local}
```

**Después:** sin la variable de entorno, cada arranque genera una clave al azar.

```yaml
    secreto: ${CORETECH_SESION_SECRETO:${random.uuid}}
    clave: ${CORETECH_CIFRADO_CLAVE:${random.uuid}}
```

**Prueba** (`ClavesFueraDelRepositorioTest`), escrita antes del arreglo: fallaba señalando las claves escritas y ahora
pasa. Revisa todos los perfiles de `application.yml`.

**Consecuencia.** En desarrollo, sin esas variables, las sesiones se cierran al reiniciar la API y hay que definir
`CORETECH_CIFRADO_CLAVE` en `.env` para conservar la conexión con Gmail. Los valores antiguos siguen en el historial de
git; solo sirvieron en equipos de desarrollo. Las cuentas de demostración (perfil `dev`, nunca en producción) siguen
documentadas a propósito.

### Refuerzo · `@Valid` al agendar y cancelar una cita

El servicio ya validaba cada campo, pero el controlador aceptaba textos de cualquier tamaño hasta llegar a él.

**Antes:** `CitaCreada agendar(@RequestBody SolicitudCita s)`

**Después:** `CitaCreada agendar(@Valid @RequestBody SolicitudCita s)`, con topes en el DTO, por ejemplo
`@Size(max = 1000, message = "Usa máximo 500 caracteres") String descripcionNecesidad`.

Los topes son holgados: los campos obligatorios, los límites exactos y las reglas siguen en el servicio, que junta los
errores de todos los campos. El formato de error y el código 422 no cambian.

---

## 4. Argumentación arquitectónica

### 4.1 ¿Cómo guiaron los artefactos de los Hitos 1 y 2 a la IA?

Le dieron límites verificables, no solo texto:

- **`CLAUDE.md`** es la memoria del proyecto (vocabulario, módulos, convenciones y decisiones): cada sesión parte de las
  mismas reglas.
- **Las historias de usuario** traen camino feliz, excepciones, código HTTP y mensaje exacto. De ahí salen las pruebas:
  por ejemplo, agendar una franja ocupada responde 409 con su mensaje y no un error genérico.
- **`ModularidadTest` y `CapasDelModuloTest`** hacen fallar el build si el código generado salta una capa o entra al
  repositorio de otro módulo.
- **`InventarioEndpointsTest`** recorre todos los endpoints y falla si uno nuevo no declara su permiso.
- **Los ADR** fijan lo que no se vuelve a discutir (monolito modular, control de concurrencia en la base, sesión en
  cookie, JPA para escribir y JDBC para leer).

### 4.2 ¿Qué diferencia hay entre las pruebas con Mockito y con MockMvc?

- **Mockito** aísla el servicio: repositorios, auditoría y eventos son simulados y el reloj es fijo. Prueba reglas sin
  Spring ni base. `ServicioCitasUnitarioTest` comprueba los límites de RN-01 (24 horas y 30 días) y que al agendar se
  guarde una sola vez y salga un solo aviso.
- **`@WebMvcTest` con MockMvc** levanta solo la capa web, con el servicio simulado: rutas, JSON, códigos 201, 409 y 422
  y el formato `{ "errores": [{ "campo", "mensaje" }] }` del manejador global real. Ejemplo:
  `ControladorCitasWebMvcTest`.
- Ninguna de las dos ve los disparadores ni las restricciones de la base; para eso están las pruebas con
  **Testcontainers** contra un PostgreSQL 15 real.

### 4.3 ¿Qué resuelven el Dockerfile multietapa, el healthcheck y la integración continua?

- **Multietapa:** la imagen final solo lleva el JRE y el `.jar` (o Nginx y los archivos estáticos), sin Maven, JDK ni
  Node. Pesa menos, expone menos y la API corre con un usuario sin privilegios.
- **Healthcheck y `depends_on: service_healthy`:** la API no arranca antes de que la base acepte conexiones, y Nginx
  espera a que la API responda. El chequeo de la API usa GET porque un HEAD a un endpoint público responde 401.
- **CI:** repite la compilación y las pruebas en un equipo limpio en cada push y Pull Request, para no depender de «en
  mi computador funciona».

---

## 5. Decisión de versiones: Java 17 y PostgreSQL 15

El enunciado pide JDK 21 y PostgreSQL 16. En este proyecto se mantienen Java 17 y PostgreSQL 15 por estas razones:

1. **Es un requisito del propio proyecto:** RNF-11 (`docs/hito-1/01-requerimientos.md`) fija Java 17 y PostgreSQL 15.
   El cambio de versión de Java ya se había evaluado y descartado (decisión D-28).
2. **El portal ya está en producción** en Azure con PostgreSQL 15. Subir de versión mayor no es solo cambiar la imagen:
   exige respaldar y restaurar los datos (`pg_dump`/`pg_restore`) o usar `pg_upgrade`.
3. **Paridad:** Testcontainers prueba contra la misma versión mayor que corre en producción.
4. **El cambio queda abierto:** Spring Boot 3.5 admite Java 17 y 21.

Para migrar harían falta tres pasos: (1) subir `java.version` y las imágenes base de Java y correr todas las pruebas;
(2) probar las migraciones y las pruebas con PostgreSQL 16 en `docker-compose` y Testcontainers; (3) respaldar la base
de producción, restaurarla en PostgreSQL 16 y verificarla antes de cambiar el tráfico.
