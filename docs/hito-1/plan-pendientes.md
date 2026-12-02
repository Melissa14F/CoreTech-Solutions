# Plan para cerrar los desajustes y los pendientes

Revisión del 2026-12-01. Antes de armar el plan se comprobó cada pendiente de `PROGRESO.md` contra el código, el
repositorio y el portal en línea (`https://coretech-melissa.northcentralus.cloudapp.azure.com`). Algunos ya estaban
resueltos y solo la documentación seguía diciendo que faltaban.

## 1. Resultado de la comprobación

### Ya estaban hechos: solo la documentación está desactualizada

| Lo que dice `PROGRESO.md` | Lo que se encontró |
|---|---|
| RNF-09: «El HTTPS real se prueba al desplegar (P25)» | El portal en Azure responde con un certificado de **Let's Encrypt** válido (vence el 2027-02-27), HSTS y CSP. |
| RNF-11: «Parcial; la API y Nginx en Docker: P25» | Se despliega con `docker-compose.prod.yml` (nginx, api y db) en la VM de Azure. |
| RNF-05: «Reinicio automático: P25» | Los tres servicios tienen `restart: unless-stopped` y healthchecks. Sigue sin medirse la disponibilidad ≥ 99 %. |
| Despliegue | `PROGRESO.md` no menciona Azure, el host, Let's Encrypt ni Portainer. |
| Portainer (9443) y la base (5433) expuestos | Hoy están **cerrados** desde internet. El 22 (SSH) sigue abierto. |

### Desajustes de la documentación (confirmados)

| Desajuste | Dónde |
|---|---|
| Dice «106 endpoints»; hoy hay 113 métodos mapeados | RNF-01 en `PROGRESO.md` |
| La cobertura dice «442 pruebas» y «capa `aplicacion`» (nombre viejo del paquete) | RNF-06 en `PROGRESO.md` |
| Dice «2 avisos moderados» de `react-router`; hoy `npm audit` da **1 alto y 1 moderado** (4 avisos, entre ellos un ReDoS en `matchPath` y otra redirección abierta) | P26 en `PROGRESO.md` |
| Línea «Paso actual» y lista de pendientes de P26 sin actualizar | `PROGRESO.md` |
| Quedan nombres de paquete viejos (`aplicacion`, `datos`, `web`, `dominio`) | `PROGRESO.md` (el cambio ya empezó y está sin confirmar) |
| 24 comentarios del código citan `docs/04-api.md` en lugar de `prototipo/docs/hito-1/04-api.md` | backend y frontend |
| Los endpoints del 2026-12-01 (horario, días sin atención, verificar correo) no aparecen | `hito-2/trazabilidad-api.md` |
| `CNAME` apunta a `coretechmb14.com`, que **ya no existe** (no resuelve) | `prototipo/CNAME` |

### Siguen pendientes de verdad

| Pendiente | Prueba de que falta |
|---|---|
| ~~React Router 7~~ (hecho en la fase 2) | Era `package-lock.json`: 6.30.6, la última 6.x. |
| Análisis estático (RNF-06) | No hay SpotBugs, PMD, Checkstyle ni Sonar en el `pom.xml`, ni ESLint en el frontend. JaCoCo tampoco está en el `pom.xml`. |
| Análisis de dependencias del backend | No hay `dependency-check` en el `pom.xml`. |
| Firefox, Edge, Safari y Android (RNF-08) | `playwright.config.ts` solo tiene el proyecto `chromium`. |
| 320 y 2560 px (RNF-03) | `07-accesibilidad-y-adaptable.e2e.ts` prueba de 375 a 1440 px. |
| Lighthouse ≥ 90 y LCP < 2,5 s (RNF-04 y RNF-07) | No hay ningún informe ni configuración de Lighthouse. |
| Renovar el certificado | Let's Encrypt vence cada 90 días (el actual, el 2027-02-27) y el repositorio no tiene nada que lo renueve. No se sabe si la VM lo hace. |
| Dos servicios largos | `ServicioCambiosPlan` (661 líneas) y `ServicioProyectos` (588), aunque ya tienen su clase `Reglas`. |

### No se pueden comprobar desde aquí (los confirma la usuaria)

