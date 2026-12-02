# Guía de desarrollo paso a paso con Claude Code (VS Code)

> **Nota del 2026-12-01:** este documento es el guion **original** (P01 a P26) y se conserva tal cual. Sus rutas `docs/…` son las de antes de mover la documentación: hoy son `prototipo/docs/hito-1/…` (y `prototipo/docs/hito-2/`). Donde dice `backend/` o `frontend/` se entiende `prototipo/backend` y `prototipo/frontend`, y donde dice «React Router 6», hoy es la 7 (ver `PROGRESO.md`). Lo que falta por hacer está en `plan-pendientes.md`.

Esta guía lleva a CoreTech Solutions de cero a desplegado en **26 prompts**. Cada prompt es una sesión de trabajo: lo copias completo, lo pegas en Claude Code y no pasas al siguiente hasta que la verificación del final esté en verde.

## Antes de empezar (lo haces tú, una sola vez)

1. Instala: **JDK 17** (Temurin), **Node.js 24 LTS**, **Docker Desktop**, **Git** y la extensión **Claude Code** de VS Code.
2. Crea una carpeta `coretech-portal`, descomprime ahí el contenido del kit (debe quedar `CLAUDE.md` en la raíz) y ejecuta `git init`.
3. Abre la carpeta en VS Code y abre Claude Code. Al iniciar, lee `CLAUDE.md` solo.

## Reglas para usar los prompts

- **Un prompt por sesión.** Al terminar cada uno, escribe `/clear` antes de pegar el siguiente. La continuidad la da `docs/PROGRESO.md`, que Claude actualiza en cada paso.
- **Modo plan en los pasos grandes.** Activa el modo plan (Shift + Tab hasta ver "plan mode"), pega el prompt, revisa el plan que propone y solo entonces apruébalo.
- **No avances con algo en rojo.** Si la verificación falla, usa el prompt de corrección (al final de esta guía).
- **Tú también pruebas.** Cada paso termina con una lista "Verifica tú" de cosas que debes ver con tus propios ojos en el navegador. 
- **Dónde va el código.** Todo el código vive dentro de `prototipo/`: el backend en `prototipo/backend/` y el frontend en `prototipo/frontend/`. Los comandos `./mvnw` se ejecutan en `prototipo/backend` y los `npm` en `prototipo/frontend`.
- **Commits.** Cada prompt termina en un commit. Si algo sale mal, puedes volver al commit anterior.

## Mapa de pasos

| Fase | Prompts | Resultado |
|---|---|---|
| Sprint 0 · Base | P01–P05 | Proyecto que arranca, base de datos migrada, layout de los tres paneles |
| Sprint 1 · Acceso y catálogo | P06–P09 | Registro, sesión, roles, servicios, contenido, usuarios, auditoría |
| Sprint 2 · Agenda | P10–P13, P13b | Notificaciones, agendar, cancelar, asignar, confirmar y cuestionario; ingreso con Google y Microsoft (P13b, ya hecho) |
| Sprint 3 · Proyectos y plan | P14–P17 | Especialidad, plantillas, crear proyecto, plan y cotización |
| Sprint 4 · Seguimiento | P18–P19 | Pasos, fases, aprobaciones, correcciones y garantía |
| Sprint 5 · Comunicación y cambios | P20–P22 | Mensajes, reuniones, cambios de plan, dashboard |
| Sprint 6 · Cierre | P23–P26 | Pruebas de punta a punta, RNF, despliegue y revisión final |

---

## Sprint 0 · Base del proyecto

### P01 · Lectura completa y archivo de progreso

```text
Vamos a empezar el desarrollo de CoreTech Solutions. En este paso NO escribas código.

1. Lee completos: CLAUDE.md y todos los archivos de docs/ (01 a 08), db/coretech_solutions.dbml y db/restricciones.sql. Recorre prototipo/mapa.html para ubicar las pantallas.
2. Crea docs/PROGRESO.md con:
   - Una lista de verificación con los pasos P01 a P26 de docs/09-prompts-desarrollo.md (marca P01 como hecho al final).
   - Una tabla de trazabilidad con las 30 HU (HU, módulo, estado: pendiente / en curso / hecha, prueba que la cubre).
   - Una sección "Notas para la próxima sesión".
   - Una sección "Dudas abiertas".
3. Anota en "Dudas abiertas" cualquier contradicción que encuentres entre documentos (por ejemplo, una HU que pide algo que la base de datos no soporta). No la resuelvas: solo descríbela con el archivo y la línea.
4. Resúmeme en 10 líneas cómo entendiste el sistema y lista las dudas.
5. Haz commit: "Agrega archivo de progreso del desarrollo".
```

**Verifica tú:** que `docs/PROGRESO.md` exista con las 30 HU y que el resumen describa bien el flujo cita → proyecto → plan → seguimiento. Resuelve las dudas que haya listado antes de seguir.

### P02 · Esqueleto del backend y base de datos

```text
Lee CLAUDE.md, docs/06-arquitectura.md, docs/05-base-datos.md y docs/PROGRESO.md. Usa el modo plan: muéstrame el plan antes de crear archivos.

Crea el backend en prototipo/backend/:
1. Proyecto Maven con Maven Wrapper, Java 17, Spring Boot 3.5.x. groupId co.coretech, artifactId portal, paquete raíz co.coretech.portal.
   Dependencias: web, security, data-jpa, validation, mail, flyway-core + flyway-database-postgresql, postgresql, lombok (opcional), springdoc-openapi-starter-webmvc-ui, spring-modulith-starter-core y spring-modulith-starter-test, y para pruebas spring-boot-starter-test, spring-security-test y testcontainers (junit-jupiter, postgresql).
2. Paquetes de los módulos según CLAUDE.md (acceso, agenda, proyectos, seguimiento, comunicacion, catalogo, especialidad, compartido), cada uno con web/, aplicacion/, dominio/ y datos/ y un package-info.java que lo describa.
3. Flyway: copia db/coretech_solutions_completo.sql a src/main/resources/db/migration/V1__esquema_inicial.sql SIN modificarlo. Crea V2__secuencias_codigos.sql con las secuencias seq_codigo_cita y seq_codigo_proyecto (empiezan en 1) y una función o servicio que arme el código visible con 4 dígitos: C-0001, P-0001.
4. application.yml con perfiles dev y test: spring.jpa.hibernate.ddl-auto=validate, spring.jpa.open-in-view=false, hibernate.jdbc.time_zone=UTC, zona de negocio America/Bogota como propiedad propia (coretech.zona-negocio), datasource hacia el PostgreSQL del docker-compose y SMTP hacia Mailpit (localhost:1025).
5. docker-compose.yml: quita el montaje de coretech_solutions_completo.sql en docker-entrypoint-initdb.d, porque ahora el esquema lo crea Flyway. Deja db y correo.
6. Pruebas:
   - PortalApplicationTests que levanta el contexto con Testcontainers (postgres:15) y comprueba que Flyway aplicó V1 y V2 y que existen las 27 tablas.
   - ModularidadTest con Spring Modulith (ApplicationModules.of(...).verify()) para que falle si un módulo usa internos de otro.
7. Actualiza docs/PROGRESO.md (P02 hecho, notas para la próxima sesión) y haz commit.

Verificación obligatoria antes de terminar: `./mvnw verify` en verde. Muéstrame la salida resumida.
```

