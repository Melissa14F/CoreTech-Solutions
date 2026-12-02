# Base de datos

Motor: **PostgreSQL 15** (probado también en 16). Zona horaria del negocio: `America/Bogota`. Valores en pesos colombianos (COP).

## Archivos (carpeta `db/`)

| Archivo | Qué es | Cuándo usarlo |
|---|---|---|
| `coretech_solutions.dbml` | Modelo fuente (33 tablas: 27 de V1, `rol_permisos_vetados` de V6, `sesiones_cerradas` de V7, `correo_sistema` de V8, `cuentas_externas` de V9, `resumenes_reunion` de V14 y `tokens_verificacion_correo` de V19; 17 enums, notas por tabla con su HU/RN) | Para leer el modelo o editarlo en https://dbdiagram.io |
| `coretech_solutions.sql` | Solo el esquema (CREATE TYPE / CREATE TABLE / FK) exportado del DBML | Referencia |
| `restricciones.sql` | CHECK, índices únicos parciales, funciones y disparadores con las reglas de negocio | Referencia |
| `datos_iniciales.sql` | Roles, permisos, servicios, plantillas de fases y pasos, horario laboral | Datos semilla |
| `coretech_solutions_completo.sql` | Los tres anteriores en un solo script | **Este es el que se ejecuta** para crear la base |
| `coretech_dbdiagram.png` | Diagrama del esquema (desactualizado desde el 2026-11-18: falta exportarlo de nuevo desde el DBML) | Vista rápida |

> Las llaves foráneas son `DEFERRABLE INITIALLY IMMEDIATE`. `pasos.proyecto_fase_id` además es `ON DELETE CASCADE`, para quitar una fase completa de un plan en borrador.
>
> `coretech_solutions_completo.sql` se regenera uniendo los tres scripts: `cat coretech_solutions.sql restricciones.sql datos_iniciales.sql > coretech_solutions_completo.sql`.

## Migraciones en el backend

Usa **Flyway**. La primera migración (`V1__esquema_inicial.sql`) es una copia de `coretech_solutions_completo.sql`; desde ahí, cada cambio es una migración nueva (`V2__...`). No edites una migración que ya se ejecutó. Si cambias el modelo, actualiza también el DBML para que la documentación no quede atrás.