- Gmail conectado en producción y correos llegando al buzón (no a spam).
- Respaldo diario programado en la VM (`scripts/respaldo.sh` con cron).
- Renovación automática del certificado en la VM (certbot u otro).
- Prueba de agendar con 5 personas (RNF-03) y pruebas en un iPhone y un Android reales.

## 2. Plan

### Fase 1 · Poner la documentación al día (sin tocar la lógica) — hecha el 2026-12-01, salvo el punto 5

Hecho: nombres de paquete y rutas `docs/…` corregidos (menos `V3__…sql`: una migración aplicada no se toca, porque
cambiaría su checksum); `PROGRESO.md` con RNF-01 (113 endpoints, contados con `InventarioEndpointsTest`), RNF-05,
RNF-06, RNF-09, RNF-11, RNF-13, `npm audit` y la sección «Despliegue en Azure»; `trazabilidad-api.md` con los
endpoints nuevos. Queda el `CNAME` (decisión de la usuaria).

1. Terminar el cambio sin confirmar de `PROGRESO.md` y `ExcepcionNegocio.java`: quitar los nombres de paquete viejos que quedan.
2. Cambiar `docs/04-api.md` (y similares) por `prototipo/docs/hito-1/…` en los 24 comentarios.
3. `PROGRESO.md`:
   - RNF-09 y RNF-11 → **Cumple**, citando el despliegue en Azure.
   - RNF-05: el reinicio automático ya está; quedan la disponibilidad medida y el respaldo programado.
   - RNF-01: conteo real de endpoints, sacado de `InventarioEndpointsTest`.
   - P26: el resultado actual de `npm audit`.
   - Sección nueva «Despliegue en Azure»: host, Let's Encrypt y su vencimiento, puertos expuestos y cómo se vuelve a desplegar.
4. `hito-2/trazabilidad-api.md`: agregar horario y cierres y la verificación del correo.
5. `CNAME`: quitarlo o apuntarlo a un dominio que exista (lo decide la usuaria; ver la pregunta 4).

### Fase 2 · Dependencias y seguridad del frontend — hecha el 2026-12-01 (ver «React Router 7» en PROGRESO)

6. Subir a **React Router 7** en modo librería (la API de `createBrowserRouter` casi no cambia). Revisar `matchPath` en
   `LayoutPanel.tsx` y los imports de `react-router-dom` (en la v7 se importa de `react-router`).
7. Endurecer `destinoSeguro` (`src/sesion/rutas.ts`) para que rechace tabuladores y caracteres de control. Hoy no se
   puede explotar, porque `destinoAlIngresar` exige el prefijo del panel, pero cierra la puerta del aviso nuevo.
8. Correr `npm test`, `npm run build` y los E2E; `npm audit` debe quedar sin avisos altos.

### Fase 3 · Calidad medible (RNF-06) — hecha el 2026-12-01 (ver «Calidad medible» en PROGRESO)

9. Dejar JaCoCo en el `pom.xml`, para que `./mvnw verify` genere la cobertura sin el comando largo.
10. Agregar **SpotBugs** (o PMD) al `pom.xml` y corregir lo crítico; agregar **ESLint** con TypeScript y las reglas
    de React al frontend.
11. Análisis de dependencias del backend: OWASP `dependency-check` (necesita una clave gratuita de la NVD, que pide la
    usuaria) o activar Dependabot en GitHub.
12. Opcional: sacar más validaciones de `ServicioCambiosPlan` y `ServicioProyectos` a sus clases `Reglas`.

### Fase 4 · Navegadores, tamaños y Lighthouse (RNF-03, RNF-04, RNF-07, RNF-08) — PARCIAL (2026-12-01)

Hecho: proyectos de Playwright (`firefox`, `webkit`, `edge`, `movil`), anchos de 320 y 2560 px (Chromium 79/79, móvil y Edge 13/13), y Lighthouse con sus causas en `docs/hito-1/lighthouse/LEEME.md`.
Falta: repetir **WebKit** completa y limpia (se interrumpió en la prueba 43 de 79 con 4 fallos sin analizar), decidir los cambios de rendimiento y probar dispositivos reales. Firefox: 78 de 79 y el fallo era la espera de una prueba, ya corregida (24 de 24). Detalle en PROGRESO.