**Verifica tú:** `cd prototipo && docker compose up -d` y luego `cd backend && ./mvnw spring-boot:run -Dspring-boot.run.profiles=dev`. La API debe arrancar sin errores y http://localhost:8080/swagger-ui.html debe abrir.

### P03 · Infraestructura compartida del backend

```text
Lee CLAUDE.md, docs/04-api.md (convenciones y códigos), docs/05-base-datos.md (sección "Reglas que ya protege la base de datos") y docs/PROGRESO.md.

En el paquete compartido crea:
1. Manejador global de errores (@RestControllerAdvice):
   - Validación (MethodArgumentNotValidException, ConstraintViolationException) → 422 { "errores": [{ "campo", "mensaje" }] }.
   - Excepciones de negocio propias: NoEncontradoException → 404, ConflictoException → 409, ReglaNegocioException → 422 (con campo opcional), ProhibidoException → 403, CuentaBloqueadaException → 423.
   - DataIntegrityViolationException y errores de los disparadores de PostgreSQL: tradúcelos con la tabla "Errores de la base de datos → respuesta HTTP" de docs/04-api.md, que da el código y el mensaje en español de cada restricción y de cada disparador. Identifica la restricción por su nombre (23505 unicidad, 23514 CHECK) y el disparador por la función que hizo el RAISE (P0001: en el PSQLException, ServerErrorMessage.getWhere() trae "PL/pgSQL function fn_…() line N at RAISE") y, si la función tiene varios RAISE, por el texto del mensaje. Lo que no esté en la tabla sigue la regla general: 23505 → 409, 23514 → 422, P0001 → 409. Nunca muestres al usuario el texto técnico del disparador ni devuelvas 500 por una regla de negocio. Prueba con MockMvc al menos un caso de cada fila de la tabla que cambia la regla general.
   - Cualquier otro error → 500 con un mensaje genérico y el detalle solo en el log.
2. Un bean Clock (zona America/Bogota) y úsalo en todo el código en lugar de now(), para poder probar plazos con fechas fijas.
3. CalendarioHabil: esDiaHabil(fecha), sumarDiasHabiles(desde, n) y diasHabilesEntre(a, b), usando lunes a viernes y la tabla dias_no_habiles.
4. Auditoría: un servicio RegistroAuditoria.registrar(categoria, accion, entidad, entidadId, cambios) que guarde en la tabla auditoria con el usuario de la sesión, la IP y el navegador. Los módulos lo llaman desde sus servicios dentro de la misma transacción (RN-20).
5. Mapeo de enums de PostgreSQL: crea un ejemplo y documenta en CLAUDE.md, sección "Cómo trabajar en este repo", la forma correcta con Hibernate 6: @Enumerated(EnumType.STRING) + @JdbcType(PostgreSQLEnumJdbcType.class).
6. Columnas que calcula la base de datos (por ejemplo proyectos.avance_porcentaje, que actualiza un disparador): márcalas insertable=false, updatable=false y documenta en CLAUDE.md que después de cambiar una fase hay que releer el proyecto.
7. Pruebas unitarias de CalendarioHabil (incluye un festivo y un fin de semana) y del manejador de errores con MockMvc.
8. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `./mvnw verify` en verde.
```

**Verifica tú:** que `CLAUDE.md` tenga las dos notas nuevas (enums y columnas calculadas).

### P04 · Esqueleto del frontend con el diseño del prototipo

```text
Lee CLAUDE.md, docs/07-prototipo.md y docs/PROGRESO.md. Abre prototipo/css/global.css, prototipo/css/plantillas/ y prototipo/guia-estilos.html. Usa el modo plan.

Crea el frontend en prototipo/frontend/:
1. Vite + React 18 + TypeScript + React Router 6. Sin Tailwind ni librerías de componentes: usamos el CSS del prototipo.
2. src/styles/: copia los tokens y estilos base de prototipo/css/global.css y las plantillas de prototipo/css/plantillas/ conservando los nombres BEM en español.
3. Componentes base que repliquen la guía de estilos: Boton (variantes del prototipo), Campo (etiqueta, ayuda, mensaje de error con aria-describedby), Insignia de estado, Alerta, Tabla (que pase a tarjetas hasta 1365 px como el prototipo), Dialogo, EstadoVacio y Cargando.
4. Layouts: Publico (cabecera y pie del index), PanelCliente, PanelEquipo y PanelAdmin, con la navegación lateral y la campana de notificaciones igual que en el prototipo (la campana todavía sin datos).
5. Rutas de docs/07-prototipo.md ("Pantallas → rutas de la SPA"), cada una con una página provisional que diga su nombre y su HU.
6. src/api/cliente.ts: fetch con credentials: 'include', prefijo /api/v1, que convierta un 422 en errores por campo, un 401 en redirección a /ingresar y los demás códigos en un mensaje claro.
7. vite.config.ts con proxy /api → http://localhost:8080, para que la cookie de sesión sea del mismo origen en desarrollo.
8. Vitest + Testing Library: una prueba de Campo (muestra el error y lo enlaza con aria-describedby) y una de Tabla.
9. Accesibilidad desde ya: enlace "Saltar al contenido", foco visible, lang="es".
10. Un componente que lleve la página al inicio en cada cambio de ruta (salvo que la URL tenga un ancla #), para que una vista nueva no se abra con el desplazamiento de la anterior.
11. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `npm run build` y `npm test` en verde.
```

**Verifica tú:** `npm run dev`, abre http://localhost:5173 y recorre las rutas. Los colores, tipografías y la navegación deben verse como el prototipo. Prueba en 375 px con las herramientas de desarrollo del navegador.

### P05 · Datos de demostración

```text
Lee CLAUDE.md, docs/07-prototipo.md (cuentas de demostración) y docs/PROGRESO.md.

1. Crea prototipo/backend/src/main/resources/db/demo/R__datos_demo.sql y configura Flyway para incluir esa carpeta SOLO en el perfil dev (nunca en test ni en producción).
2. Datos: las tres cuentas demo (Laura Gómez cliente, Andrés Pérez desarrollador (Product Owner), Patricia León administradora) con la contraseña Demo2026! cifrada con BCrypt costo 10; los desarrolladores y equipos que aparecen en prototipo/admin/desarrolladores.html y prototipo/admin/equipos.html; los festivos de Colombia de 2026 y 2027 en dias_no_habiles; y algunas citas y proyectos de ejemplo coherentes con el prototipo (P-0031 tienda en línea de Laura, con fases y pasos).
3. El script debe poder ejecutarse varias veces sin duplicar datos (ON CONFLICT DO NOTHING o borrado previo solo de datos demo). Al final ajusta las secuencias con setval al número más alto de los códigos C- y P- insertados, para que la primera cita nueva no choque con un código demo.
4. Respeta todas las restricciones: si una inserción falla, corrige los datos, no la restricción.
5. Escribe en prototipo/README.md cómo levantar todo en desarrollo: docker compose, backend con perfil dev, frontend con npm run dev, Mailpit en localhost:8025 y las cuentas demo.
6. Actualiza docs/PROGRESO.md y haz commit.

Verificación: arranca el backend con el perfil dev desde una base vacía (en prototipo/: docker compose down -v && docker compose up -d) y confirma que las migraciones y los datos demo cargan sin errores.
```