| Migración | Contenido |
|---|---|
| `V1__esquema_inicial.sql` | Copia exacta de `db/coretech_solutions_completo.sql` (esquema, restricciones, disparadores y datos semilla) |
| `V2__secuencias_codigos.sql` | Secuencias `seq_codigo_cita` y `seq_codigo_proyecto` y funciones `fn_siguiente_codigo_cita()` → `C-0001`, `fn_siguiente_codigo_proyecto()` → `P-0001` y `fn_formatear_codigo(prefijo, n)` (mínimo 4 dígitos, sin recortar desde 10000) |
| `V3__explicacion_pasos_y_plan_en_revision.sql` | D-23: `pasos.explicacion` deja de ser obligatoria y `ck_pasos_explicacion` (PASO: opcional, máx. 160; CORRECCION, AJUSTE o ALCANCE: 20 a 400). D-26: `fn_plan_en_revision` con `tg_plan_en_revision_fases` y `tg_plan_en_revision_pasos` (con el plan ENVIADO, RECHAZADO o VENCIDO no se insertan, cambian ni borran fases ni pasos) |
| `V4__permisos_por_rol.sql` | Los 19 permisos (`citas.agendar`, `seguridad.cuentas`…) y la matriz por rol de `prototipo/admin/roles-permisos.html` en `rol_permisos` (`bloqueado` = fijado por una regla del negocio, RN-19). V1 traía los roles pero no los permisos |
| `V5__contenido_sitio.sql` | Los 27 textos editables de la página principal en `contenido_sitio` (clave, sección, valor y largo mínimo y máximo de `prototipo/admin/contenido.html`; valores de `prototipo/index.html`). V1 creaba la tabla sin filas |
| `V6__matriz_permisos.sql` | HU-21, RN-19: `permisos` guarda cómo se muestra (`nombre`, `ayuda`, `regla`, `orden`) y suma dos permisos que nadie puede tener (`proyectos.editar_avances` y `seguridad.editar_auditoria`, RNF-02), para mostrar la matriz completa del prototipo (21 filas). Tabla nueva `rol_permisos_vetados` (`rol_id`, `permiso_id`, `motivo`): las casillas con candado "no permitido" (`rol_permisos` solo guarda lo permitido). Disparador `tg_proteger_rol_permisos` (`fn_proteger_rol_permisos`): no se borra ni se desbloquea un permiso fijo y no se inserta uno vetado (→ 422) |
| `V7__invalidar_sesiones.sql` | RNF-10: `usuarios.version_sesion` (va en el token; sube al cambiar o restablecer la contraseña y al anonimizar, y cierra todas las sesiones anteriores) y tabla `sesiones_cerradas` (`jti`, `expira_at`): los tokens cerrados con "Cerrar sesión" hasta que vencen; las filas vencidas se borran al cerrar otra sesión |
| `V8__correo_sistema.sql` | D-51: tabla `correo_sistema` (una fila, `id = 1`): la cuenta de Gmail que envía los correos, el permiso de Google cifrado (`token_cifrado`, AES-GCM con `CORETECH_CIFRADO_CLAVE`), `estado` CONECTADO o REVOCADO, quién y cuándo la conectó y el último error. Nunca guarda contraseñas |
| `V9__cuentas_externas.sql` | RF-50, D-50: tabla `cuentas_externas` (`usuario_id`, `proveedor` GOOGLE o MICROSOFT, `sujeto`, `email`): el vínculo de un cliente con su cuenta de Google o Microsoft, único por proveedor y sujeto. `usuarios.password_hash` pasa a ser opcional (clientes que se registran con Google o Microsoft, sin contraseña del portal) |
| `V10__dias_habiles_en_consultas.sql` | P16, HU-17: función `fn_dias_habiles_entre(desde, hasta)` (días hábiles de (desde, hasta], de lunes a viernes sin los festivos de `dias_no_habiles`; igual que `CalendarioHabil.diasHabilesEntre`). La usa la consulta de la lista de proyectos para calcular "en riesgo" sin guardarlo. No cambia tablas |
| `V11__permiso_planificar.sql` | P17, HU-28: permiso `proyectos.planificar` (preparar y enviar el plan y la cotización, RN-27 a RN-29) en el lugar 13 de la matriz (el orden se corre en dos pasos porque `ux_permisos_orden` no es diferible). Product Owner y administrador lo tienen fijo (`rol_permisos.bloqueado`); el cliente lo tiene vetado (`rol_permisos_vetados`) |
| `V12__marcas_de_avisos_del_plan.sql` | P17, HU-29: `proyectos.plan_recordado_at` y `plan_cancelacion_avisada_at` (marcas de que el recordatorio y el aviso de 30 días ya salieron; se borran al reenviar el plan y al reanudar). Así la tarea diaria no repite ni pierde avisos |
| `V13__recordatorio_fase_entregada.sql` | P19, HU-11: `proyecto_fases.plazo_recordado_at` (marca de que el recordatorio de la fase entregada, a los 2 días hábiles, ya salió; una sola vez, RN-17). Se borra al entregar de nuevo tras un ajuste. Mismo patrón de V12 |
| `V14__resumenes_reunion.sql` | P20, HU-16, D-42: tabla `resumenes_reunion` (el resumen de una reunión de seguimiento atendida: resumen 30–1000, qué pidió el cliente 20–600 y siguiente paso `NINGUNO`, `DENTRO_DEL_PLAN` o `CAMBIO_DE_PLAN`; inmutable con `fn_bloquear_cambios`) y `seq_codigo_solicitud` con `fn_siguiente_codigo_solicitud()` (S-0001). |
| `V15__cambio_de_alcance_tipo.sql` y `V16__cambio_de_alcance.sql` | P21, HU-30, D-32: valor `AGREGAR_ALCANCE` en `tipo_cambio_plan` (V15, aparte: PostgreSQL no deja usar un valor de enum nuevo en la misma transacción) y, en `cambios_plan`, `solicitud_cambio_id`, `titulo_paso` (3–80) y `explicacion_paso` (20–400) con `ck_cp_alcance`; `fn_validar_cambio_plan` revisa que la solicitud sea de alcance, del mismo proyecto y esté POR_COTIZAR. Variación frente a lo previsto: la solicitud no es única en la tabla sino en un índice parcial (`ux_cp_solicitud`, solo cambios vivos), para poder cotizar de nuevo si el administrador rechaza la primera cotización. |
| `V17__correo_libre_del_personal.sql` | El personal (administradores y desarrolladores) puede registrarse con cualquier correo válido, no solo con el de la empresa: `ck_dev_correo` pasa a revisar solo el formato |
| `V18__festivos_de_colombia.sql` | RN-01: festivos de Colombia de 2026 a 2030 en `dias_no_habiles` (Ley 51 de 1983 y Ley 2578 de 2026), para que existan también en producción. Respeta las fechas ya registradas. No cambia tablas. Antes de 2031 hace falta otra migración |
| `V19__verificacion_de_correo.sql` | Verificación del correo de quien se registra con contraseña: columna `usuarios.email_verificado_at` (personal y cuentas con Google o Microsoft quedan verificados; los clientes con contraseña, no) y tabla `tokens_verificacion_correo` (enlace de 48 horas y un solo uso, solo el hash del token). El ingreso con Google o Microsoft que se une a una cuenta con el correo sin verificar descarta su contraseña |
| `V20__permiso_horario_y_festivos.sql` | Permiso `agenda.configurar` (cambiar el horario de atención y los festivos): solo ADMINISTRADOR, bloqueado; vetado para CLIENTE y PRODUCT_OWNER. Ocupa el lugar 17 de la matriz de Roles y permisos |
| `V21__origen_de_dias_no_habiles.sql` | `dias_no_habiles.origen` (FESTIVO = festivo oficial de Colombia, que el sistema completa solo; EMPRESA = día sin atención que puso la administración). Las filas que ya existían quedan como FESTIVO |
| `V22__orden_permiso_horario.sql` | Solo datos: `permisos.orden` de `sitio.contenido` (17) y `agenda.configurar` (18). V20 había metido el permiso del horario entre los dos de «Sitio web» y la matriz de Roles y permisos mostraba ese grupo dos veces |