13. Agregar a Playwright los proyectos `firefox`, `webkit` (motor de Safari) y `Pixel 7` (Chrome en Android emulado);
    Edge es Chromium.
14. Agregar 320 y 2560 px a la prueba de desborde.
15. Correr Lighthouse (móvil, con 4G simulado) sobre el portal en Azure en las pantallas principales y guardar los
    informes en `docs/hito-1/imagenes-pruebas/`.

### Fase 5 · Operación en la VM (la hace la usuaria; yo preparo las instrucciones) — PREPARADA (2026-12-01)

Hecho: `docs/operacion-servidor.md`, `scripts/renovar-certificado.sh`, ruta del desafío en Nginx y `nginx/acme/` en el compose (probado en local).
Falta: que la usuaria la ejecute en la VM y cuente los resultados (lista de la sección 7 de la guía).

16. Comprobar o programar la renovación de Let's Encrypt (certbot con cron o timer, y recargar Nginx).
17. Programar el respaldo diario (`scripts/respaldo.sh`, instrucciones en su cabecera) y copiar los respaldos fuera de la VM.
18. Limitar el puerto 22 a la IP de la usuaria en el grupo de seguridad de red de Azure.
19. Conectar Gmail en producción y comprobar que el correo de restablecer y el de una cita llegan al buzón.
20. Volver a medir en el servidor: carga (RNF-04) y correos (RNF-13).
21. Hacer la prueba con 5 personas (RNF-03) y abrir el portal en un iPhone y un Android reales.
22. Volver a desplegar después de las fases 2 y 3.

### Fase 6 · Cierre — hecha el 2026-12-01 (ver «Cierre» en PROGRESO)

Hecho: backend `verify` (1162 pruebas, servicios 96,2 %, SpotBugs 0), frontend (408 pruebas, lint, build, `npm audit` 0), cifras y estado final de los RNF (10 en **Cumple** y 4 en **Parcial**: 03, 04, 05 y 08) y la lista de lo que hay que desplegar.

**Qué queda abierto en todo el plan (cada cosa con su dueña):**

| Pendiente | Quién | Dónde |
|---|---|---|
| ~~Desplegar en Azure los cambios de las fases 2 a 5~~ | **hecho el 2026-12-01** (commit `fb3e90f`) | PROGRESO, «Despliegue en Azure» |
| Respaldo diario programado y su copia fuera de la VM, SSH (endurecer o cerrar) y Gmail en producción. **La renovación del certificado ya quedó programada (2026-12-02).** | la usuaria | `docs/operacion-servidor.md`, secciones 2 a 4 |
| Prueba de agendar con 5 personas (RNF-03) y dispositivos reales (RNF-08) | la usuaria | PROGRESO, «Cierre» |
| Repetir WebKit completa y limpia | Claude, cuando la usuaria lo pida | PROGRESO, fase 4 |
| Cambios de rendimiento para el LCP: **gzip ya está desplegado** (LCP 1,9 s en `/` y `/legal`; 3,4 s en `/ingresar` y `/registro`); faltan fuentes propias, dividir JS y CSS por panel y pintar `/ingresar` sin esperar la sesión | la usuaria decide; Claude aplica | `lighthouse/LEEME.md` |
| OWASP `dependency-check` (necesita la clave de la NVD) | la usuaria | README, «Pruebas y revisiones» |
| Cerrar en GitHub los PR de Dependabot que no sirven (ESLint 10, TypeScript 7, springdoc 3, Spring 7) y revisar los menores | la usuaria | GitHub → Pull requests |
| `prototipo/CNAME` (dominio que ya no existe) | la usuaria | PROGRESO, «Despliegue en Azure» |

## 3. Preguntas para la usuaria

1. ¿Ya está conectado Gmail en producción y llegan los correos?
2. ¿La VM ya renueva el certificado y hace el respaldo diario?
3. ¿Subimos a React Router 7? Es un cambio mayor, pero hoy hay un aviso alto.
4. ¿Se borra `CNAME` o se sigue usando GitHub Pages con otro dominio?