**Verifica tú:** que el README te permita levantar todo desde cero siguiendo solo sus pasos.

---

## Sprint 1 · Acceso y catálogo

### P06 · Acceso: registro, sesión y permisos (backend)

```text
Lee CLAUDE.md (decisiones de sesión y contraseñas), las fichas HU-05, HU-06 y HU-21 en docs/03-historias-usuario.md, RN-18, RN-19 y RN-22, RNF-01 y RNF-10, y en docs/04-api.md el "Flujo 2. Acceso". Usa el modo plan.

Implementa en el módulo acceso:
1. POST /api/v1/auth/registro (HU-05): validaciones de la ficha; guarda acepta_datos_at; devuelve 201 con Set-Cookie de sesión; 409 si el correo existe (sin distinguir mayúsculas).
2. POST /api/v1/auth/login (HU-06): BCrypt costo 10; tras 5 intentos fallidos bloquea 15 minutos (423 con el mensaje de la ficha); la sesión dura 8 h, o 30 días con recordarme; actualiza ultimo_acceso_at.
3. POST /api/v1/auth/logout, GET /api/v1/auth/yo, POST /api/v1/usuarios/{id}/recuperacion (por correo, enlace de 30 minutos y un solo uso, tabla tokens_recuperacion) y POST /api/v1/auth/restablecer.
4. Seguridad: JWT firmado (HS256, secreto desde una variable de entorno) en la cookie "sesion" HttpOnly, SameSite=Strict, Secure en producción y no en dev. Un filtro valida la cookie y carga el usuario con su rol y permisos. Sin sesiones de servidor (STATELESS). Protección CSRF: SameSite=Strict + rechazo de peticiones POST/PUT/PATCH/DELETE cuyo encabezado Origin no sea el del portal.
5. Matriz de permisos: los endpoints se autorizan por permiso (tabla permisos / rol_permisos), no por nombre de rol escrito en el código. Usa @PreAuthorize con una expresión propia, por ejemplo @permisos.tiene('proyectos.registrar_paso').
6. Auditoría de inicio de sesión fallido, bloqueo y cambio de contraseña.
7. Pruebas de integración (Testcontainers + MockMvc) de cada fila de "Excepciones" de HU-05 y HU-06, más: un endpoint de administrador llamado por un cliente → 403, y sin cookie → 401.
8. Actualiza la trazabilidad de docs/PROGRESO.md (HU-05 y HU-06 hechas en backend) y haz commit.

Verificación: `./mvnw verify` en verde.
```

**Verifica tú:** en Swagger o con `curl`, inicia sesión con laura.gomez@correo.com y comprueba que la respuesta trae `Set-Cookie` con `HttpOnly`. Equivócate 5 veces con la contraseña y confirma el 423.

### P07 · Acceso: pantallas

```text
Lee las fichas HU-05 y HU-06, y abre prototipo/registro.html, prototipo/login.html y prototipo/css/plantillas/acceso.css.

1. Páginas /registro, /ingresar (con "¿Olvidaste tu contraseña?" desplegable para pedir el enlace, como en prototipo/login.html), /restablecer?token=… (vista nueva sin prototipo, D-37: nueva contraseña y su confirmación, con el mismo diseño de cambiar-contrasena.html; backend POST /api/v1/auth/restablecer; enlace vencido o usado → mensaje y botón para pedir otro) y /cambiar-contrasena (prototipo/cambiar-contrasena.html: contraseña actual, nueva y confirmación, para el primer ingreso con la contraseña temporal; backend POST /api/v1/auth/cambiar-password), iguales al prototipo: textos, mensajes de error bajo cada campo, mostrar u ocultar la contraseña, indicador de requisitos de la contraseña, casilla de la política de datos con enlace a /legal.
2. Contexto de sesión (useSesion) que consulta /auth/yo al cargar; guardas de ruta por rol: /cliente/* solo CLIENTE, /equipo/* solo PRODUCT_OWNER, /admin/* solo ADMINISTRADOR; si no hay sesión → /ingresar y, al entrar, vuelve a la página que pedía. Si /auth/yo dice debeCambiarPassword, toda ruta lleva a /cambiar-contrasena hasta que la cambie.
3. Después del login, redirige al panel de su rol (mismas rutas que el prototipo).
4. Cerrar sesión desde los tres paneles.
5. Pruebas con Vitest de los formularios (validaciones y mensajes del servidor).
6. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `npm test` y `npm run build` en verde.
```

**Verifica tú:** entra con las tres cuentas demo y confirma que cada una cae en su panel y no puede abrir los paneles de los otros escribiendo la URL.

### P08 · Catálogo y contenido del sitio

```text
Lee las fichas HU-07, HU-18 y HU-19, RN-21 y RNF-06. Abre prototipo/index.html, prototipo/admin/servicios.html y prototipo/admin/contenido.html.

Backend (módulo catalogo): GET /api/v1/servicios?visible=true (público), GET /api/v1/contenido (público), y para el administrador: crear, editar, ocultar o mostrar y reordenar servicios (un servicio con citas o proyectos no se borra, se oculta: RN-21) y editar los textos de contenido_sitio respetando min_longitud y max_longitud. Con auditoría.

Frontend: la página de inicio igual al prototipo con los servicios y los textos que vienen de la API; /admin/servicios y /admin/contenido igual al prototipo, con la vista previa del contenido fija en su sección (no se desplaza al hacer scroll).

Pruebas de integración de las excepciones de las tres HU y pruebas de componentes. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `./mvnw verify`, `npm test` y `npm run build` en verde.
```

**Verifica tú:** cambia un texto en `/admin/contenido`, recarga la página de inicio y comprueba que aparece. Oculta un servicio y confirma que desaparece del catálogo público.

### P09 · Usuarios, roles y auditoría (administración)

