# Bitácora de auditoría OWASP asistida por IA (Hito 3)

Fecha: 2026-12-02. Herramienta: Claude (Claude Code), con revisión de la autora. Las líneas citadas son las de esa fecha.

## 1. Prompt estructurado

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

## 2. Resultado por categoría

Rutas relativas a `backend/src/`; `…` = `java/co/coretech/portal`.

| Categoría | Resultado | Evidencia en el código | Prueba que lo cubre |
|---|---|---|---|
| BOLA / IDOR (A01) | Sin hallazgo | La cita se busca por id **y** dueño: `main/…/agenda/service/ServicioCitas.java:178` (`findByIdAndClienteId`); la ajena responde 404. La auditoría exige `seguridad.auditoria`: `main/…/acceso/controller/ControladorAuditoria.java:29` | `ServicioCitasUnitarioTest.cancelarUnaCitaAjenaEs404`, `AdministracionTest.Auditoria.sinElPermisoSeguridadAuditoriaDa403`, `InventarioEndpointsTest` (todo endpoint declara su permiso) |
| Exposición de secretos (A05/A07) | **Hallazgo 2** (media) | `docker-compose.yml` y el perfil `dev` traían la contraseña de la base escrita. Quedan claves de desarrollo (ver «Riesgo conocido») | `docker compose config` sin la variable falla con un mensaje claro |
| Inyección SQL/JPQL (A03) | Sin hallazgo | Todo valor va con `?`; el `LIKE` escapa `\`, `%` y `_`: `main/…/acceso/repository/ConsultaAuditoriaJdbc.java:114-136` | Pruebas de HU-22 en `AdministracionTest.Auditoria` |
| Inyección de fórmulas en CSV (A03, CWE-1236) | **Hallazgo 1** (media) | `main/…/acceso/service/ServicioAuditoria.java`, método `celda()` | `CeldaCsvTest` |
| Validación de entradas | Sin hallazgo | Texto de máximo 80 caracteres (`ServicioAuditoria.java:192`), rango de máximo un año, exportación de máximo 10 000 filas (`:41`); filtros con valores fuera de lista → 422 | `AdministracionTest.Auditoria` |
| Fuga de stack traces (A05) | Sin hallazgo | El error inesperado responde un mensaje fijo y la traza solo va al registro: `main/…/compartido/controller/ManejadorGlobalErrores.java:186-198`; en producción `include-stacktrace: never` (`main/resources/application.yml`, perfil `prod`) | `ManejadorGlobalErroresTest.unErrorInesperadoDevuelve500SinElDetalleInterno` |

## 3. Hallazgos corregidos

### Hallazgo 1 · Inyección de fórmulas en el CSV de la auditoría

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

### Hallazgo 2 · Contraseña de la base escrita en el repositorio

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

### Riesgo conocido que se mantiene: claves de desarrollo en `application.yml`

**Qué es.** En `backend/src/main/resources/application.yml` siguen escritos valores por defecto para la clave que firma
las sesiones (`CORETECH_SESION_SECRETO`) y la que cifra el permiso de correo (`CORETECH_CIFRADO_CLAVE`) en el perfil
`dev`, y valores de prueba en los perfiles de pruebas. La pila local de `docker-compose.yml` los usa si `.env` no define
esas variables.

**Riesgo.** Son públicos: no sirven para proteger nada. Un entorno con el perfil `dev` expuesto a la red permitiría
falsificar sesiones.

**Por qué producción no está afectada.** Corre con el perfil `prod`, que no trae esos valores, y
`docker-compose.prod.yml` no arranca si faltan las dos variables en `.env`.

**Corrección propuesta (pendiente).** Quitar los valores por defecto del perfil `dev`, pedirlos en `.env` y generarlos
al vuelo en las pruebas.

## 4. Hallazgos que ya se habían corregido durante el desarrollo

Quedaron anotados en `docs/hito-1/PROGRESO.md` (P24 y la revisión del 2026-12-01); cada uno tiene prueba:

| Hallazgo | Corrección | Prueba |
|---|---|---|
| Con el registro en DEBUG, el `toString()` de los `record` mostraba contraseñas | Los `record` con secretos sobrescriben `toString()` | `SeguridadTransversalTest.nadaSensibleLlegaAlLog` |
| Los 403 por permiso no quedaban en la auditoría | `AuditoriaAccesoDenegado` | `AccesoTest.unClienteEnUnEndpointDelAdministradorRecibe403` |
| Se podía falsear la IP con `X-Forwarded-For` | Nginx sobrescribe el encabezado con `$remote_addr` | Configuración `nginx/coretech.conf` (sin prueba automática) |
| La ruta de retorno del inicio de sesión aceptaba caracteres de control | `destinoSeguro` los rechaza | `rutas.test.ts` |

## 5. Lo que esta auditoría no cubre

- No se revisaron todos los controladores: el alcance es el de la sección 1.
- No se corrió OWASP `dependency-check` (necesita una clave de la NVD). Dependabot está activo y `npm audit` daba 0
  avisos el 2026-12-01.
- No se hizo una prueba de intrusión contra el portal desplegado.