Los scripts de `db/` (`coretech_solutions.sql`, `restricciones.sql`, `datos_iniciales.sql` y `coretech_solutions_completo.sql`) quedan como estaban en V1: no se editan. Los cambios posteriores están en las migraciones de esta tabla y en el DBML.

Las migraciones están en `prototipo/backend/src/main/resources/db/migration/` y `.gitattributes` las guarda sin convertir fin de línea (el checksum de Flyway no cambia entre Windows y Linux).

Con JPA usa `spring.jpa.hibernate.ddl-auto=validate` (nunca `update` ni `create`): el esquema lo manda Flyway.

## Grupos de tablas (= módulos del backend)

| Grupo | Tablas | Módulo |
|---|---|---|
| Seguridad y usuarios | `roles`, `permisos`, `rol_permisos`, `rol_permisos_vetados`, `usuarios`, `tokens_recuperacion`, `tokens_verificacion_correo` | acceso |
| Sesiones | `sesiones_cerradas` | compartido (seguridad) |
| Correo del sistema | `correo_sistema` | compartido (correo) |
| Cuentas de Google y Microsoft | `cuentas_externas` | acceso |
| Especialidad | `desarrolladores`, `equipos`, `integrantes_equipo` | especialidad |
| Sitio público | `servicios`, `contenido_sitio` | catalogo |
| Agendamiento | `horario_laboral`, `dias_no_habiles`, `citas`, `cuestionarios_cita` | agenda |
| Planificación | `plantilla_fases`, `plantilla_pasos`, `respuestas_plan`, `cambios_plan` | proyectos (planificación) |
| Proyectos y fases | `proyectos`, `proyecto_fases`, `pasos`, `adjuntos_paso`, `solicitudes_cambio` | proyectos / seguimiento |
| Comunicación y control | `mensajes`, `solicitudes_reunion`, `resumenes_reunion`, `notificaciones`, `auditoria` | comunicacion / transversal |

## Estados (enums)