```text
Lee las fichas HU-20, HU-21 y HU-22, RN-18, RN-19 y RN-20. Abre prototipo/admin/usuarios.html, prototipo/admin/roles-permisos.html y prototipo/admin/auditoria.html.

Backend: listar, crear y editar usuarios administradores (contraseña temporal por correo y debe_cambiar_password = true, RF-05), activar y desactivar cuentas, desbloquear; anonimizar los datos de un cliente que lo solicite (POST /api/v1/usuarios/{id}/anonimizar: nombre, correo, celular y empresa anónimos, cuenta inactiva, anonimizado_at; el historial se conserva; ver docs/05-base-datos.md "Conservación de datos"); ver y cambiar la matriz de permisos por rol respetando los permisos fijos (RN-19); consultar la auditoría con filtros (categoría, usuario, fechas) y paginación. La auditoría es de solo lectura.

Frontend: las tres pantallas iguales al prototipo, con filtros, paginación y tabla que pasa a tarjetas en pantallas medianas.

Pruebas de las excepciones de las tres HU (por ejemplo: quitar un permiso bloqueado → 422; un administrador no puede desactivarse a sí mismo). Actualiza docs/PROGRESO.md y haz commit.

Verificación: `./mvnw verify`, `npm test` y `npm run build` en verde.
```

**Verifica tú:** haz cualquier cambio en otra pantalla y búscalo en `/admin/auditoria` con su valor anterior y su valor nuevo.

---

## Sprint 2 · Agenda

### P10 · Notificaciones y correos

```text
Lee la ficha HU-24, RF-39, RNF-13 y en docs/06-arquitectura.md los componentes ServicioNotificaciones y TareaEnvioCorreos.

1. Módulo comunicacion: un evento de dominio genérico (por ejemplo, AvisoSolicitado con destinatarios, tipo, título, texto y enlace) que cualquier módulo publica con ApplicationEventPublisher.
2. ServicioNotificaciones escucha el evento DESPUÉS de que la transacción confirma (@TransactionalEventListener(phase = AFTER_COMMIT)) y guarda una fila en notificaciones por destinatario, con enviada_email = false.
3. TareaEnvioCorreos (@Scheduled cada 15 s) envía las pendientes por SMTP con plantillas HTML sencillas en español (Thymeleaf), con hasta 3 intentos con espera creciente (HU-24): suma intentos_envio, guarda el error en ultimo_error y marca enviada_email al lograrlo. Nunca envía dentro de la petición del usuario.
3b. Conservación de datos (RNF-09): tareas diarias que borran los tokens de recuperación vencidos o usados y las notificaciones leídas con más de 6 meses.
4. Endpoints: GET /api/v1/notificaciones (las mías, no leídas primero), PATCH /api/v1/notificaciones/{id}/leida y marcar todas como leídas.
5. Frontend: la campana de los tres paneles con el contador y la lista, igual al prototipo; se refresca cada 60 s.
6. Prueba de integración: publicar el evento → se guarda la notificación → el job la envía (usa GreenMail o un JavaMailSender simulado en las pruebas).
7. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `./mvnw verify` y `npm test` en verde.
```

**Verifica tú:** que en la bandeja de Mailpit (http://localhost:8025) aparezca el correo de una notificación de prueba.

### P11 · Agenda: disponibilidad y crear cita (backend)

```text
Lee las fichas HU-01 y HU-08, RN-01, RN-02, RN-03, RN-11 y RN-23, y en docs/04-api.md el "Flujo 1. Agendar cita". Usa el modo plan: esta es la lógica de fechas más delicada del sistema.

En el módulo agenda:
1. GET /api/v1/citas/disponibilidad?servicioId&mes&zona: calcula las franjas en hora de Colombia (horario_laboral, días hábiles, sin festivos, de +24 h a +30 días, sin las ocupadas por citas PENDIENTE o CONFIRMADA) y conviértelas a la zona IANA del cliente. Devuelve fecha y hora locales, horaColombia y estado (LIBRE, OCUPADO o NO_HABIL).
2. POST /api/v1/citas: valida todo de nuevo en el servidor (nunca confíes en lo que mostró el calendario), genera el código C-NNNN con la secuencia, guarda fecha_hora en UTC más pais y zona_horaria, publica el aviso (correo de confirmación) y responde 201. Si dos clientes toman la misma franja a la vez, el índice ux_cita_franja hace fallar a uno → 409 con el mensaje de la ficha.
3. GET /api/v1/citas (las mías, para el cliente) y PATCH /api/v1/citas/{id}/cancelar (solo PENDIENTE, solo el dueño: RN-11; ajena → 404).
4. Pruebas con el Clock fijo:
   - Bordes: justo 24 h antes, día 30 y día 31, festivo, sábado, 12:00 y 18:00 (no disponibles).
   - Zonas: un cliente en Europe/Madrid y otro en America/Los_Angeles ven las franjas convertidas bien, también en fechas de cambio de horario.
   - Concurrencia: dos hilos confirman la misma franja → uno 201 y el otro 409.
   - Cada fila de "Excepciones" de HU-01 y HU-08.
5. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `./mvnw verify` en verde.
```

**Verifica tú:** con `curl` y la sesión de Laura (o con la prueba `DisponibilidadTest`), pide la disponibilidad del mes con `zona=Europe/Madrid` y comprueba que las 8:00 de Colombia aparecen como 14:00 (o 15:00 en el horario de verano de España). Swagger no se usa para verificar (solo fue para un taller).

### P12 · Agenda: pantallas del cliente

```text
Lee las fichas HU-01 y HU-08 y abre prototipo/cliente/agendar-servicio.html, agendar-fecha.html, agendar-confirmar.html, cita-registrada.html y mis-citas.html con sus CSS.

1. Asistente /cliente/agendar en 3 pasos igual al prototipo: servicio → país, zona horaria si el país tiene varias, calendario del mes en hora local con la equivalencia en hora de Colombia, hora, modalidad y descripción → resumen y confirmar → cita registrada. Se puede volver atrás sin perder lo escrito.
2. Si la API responde 409 (la franja se ocupó), vuelve al paso 2 conservando servicio y descripción, con el mensaje de la ficha.
3. /cliente/citas con la lista de citas y cancelar con diálogo de confirmación (solo las pendientes).
4. Accesibilidad del calendario: navegable con el teclado y días no disponibles anunciados como tales.
5. Pruebas de componentes del asistente. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `npm test` y `npm run build` en verde.
```

**Verifica tú:** agenda una cita con Laura cambiando el país a España. Revisa el correo en Mailpit y cancela la cita desde "Mis citas".

### P13 · Administración de citas, confirmación y cuestionario

```text
Lee las fichas HU-09 y HU-10, RN-02, RN-05, RN-11, RN-12, RN-23 y RN-24. Abre prototipo/admin/citas.html y prototipo/desarrollador/citas-reuniones.html.

Backend:
- Administrador: listar citas con filtros (estado, sin equipo, fecha), asignar un equipo, cancelar con motivo (15 caracteres o más) y reprogramar si la ficha lo permite.
- Desarrollador (Product Owner): ver las citas de su equipo; confirmar (enlace obligatorio si es virtual: RN-12); llenar el cuestionario de la reunión (POST /api/v1/citas/{id}/cuestionario), que deja la cita ATENDIDA (RN-24). El cuestionario no se edita después (RNF-02).
- Avisos al cliente en cada cambio de estado.

Frontend: las dos pantallas iguales al prototipo, incluido el formulario del cuestionario con sus validaciones.

Pruebas de las excepciones de HU-09 y HU-10, y de que un Product Owner no ve las citas de otro equipo. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `./mvnw verify`, `npm test` y `npm run build` en verde.
```

**Verifica tú:** el ciclo completo con las tres cuentas: Laura agenda → Patricia asigna el equipo de Andrés → Andrés confirma con enlace → Andrés llena el cuestionario → la cita queda Atendida.

### P13b · Ingreso con Google y Microsoft (HECHO el 2026-11-20, adelantado por decisión del usuario)

Este paso ya está construido; no hay prompt que pegar. Facebook se descartó (D-50, actualizado): Meta exige HTTPS, la revisión de la app y la política de privacidad en una URL pública, y no siempre entrega el correo verificado. Qué se hizo: `docs/PROGRESO.md` (notas de P13b) y `docs/04-api.md` (flujo 11).

**Antes de usarlo (lo haces tú, una sola vez):**
- Google: en el cliente OAuth que ya creaste para el correo del sistema, agrega la URI de redirección `http://localhost:5173/api/v1/auth/externo/callback/google` (además de la del correo). Mientras la app esté en "Prueba", solo entran las cuentas de Google que agregues como usuarios de prueba.
- Microsoft (opcional; sin sus claves, el botón no aparece): portal de Azure → Microsoft Entra ID → Registros de aplicaciones → Nuevo registro, con "Solo cuentas Microsoft personales", tipo Web y URI de redirección `http://localhost:5173/api/v1/auth/externo/callback/microsoft`; luego Certificados y secretos → Nuevo secreto. Pon `CORETECH_MICROSOFT_ID` y `CORETECH_MICROSOFT_SECRETO` en `prototipo/.env`.

**Para producción (P25):** registra las mismas URI con `https://` y el dominio real, y publica la app de Google (exige la página principal y la política de privacidad `/legal#datos` en un sitio público).

---

## Sprint 3 · Especialidad, proyectos y planificación

### P14 · Especialidad: desarrolladores y equipos

```text
Lee las fichas HU-25 y HU-26, RN-05, RN-18, RN-25 y RN-26. Abre prototipo/admin/desarrolladores.html y prototipo/admin/equipos.html.

Backend (módulo especialidad): registrar y editar desarrolladores (correo @coretechsolutions.co, especialidad); armar equipos con un único Product Owner (ux_un_po_por_equipo), integrantes cuyo rol corresponde a su especialidad (RN-26, disparador tg_validar_integrante) y cupo de 1 a 3 proyectos. Al nombrar un Product Owner se le crea su cuenta con rol PRODUCT_OWNER y debe_cambiar_password = true, y se le envía por correo su contraseña temporal (RF-05, RN-18); nunca se muestra en pantalla. Desactivar a un Product Owner con proyectos activos → 409 (RN-26); sin proyectos activos, su cuenta queda bloqueada hasta que el administrador la reactive.

Expón un servicio público EquipoConsultas (cupo disponible, Product Owner de un equipo) para que los módulos agenda y proyectos lo usen sin tocar los repositorios de especialidad.

Frontend: las dos pantallas iguales al prototipo. Pruebas de las excepciones. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `./mvnw verify` (incluido ModularidadTest), `npm test` y `npm run build` en verde.
```

**Verifica tú:** que al crear un equipo con un Product Owner nuevo llegue a Mailpit el correo con su contraseña temporal, que al entrar con ella lo lleve a "Cambiar contraseña" y que, después de cambiarla, pueda entrar al panel del equipo.

### P15 · Plantillas de fases

```text
Lee la ficha HU-27, RN-27 y RN-28. Abre prototipo/admin/plantillas-fases.html y prototipo/js/plan-editor.js (el editor de fases y pasos del prototipo).

Backend: GET y PUT /api/v1/servicios/{id}/plantilla. Valida en el servicio de 2 a 8 fases con nombres distintos, de 1 a 12 pasos por fase, y cuáles fases aprueba el cliente (RN-28). La base de datos lo vuelve a validar con fn_validar_plantilla. Guarda toda la plantilla en una sola transacción.

Frontend: un componente EditorPlan reutilizable (lo usaremos también en el plan de trabajo) que replique plan-editor.js: agregar, quitar y reordenar fases y pasos con botones accesibles (no solo arrastrar), contador de fases y pasos, y mensajes por campo. Página /admin/plantillas igual al prototipo.

Pruebas del servicio (límites 1, 2, 8 y 9 fases; 12 y 13 pasos; nombre repetido) y del componente. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `./mvnw verify`, `npm test` y `npm run build` en verde.
```

**Verifica tú:** intenta guardar una plantilla con 1 fase y con dos fases del mismo nombre: deben salir los mensajes de error y no guardarse nada.

### P16 · Crear proyecto y lista de proyectos del administrador

```text
Lee las fichas HU-02 y HU-17, RN-04, RN-05, RN-06, RN-27 y, en CLAUDE.md, el criterio de proyecto "en riesgo". Abre prototipo/admin/crear-proyecto.html y prototipo/admin/proyectos.html.

Backend (módulo proyectos):
1. POST /api/v1/proyectos desde una cita ATENDIDA sin proyecto (RN-04): valida el cupo del equipo con EquipoConsultas (RN-05, 409 sin cupo); genera P-NNNN; copia la plantilla del servicio como plan BORRADOR (fases en proyecto_fases y pasos en pasos); avance 0 % (RN-06); 422 si el servicio no tiene una plantilla válida. Todo en una transacción. Avisa al Product Owner y al cliente.
2. GET /api/v1/proyectos (administrador) con los filtros de la ficha HU-17, incluido "en riesgo" calculado en una consulta con el criterio de CLAUDE.md (no se guarda en la base).
3. PATCH /api/v1/proyectos/{codigo} (editar; la fecha de entrega según el estado del plan, D-33: borrador o ajustes pedidos → cambia de una vez; enviado → 409; aprobado → crea un cambio CAMBIAR_FECHA ya AUTORIZADO, con motivo, que acepta el cliente; ver P21) y PATCH /api/v1/proyectos/{codigo}/estado: pausar, reanudar y cancelar con motivo (10 a 300 caracteres), respetando el cupo al reanudar. Si el plan está VENCIDO o RECHAZADO, al reanudar el administrador elige el equipo (el mismo u otro con cupo) y en la misma operación el proyecto pasa a ACTIVO y el plan a BORRADOR (RN-29). Un proyecto nunca se borra: se cancela.

Frontend: las dos pantallas iguales al prototipo (crear proyecto carga los datos de la cita y su cuestionario).

Pruebas: cada excepción de HU-02 y HU-17; un caso por cada condición de "en riesgo" con el Clock fijo; y que un proyecto pausado no ocupa cupo. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `./mvnw verify`, `npm test` y `npm run build` en verde.
```

**Verifica tú:** crea un proyecto desde la cita que atendió Andrés, y comprueba que aparece en la lista con su plan en borrador y que el equipo tiene un cupo menos.

### P17 · Plan de trabajo y cotización

```text
Lee las fichas HU-28 y HU-29, RN-06, RN-27, RN-28 y RN-29 (rango $1.000.000 a $200.000.000). Abre prototipo/desarrollador/plan-de-trabajo-inventario-salon.html, prototipo/admin/plan-de-trabajo-web-duarte.html y prototipo/cliente/plan-inventario-salon.html. Usa el modo plan.

Backend:
1. GET /api/v1/proyectos/{codigo}/plan y PUT (editar el borrador o el plan con ajustes pedidos; solo el Product Owner del equipo o el administrador).
2. POST .../plan/enviar con la cotización: valor, fecha estimada de entrega (≥ inicio + 14 días), qué incluye y qué no. Calcula plan_plazo_respuesta = 3 días hábiles y plan_vence_el = 10 días hábiles con CalendarioHabil.
3. Cliente: POST .../plan/aprobar (el plan queda fijo y la fase 1 pasa a EN_CURSO), POST .../plan/ajustes con un comentario de 20 a 600 caracteres y POST .../plan/rechazar con un motivo de 20 a 600 caracteres (plan RECHAZADO, proyecto PAUSADO, aviso al administrador y al Product Owner, y correo al cliente avisando que el proyecto se cancelará si no responde en 30 días calendario). Cada respuesta se guarda en respuestas_plan y no se edita.
4. TareasProgramadas (diaria): recordatorio al cliente cuando pasa el plazo de 3 días hábiles; a los 10 días hábiles el plan pasa a VENCIDO y el proyecto a PAUSADO (libera el cupo), con un correo al cliente avisando que el proyecto se cancelará si no responde en 30 días calendario; a los 30 días calendario de vencida o rechazada (RECHAZADO: desde la fecha de la respuesta en respuestas_plan) sin que se haya reanudado, aviso al administrador para que lo cancele (no se cancela solo). El plan nunca se aprueba solo.
5. Para retomar un proyecto con el plan vencido o rechazado, el administrador lo reanuda eligiendo el equipo (P16) y el Product Owner revisa el borrador y lo reenvía.

Frontend: las tres pantallas iguales al prototipo, reutilizando EditorPlan, el campo de valor con puntos de miles, el resumen antes de enviar y la vista de la propuesta para el cliente con "Aprobar", "Pedir ajustes" y "Rechazar propuesta".

Pruebas: el ciclo completo; un rechazo y su reanudación; valor 999.999 y 200.000.001 → 422; la tarea programada con el Clock en el día 3 y en el día 10 hábil (con un festivo en medio) y a los 30 días calendario del vencimiento y del rechazo; que un cliente ajeno recibe 404. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `./mvnw verify`, `npm test` y `npm run build` en verde.
```

**Verifica tú:** Andrés envía el plan, Laura pide ajustes, Andrés lo reenvía y Laura lo aprueba. Revisa que la fase 1 quedó en curso y que llegaron los correos.

---

## Sprint 4 · Seguimiento

### P18 · Registrar trabajo y ver el avance

```text
Lee las fichas HU-03 y HU-04, RN-07, RN-08, RN-09 y RN-10, y RNF-02. Abre prototipo/desarrollador/registrar-avance-tienda-en-linea.html, prototipo/cliente/proyecto-tienda-en-linea.html y prototipo/cliente/proyecto-no-encontrado.html.

Backend (módulo seguimiento):
1. PATCH /api/v1/pasos/{id}: marcar un paso de la fase actual como HECHO con una nota de 20 a 400 caracteres (20 a 500 si es una corrección o un ajuste). Solo el Product Owner del equipo (RN-07). Lo publicado no se edita ni se borra (tg_proteger_pasos). Máximo 12 pasos de tipo PASO por fase; las correcciones y los ajustes no cuentan.
2. POST /api/v1/pasos/{id}/adjuntos: hasta 5 archivos PNG, JPG, SVG o PDF (valida el tipo real por su contenido, no solo la extensión), guardados por ArchivoStorage; se descargan por la API con control de acceso.
3. GET /api/v1/proyectos/{codigo} para el cliente: fases con estado y porcentaje, pasos hechos con su nota y sus adjuntos, en lenguaje sencillo. Proyecto ajeno → 404 (RN-10) y queda en auditoría.
4. Avisos al cliente al publicar un paso.

Frontend: pantalla "Registrar trabajo" y detalle del proyecto del cliente con la línea de tiempo de fases, iguales al prototipo; página de proyecto no encontrado.

Pruebas: las excepciones de HU-03 y HU-04; intentar modificar un paso HECHO falla; subir un .exe renombrado a .png → 422. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `./mvnw verify`, `npm test` y `npm run build` en verde.
```

**Verifica tú:** Andrés marca un paso con un boceto adjunto y Laura lo ve en el detalle de su proyecto. Con la cuenta de otro cliente, abre la URL de ese proyecto: debe decir "Proyecto no encontrado".

### P19 · Fases: entregar, aprobar, ajustes, correcciones y garantía

```text
Lee las fichas HU-11, HU-12 y HU-13, RN-08, RN-13, RN-16, RN-17 y RN-31. Revisa en db/restricciones.sql tg_proteger_fases y tg_recalcular_avance. Usa el modo plan.

Backend:
1. POST /api/v1/fases/{id}/entregar: el Product Owner entrega una fase con todos sus pasos hechos (los QUITADO no cuentan) y sin correcciones abiertas en esa fase (409 si no; las de otras fases no bloquean). Si el plan marca que el cliente la aprueba, pasa a EN_REVISION; si no, el equipo la cierra (APROBADA).
2. Cliente: POST /api/v1/fases/{id}/aprobar o POST .../solicitudes-cambio (AJUSTE usa una de 2 rondas: la fase vuelve a EN_CURSO con un paso de tipo AJUSTE y el cliente ve "Ajuste 1 de 2"; ALCANCE pasa a POR_COTIZAR y se cotiza antes de hacerse con un cambio de plan AGREGAR_ALCANCE en P21: RN-17, D-32). El origen de los pasos AJUSTE y ALCANCE lo pone el servicio: "Lo pidió el cliente" (D-44).
3. Correcciones (HU-12): pasos de tipo CORRECCION en la fase afectada, con origen "Lo pidió el cliente", "La encontramos al construir" o "La encontramos en pruebas"; si la fase estaba aprobada pasa a EN_CORRECCION y deja de sumar (RN-16) hasta terminarlas.
4. TareasProgramadas: recordatorio y aprobación automática de las fases EN_REVISION a los 3 días hábiles (RN-17); cierre de garantías a los 30 días (RN-13, RN-31); borrado de los archivos adjuntos de proyectos cancelados o finalizados hace más de 12 meses, marcando archivo_eliminado_at (RNF-09).
5. Al aprobar la última fase: 100 %, EN_GARANTIA y luego FINALIZADO. Después de cambiar fases, relee el proyecto: el avance lo calcula el disparador.

Frontend: entregar fase, aprobar o pedir cambios, registrar correcciones y la vista de garantía, iguales al prototipo.

Pruebas: el ciclo de una fase con 2 rondas de ajuste y el intento de una tercera; aprobación automática con el Clock; corrección sobre una fase aprobada (el porcentaje baja y luego vuelve); proyecto completo hasta FINALIZADO. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `./mvnw verify`, `npm test` y `npm run build` en verde.
```

**Verifica tú:** lleva el proyecto P-0031 de demostración hasta el 100 % y comprueba que queda En garantía con su fecha de fin.

---

## Sprint 5 · Comunicación, cambios de plan y dashboard

### P20 · Mensajes y solicitudes de reunión

```text
Lee las fichas HU-14, HU-15 y HU-16, RN-07, RN-14 y RN-15. Abre prototipo/admin/solicitudes.html y la sección de mensajes del detalle del proyecto en el prototipo.

Backend: mensajes de un proyecto, solo entre el cliente dueño y el Product Owner del equipo (RN-14); el autor edita su mensaje durante 5 minutos (PATCH /api/v1/mensajes/{id}, luego 409; tg_proteger_mensajes) y nunca se borran; solicitar una reunión solo con el plan aprobado, guardando la fase en curso (una PENDIENTE por proyecto: RN-15, ux_solicitud_abierta → 409); programarla o rechazarla con motivo (Product Owner o administrador). El cliente elige el tema de la lista del prototipo; el Product Owner responde sin tema (D-41). Después de la reunión, el Product Owner llena el resumen (POST /api/v1/solicitudes-reunion/{id}/resumen: resumen 30–1000, qué pidió el cliente 20–600 y siguiente paso NINGUNO, DENTRO_DEL_PLAN o CAMBIO_DE_PLAN); la solicitud queda ATENDIDA y el resumen no se edita (D-42; migración nueva: tabla resumenes_reunion, inmutable, y seq_codigo_solicitud). Antes de la hora programada → 409 "La reunión aún no ha ocurrido". Avisos en cada paso.

Frontend: el hilo de mensajes en el detalle del proyecto (cliente y equipo) con "Editar" visible solo los primeros 5 minutos y la marca "Editado", el formulario de solicitar reunión y /admin/solicitudes, iguales al prototipo. El formulario del resumen de la reunión no está en el prototipo: se hace con el mismo diseño del cuestionario de la cita (desarrollador/citas-reuniones.html) y el resumen se muestra al administrador y al cliente.

Pruebas de las excepciones de las tres HU. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `./mvnw verify`, `npm test` y `npm run build` en verde.
```

**Verifica tú:** que Laura y Andrés se escriben, y que Laura no puede pedir una segunda reunión mientras la primera está pendiente.

### P21 · Cambios de un plan aprobado

```text
Lee la ficha HU-30, RN-30 y, en db/restricciones.sql, las restricciones ck_cp_*, ux_cambio_plan_abierto y tg_validar_cambio_plan. Abre en el prototipo la tarjeta de cambio de plan de prototipo/desarrollador/registrar-avance-app-de-reservas.html, prototipo/cliente/proyecto-tienda-en-linea.html y prototipo/admin/proyectos.html.

Backend:
0. Migración nueva para D-32: valor AGREGAR_ALCANCE en tipo_cambio_plan, columnas cambios_plan.solicitud_cambio_id, titulo_paso y explicacion_paso, y sus CHECK y reglas en tg_validar_cambio_plan (ver docs/05-base-datos.md, "Cambios previstos"). Actualiza el DBML y CatalogoErroresBaseDatos.
1. POST /api/v1/proyectos/{codigo}/cambios-plan (Product Owner): AGREGAR_FASE, QUITAR_FASE (solo fases pendientes), CAMBIAR_FECHA (solo la fecha de entrega), QUITAR_PASO (un paso pendiente de la fase actual o de una pendiente, sin fecha ni valor; la fase conserva al menos un paso) o AGREGAR_ALCANCE (cotiza el trabajo extra de una solicitud ALCANCE en POR_COTIZAR: título y explicación del paso, costo como valor adicional y nueva fecha de entrega); motivo de 20 a 500 caracteres; valor adicional de 0 a $200.000.000; uno abierto por proyecto (409). El administrador también crea un CAMBIAR_FECHA, ya AUTORIZADO, al cambiar la entrega desde "Editar proyecto" (D-33, P16).
1b. AGREGAR_ALCANCE: al autorizarlo, la solicitud pasa a COTIZADO; al aceptarlo el cliente, a ACEPTADO y se crea el paso ALCANCE en la fase en curso (origen "Lo pidió el cliente"; no cuenta en el límite de 12 ni en el porcentaje); al rechazarlo, a RECHAZADO; cuando el paso queda HECHO, a RESUELTO.
2. PATCH /api/v1/cambios-plan/{id}/autorizar o /rechazar (administrador, el rechazo con motivo). Si es QUITAR_PASO en una fase que no aprueba el cliente, autorizar lo aplica en la misma transacción (cambio ACEPTADO, paso QUITADO) y avisa al cliente.
3. PATCH /api/v1/cambios-plan/{id}/aceptar o /rechazar (cliente). Al aceptar se aplica al plan en una transacción: agrega la fase, la marca QUITADA, cambia la fecha o marca el paso QUITADO. La cotización inicial no cambia; el valor total = cotización + adicionales aceptados.
4. Sin autorización, el Product Owner sigue pudiendo agregar, renombrar y reordenar pasos pendientes con el plan aprobado (PUT del plan), con aviso al cliente.

Frontend: proponer el cambio (equipo), autorizar (administrador, con la lista de cambios por autorizar en el dashboard) y la tarjeta antes y después para el cliente, iguales al prototipo.

Pruebas: los cinco tipos de punta a punta (incluido AGREGAR_ALCANCE desde una solicitud del cliente y el CAMBIAR_FECHA que crea el administrador) (QUITAR_PASO en una fase que aprueba el cliente y en una que no); quitar una fase en curso → 409; quitar el último paso de una fase → 422; un segundo cambio abierto → 409; el porcentaje se recalcula bien al agregar y al quitar fases. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `./mvnw verify`, `npm test` y `npm run build` en verde.
```

**Verifica tú:** Andrés propone agregar una fase con valor adicional → Patricia la autoriza → Laura la acepta. Comprueba que el plan muestra la fase nueva y el valor total actualizado.

### P22 · Dashboard del administrador

```text
Lee la ficha HU-23 y abre prototipo/admin/dashboard.html.

Backend: GET /api/v1/dashboard con los indicadores y listas de la ficha (citas por atender, proyectos activos y en riesgo, planes por aprobar, cambios de plan por autorizar, solicitudes de reunión pendientes, carga de cada equipo, etc.). Hazlo con consultas de solo lectura eficientes, sin traer todas las entidades a memoria. Cada módulo expone su consulta y el dashboard las combina.

Frontend: /admin igual al prototipo, con los pendientes y botones de acción del mismo ancho.

Pruebas del endpoint con datos conocidos. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `./mvnw verify`, `npm test` y `npm run build` en verde.
```

**Verifica tú:** que los números del dashboard coincidan con lo que ves en Citas, Proyectos y Solicitudes.

---

## Sprint 6 · Cierre

### P23 · Pruebas de punta a punta y accesibilidad

```text
Lee docs/PROGRESO.md (trazabilidad) y docs/08-plan-desarrollo.md (definición de terminado).

1. Configura Playwright en prototipo/frontend/e2e con un perfil que levante la API con datos demo sobre una base limpia.
2. Pruebas E2E de los flujos completos: registro → agendar → cancelar; asignar → confirmar → cuestionario → crear proyecto; plan → ajustes → aprobar; pasos → entregar → aprobar fase → garantía; cambio de plan de tres pasos; mensajes y solicitud de reunión.
3. axe-core (@axe-core/playwright) en todas las rutas a 375 px y 1440 px: 0 violaciones WCAG 2.1 AA (RNF-07).
4. Revisa que ninguna página se desborde a 375, 768, 1024, 1280 y 1440 px (RNF-03).
5. Completa la tabla de trazabilidad: cada HU con al menos una prueba que la cubre. Si alguna HU no está completa, dilo; no la marques como hecha.
6. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `npx playwright test` en verde.
```

**Verifica tú:** que la trazabilidad muestre las 30 HU como hechas y con su prueba.

### P24 · Requerimientos no funcionales y seguridad

```text
Lee los RNF-01 a RNF-14 en docs/01-requerimientos.md con sus criterios medibles.

Para cada RNF comprueba su criterio y anota el resultado en docs/PROGRESO.md (sección "Verificación de RNF"):
1. RNF-04: prueba de carga con k6 (200 usuarios simultáneos en los endpoints más usados) → P95 < 500 ms. Si no se cumple, revisa consultas N+1 e índices, y corrige.
2. RNF-01 y RNF-10: revisión de seguridad. Todos los endpoints tienen permiso (genera una lista y compárala con la matriz); la cookie lleva sus banderas; la protección por Origin; rechazo de archivos peligrosos; nada sensible en los logs.
3. RNF-02: pruebas que intentan UPDATE y DELETE sobre pasos publicados, fases aprobadas, respuestas del plan, cuestionarios y auditoría → todas rechazadas.
4. RNF-05: scripts de respaldo diario (pg_dump más el volumen de archivos) y de restauración, probados restaurando en una base nueva.
5. RNF-13: medir que los correos salen en menos de 1 minuto.
6. Encabezados de seguridad en Nginx (CSP, HSTS, X-Content-Type-Options, Referrer-Policy).
Corrige lo que falle y haz commit.
```

**Verifica tú:** que la sección "Verificación de RNF" tenga los 14 RNF, cada uno con su resultado.

### P25 · Despliegue con Docker y HTTPS

```text
Lee docs/06-arquitectura.md (contenedores) y RNF-05, RNF-09 y RNF-11.

1. Dockerfile del backend (multi-stage: compila con Maven y ejecuta con JRE 17, usuario sin privilegios) y del frontend (compila con Node y sirve el build con Nginx).
2. Nginx: sirve la SPA (fallback a index.html), enruta /api/v1 a la API, termina HTTPS con TLS 1.2 o superior y redirige HTTP a HTTPS. En local, un certificado autofirmado generado por un script.
3. docker-compose.prod.yml: nginx, api, db y volumen de archivos, con reinicio automático, healthchecks y variables desde un .env (agrega .env.example; nunca subas .env).
4. Perfil prod: cookie Secure, sin datos demo, logs en formato JSON, Swagger desactivado.
4b. Correos reales por Gmail (obligatorio, D-51): producción no tiene SMTP; los correos salen por la cuenta que el administrador conecta en «Correo del sistema». docker-compose.prod.yml pasa a la API CORETECH_GOOGLE_ID, CORETECH_GOOGLE_SECRETO, CORETECH_CIFRADO_CLAVE, CORETECH_SESION_SECRETO y CORETECH_URL_PORTAL desde prototipo/.env (plantilla: .env.example) y no incluye Mailpit. Agrega en Google Cloud la URI de redirección https://<dominio>/api/v1/correo-sistema/gmail/callback. Documenta en el README cómo crear el cliente OAuth y conectar la cuenta.
5. Documenta en prototipo/README.md cómo desplegar, respaldar y restaurar.
6. Actualiza docs/PROGRESO.md y haz commit.

Verificación: `cd prototipo && docker compose -f docker-compose.prod.yml up -d --build`, abre https://localhost y completa el flujo de registro y agendar.
```

**Verifica tú:** que todo funcione en https://localhost con la base vacía (sin datos demo) creando las cuentas desde cero, conecta Gmail en «Correo del sistema» y comprueba que el enlace para restablecer la contraseña y el correo de la cita lleguen a **tu buzón real** (no a spam), enviados desde helix.jmdev2026@gmail.com.

### P26 · Revisión final

```text
Haz una revisión final del proyecto como lo haría un revisor exigente:
1. Recorre docs/02-reglas-negocio.md regla por regla y dime en qué clase y en qué prueba se cumple cada una. Si alguna no se cumple, corrígela.
2. Ejecuta todas las pruebas (backend, frontend y E2E) y muéstrame el resumen.
3. Busca código muerto, TODO sin resolver, secretos en el repositorio y dependencias con vulnerabilidades conocidas (./mvnw dependency-check o npm audit).
4. Actualiza la documentación que haya quedado atrás (db/coretech_solutions.dbml si cambió el modelo, docs/04-api.md con los endpoints finales o enlace a Swagger, README.md).
5. Deja docs/PROGRESO.md completo y haz el commit final.
```

---

## Prompts de apoyo (úsalos cuando los necesites)

### Retomar después de una pausa

```text
Lee CLAUDE.md y docs/PROGRESO.md. Dime en qué paso quedamos, qué quedó a medias según "Notas para la próxima sesión" y qué falta para cerrar ese paso. No escribas código todavía.
```

### Algo falla

```text
La verificación del paso [PNN] falla con este error:

[pega aquí el error completo]

Busca la causa antes de cambiar código: explícame qué está pasando y por qué. Luego corrígelo con el cambio mínimo, sin desactivar pruebas ni restricciones de la base de datos, y vuelve a correr la verificación completa del paso.
```

### Algo no se parece al prototipo

```text
La pantalla [ruta] no se parece al prototipo [archivo del prototipo]. Compara los dos (estructura HTML, clases CSS, textos, espaciados, estados de error y vista en 375 px) y corrige las diferencias. No cambies el prototipo.
```

### Cambiar una regla de negocio

```text
Quiero cambiar esta regla: [describe el cambio]. Antes de tocar código dime qué documentos (docs/, db/, CLAUDE.md), migraciones, servicios, pruebas y pantallas afecta. Espera mi aprobación y luego aplícalo en todos, con una migración nueva de Flyway si cambia la base de datos.
```