| Enum | Valores |
|---|---|
| `estado_cita` | PENDIENTE → CONFIRMADA → ATENDIDA (al guardar el cuestionario) · CANCELADA |
| `modalidad` | PRESENCIAL, VIRTUAL (requiere enlace al confirmar, RN-12) |
| `estado_proyecto` | ACTIVO (ocupa cupo), PAUSADO (no ocupa cupo), EN_GARANTIA (30 días), FINALIZADO, CANCELADO |
| `estado_plan` | BORRADOR → ENVIADO → AJUSTES_PEDIDOS ↺ · APROBADO · RECHAZADO (el cliente no lo quiere: proyecto PAUSADO) · VENCIDO (10 días hábiles sin respuesta: proyecto PAUSADO). RECHAZADO y VENCIDO vuelven a BORRADOR solo al reanudar el proyecto, en la misma operación (`estado = 'ACTIVO', estado_plan = 'BORRADOR'`) |
| `tipo_respuesta_plan` | APROBADO, AJUSTES_PEDIDOS, RECHAZADO (historial en `respuestas_plan`) |
| `estado_fase` | PENDIENTE, EN_CURSO, EN_REVISION, APROBADA (suma su %), EN_CORRECCION (no suma), QUITADA |
| `estado_paso` / `tipo_paso` | PENDIENTE, EN_CURSO, HECHO, QUITADO (quitado del plan aprobado con un cambio aceptado; no se borra) / PASO, CORRECCION, AJUSTE, ALCANCE |
| `estado_cambio` | ABIERTO, POR_COTIZAR, COTIZADO, ACEPTADO, RECHAZADO, RESUELTO |
| `tipo_cambio_plan` / `estado_cambio_plan` | AGREGAR_FASE, QUITAR_FASE, CAMBIAR_FECHA, QUITAR_PASO (+ AGREGAR_ALCANCE con la migración prevista de P21, D-32) / PROPUESTO → AUTORIZADO → ACEPTADO · RECHAZADO_ADMIN · RECHAZADO_CLIENTE. QUITAR_PASO en una fase que no aprueba el cliente: PROPUESTO → ACEPTADO al autorizarlo el administrador. El CAMBIAR_FECHA que crea el administrador desde "Editar proyecto" se inserta ya AUTORIZADO (D-33; la base lo permite: el recorrido solo se valida al actualizar) |
| `estado_solicitud` | PENDIENTE, PROGRAMADA, RECHAZADA, CANCELADA, ATENDIDA |
| `especialidad` / `rol_equipo` | FRONTEND, BACKEND, FULL_STACK, MOVIL, QA, UX_UI / + PRODUCT_OWNER |

## Reglas que ya protege la base de datos

El backend debe validar lo mismo **antes** (para responder 409/422 con un mensaje claro), pero la base es la última barrera:

- **Franja única:** `ux_cita_franja` — una sola cita PENDIENTE o CONFIRMADA por fecha y hora (RN-02). Si dos clientes confirman a la vez, el segundo recibe una violación de unicidad → responde **409**.
- **Citas:** solo en hora en punto (`ck_citas_franja`); VIRTUAL confirmada exige enlace; descripción de 20 a 500 caracteres.
- **Un Product Owner por equipo:** `ux_un_po_por_equipo` (RN-25); cupo del equipo de 1 a 3 proyectos (`ck_equipos_cupo`).
- **Proyecto:** entrega ≥ inicio + 14 días; valor cotizado entre $1.000.000 y $200.000.000 (`ck_proyectos_valor`); no se envía el plan sin valor y condiciones; un plan VENCIDO o RECHAZADO solo con proyecto PAUSADO o CANCELADO (`ck_proyectos_vencido`); transiciones del plan validadas por `tg_validar_estado_plan` (al vencer o rechazarse pone el proyecto en PAUSADO; al reanudar, el plan vuelve a BORRADOR y se borran las fechas de envío). La regla de los 30 días calendario para cancelar una propuesta vencida o rechazada no está en la base: es una tarea programada que avisa al administrador (VENCIDO: `plan_vence_el + 30 días`; RECHAZADO: fecha de la última respuesta RECHAZADO en `respuestas_plan` + 30 días).
- **Fases:** `tg_proteger_fases` impide editar o borrar fases aprobadas; `tg_recalcular_avance` recalcula `proyectos.avance_porcentaje` al cambiar el estado de una fase (RN-08). Máximo 2 rondas de ajuste por fase.
- **Plan:** plantilla válida = 2 a 8 fases con al menos un paso cada una (RN-28, `fn_validar_plantilla`). Con el plan ENVIADO, RECHAZADO o VENCIDO, `fn_plan_en_revision` (V3) no deja insertar, cambiar ni borrar sus fases ni sus pasos (RN-27). Al aprobar el plan, el servicio cambia primero `proyectos.estado_plan` y después inicia la fase 1.
- **Garantía:** `ck_proyectos_garantia` exige avance 100 % mientras el proyecto está EN_GARANTIA. Por eso, en garantía, una corrección sobre una fase aprobada no la pasa a EN_CORRECCION: la fase sigue APROBADA (RN-16, decisión D-22).
- **Cambios de plan:** uno abierto por proyecto (`ux_cambio_plan_abierto`); valor adicional de 0 a $200.000.000; reglas por tipo (`ck_cp_*`, `tg_validar_cambio_plan`); recorrido de estados validado por `tg_validar_estado_cambio_plan` (un cambio cerrado no cambia). QUITAR_PASO: un paso PENDIENTE de tipo PASO, de la fase actual o de una pendiente, sin fecha nueva ni valor adicional; la fase conserva al menos un paso.
- **Solicitudes de reunión:** una PENDIENTE por proyecto (`ux_solicitud_abierta`, RN-15). Cada una se cierra con un resumen inmutable (`resumenes_reunion`, V14): `ck_resumen_texto`, `ck_resumen_pidio` y `ck_resumen_siguiente`.
- **Inmutables (RNF-02):** `respuestas_plan`, `cuestionarios_cita` y `auditoria` rechazan UPDATE y DELETE (`fn_bloquear_cambios`). En `pasos`, `tg_proteger_pasos` impide editar o borrar un paso HECHO o QUITADO; solo deja borrar pasos pendientes con el plan en BORRADOR o AJUSTES_PEDIDOS, y con el plan aprobado solo deja pasar un paso a QUITADO si hay un cambio QUITAR_PASO aceptado.
- **Permisos (RN-19, V6):** `tg_proteger_rol_permisos` impide quitar o desbloquear un permiso fijo (`rol_permisos.bloqueado`) y dar uno vetado (`rol_permisos_vetados`).
- **Categorías de la auditoría (P09):** `auditoria.categoria` es texto (no enum): citas, proyectos, avances, solicitudes, usuarios, permisos, sitio, sesiones y seguridad (los filtros de `admin/auditoria.html`). Las fija `CategoriaAuditoria` en el backend.
- **Pasos:** título de 3 a 80 caracteres, igual que en la plantilla (`ck_pasos_titulo`); explicación opcional de máximo 160 en un PASO y obligatoria de 20 a 400 en una corrección, un ajuste o un cambio de alcance (`ck_pasos_explicacion`, V3; la explicación de un ajuste la escribe el equipo y no copia la descripción del cliente, que queda en `solicitudes_cambio`); nota de 20 a 400 caracteres en un PASO y de 20 a 500 en una corrección o ajuste (`ck_pasos_nota`). El máximo de 12 pasos por fase cuenta solo los de tipo PASO no QUITADO y lo valida el servicio. Para entregar una fase, todos sus pasos no QUITADO deben estar HECHO.
- **Mensajes:** `tg_proteger_mensajes` deja editar tema y contenido solo durante 5 minutos desde el envío (marca `editado_at`) y no deja borrarlos.
- **Notificaciones:** hasta 3 intentos de envío del correo (`ck_notif_intentos`), con el último error en `ultimo_error`.
- **Usuarios:** correo único sin distinguir mayúsculas (`ux_usuarios_email_ci`); celular colombiano `3XXXXXXXXX`; máximo 5 intentos fallidos. El personal admite cualquier correo válido (V17). Una cuenta anonimizada queda inactiva (`ck_usuarios_anonimo`).
- **Origen de un paso:** `ck_pasos_origen` exige `origen` en CORRECCION, AJUSTE y ALCANCE. Corrección: "Lo pidió el cliente", "La encontramos al construir" o "La encontramos en pruebas" (lo elige el Product Owner). AJUSTE y ALCANCE: siempre "Lo pidió el cliente", lo pone el servicio (D-44).
- **Nombre de una cuenta:** `ck_usuarios_nombre` acepta 3 a 60 para todos (clientes, HU-05). Las cuentas que crea el administrador piden 5 a 60 (HU-20): lo valida el servicio; la base queda como última barrera (D-40).
- **CHECK y NULL:** en SQL una comparación con NULL no falla el CHECK. Por eso las reglas del tipo "si pasa X, el campo es obligatorio" usan `coalesce(…, false)` (`ck_rp_comentario`, `ck_cp_agregar`, `ck_cp_rechazo`).

## Cambios previstos (migraciones por hacer)

Decididos el 2026-11-19 (D-32, D-42). Cada uno va en una migración nueva en el paso indicado, y entonces se actualiza el DBML y `CatalogoErroresBaseDatos`.

| Paso | Decisión | Cambio en la base |
|---|---|---|
| P20 (hecho en V14) | D-42 · Resumen de la reunión de seguimiento: al llenarlo, la solicitud queda ATENDIDA | Tabla `resumenes_reunion` (`id`, `solicitud_id` uuid único → `solicitudes_reunion`, `resumen` varchar(1000) 30–1000, `que_pidio` varchar(600) 20–600, `siguiente_paso` varchar(20) con CHECK `NINGUNO`, `DENTRO_DEL_PLAN` o `CAMBIO_DE_PLAN`, `registrado_por` → `usuarios`, `created_at`), inmutable con `fn_bloquear_cambios`. Además `seq_codigo_solicitud` y `fn_siguiente_codigo_solicitud()` (S-0001), ya pendientes desde P02 |
| P21 (hecho en V15 y V16) | D-32 · El cambio de alcance se cotiza como un cambio de plan | `ALTER TYPE tipo_cambio_plan ADD VALUE 'AGREGAR_ALCANCE'`; en `cambios_plan`, `solicitud_cambio_id` (uuid único → `solicitudes_cambio`), `titulo_paso` varchar(80) y `explicacion_paso` varchar(400); CHECK: en AGREGAR_ALCANCE, solicitud, título 3–80 y explicación 20–400 obligatorios y sin fase, nombre de fase, pasos propuestos ni paso; en los demás tipos, `solicitud_cambio_id` NULL. `fn_validar_cambio_plan`: la solicitud es de tipo ALCANCE, del mismo proyecto y está POR_COTIZAR. Recorrido de la solicitud: POR_COTIZAR → COTIZADO (autorizado) → ACEPTADO / RECHAZADO (cliente) → RESUELTO (paso ALCANCE hecho). `solicitudes_cambio.costo` y `dias_adicionales` se llenan desde el cambio (valor adicional y días hasta la nueva entrega) |

## Conservación de datos (RNF-09, Ley 1581)

| Qué | Regla | Cómo |
|---|---|---|
| Proyectos, citas, cuestionarios, respuestas al plan y auditoría | Se conservan; un proyecto no se borra, se cancela | — |
| Enlaces de recuperación vencidos o usados | Se borran a diario | Tarea programada |
| Notificaciones leídas con más de 6 meses | Se borran | Tarea programada |
| Archivos adjuntos de proyectos cancelados o finalizados hace más de 12 meses | Se borra el archivo del volumen; el registro queda con `archivo_eliminado_at` | Tarea programada |
| Datos personales de un cliente que pide su supresión | El administrador los anonimiza (nombre, correo, celular y empresa); la cuenta queda inactiva con `anonimizado_at` y el historial se conserva | `POST /usuarios/{id}/anonimizar` |

## Datos semilla

`datos_iniciales.sql` trae roles (CLIENTE, PRODUCT_OWNER, ADMINISTRADOR; en pantalla el segundo se escribe "desarrollador (Product Owner)"), los 5 servicios del catálogo con su plantilla de fases y pasos, y el horario laboral. Los textos de la página principal vienen en V5. **No trae usuarios**: están en la migración repetible de desarrollo `prototipo/backend/src/main/resources/db/demo/R__datos_demo.sql` (solo perfil `dev`), con las cuentas del prototipo, desarrolladores, equipos, citas y los proyectos P-0031 y P-0035 (ver `prototipo/README.md`).
