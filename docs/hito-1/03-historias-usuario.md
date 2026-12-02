# Historias de usuario

Las mismas historias en formato Gherkin (un archivo `.feature` por módulo) están en [`gherkin/`](gherkin/); se generaron a partir de este documento, que sigue siendo la fuente de verdad.

Fuente: Parcial — CoreTech Solutions (sección 2). Cada historia trae camino feliz, validaciones y excepciones con el código HTTP esperado: úsalas como criterios de aceptación y como base de las pruebas.

## Índice

| HU | Nombre | Actor | Módulo | Prioridad |
|---|---|---|---|---|
| HU-01 | Agendar cita con la empresa | Cliente | Agendamiento | Alta |
| HU-02 | Crear proyecto desde una cita atendida y asignar equipo | Administrador | Proyectos | Alta |
| HU-03 | Registrar el trabajo hecho en la fase actual | Desarrollador (Product Owner) | Seguimiento | Alta |
| HU-04 | Consultar el estado de mi proyecto | Cliente | Seguimiento | Alta |
| HU-05 | Registrarme como cliente | Visitante | Acceso | Alta |
| HU-06 | Iniciar y cerrar sesión, y recuperar la contraseña | Todos los usuarios | Acceso | Alta |
| HU-07 | Explorar los servicios y la información de la empresa | Visitante | Sitio público | Media |
| HU-08 | Consultar y cancelar mis citas | Cliente | Agendamiento | Alta |
| HU-09 | Asignar equipo a una cita y administrar citas | Administrador | Administración de citas | Alta |
| HU-10 | Confirmar las citas y llenar el cuestionario de la reunión | Desarrollador (Product Owner) | Equipo | Alta |
| HU-11 | Aprobar una fase o pedir cambios | Cliente | Seguimiento | Alta |
| HU-12 | Registrar y terminar correcciones | Desarrollador (Product Owner) | Seguimiento | Alta |
| HU-13 | Entregar o cerrar una fase | Desarrollador (Product Owner) | Seguimiento | Alta |
| HU-14 | Enviar mensajes sobre un proyecto | Cliente / desarrollador (Product Owner) | Comunicación | Media |
| HU-15 | Solicitar una reunión de seguimiento | Cliente | Comunicación | Media |
| HU-16 | Programar o rechazar solicitudes de reunión | Desarrollador (Product Owner) / Administrador | Equipo | Media |
| HU-17 | Gestionar proyectos | Administrador | Proyectos | Media |
| HU-18 | Administrar los servicios del catálogo | Administrador | Administración del sitio | Media |
| HU-19 | Editar los textos de la página principal | Administrador | Administración del sitio | Baja |
| HU-20 | Gestionar las cuentas de usuario | Administrador | Seguridad | Alta |
| HU-21 | Configurar roles y permisos | Administrador | Seguridad | Media |
| HU-22 | Consultar la auditoría | Administrador | Seguridad | Media |
| HU-23 | Ver el dashboard del negocio | Administrador | Administración | Media |
| HU-24 | Recibir notificaciones | Todos los usuarios | Comunicación | Media |
| HU-25 | Registrar a los desarrolladores con su especialidad | Administrador | Especialidad | Alta |
| HU-26 | Armar los equipos de trabajo | Administrador | Especialidad | Alta |
| HU-27 | Mantener la plantilla de fases de cada servicio | Administrador | Planificación | Alta |
| HU-28 | Ajustar el plan de trabajo y la cotización | Desarrollador (Product Owner) / Administrador | Planificación | Alta |
| HU-29 | Aprobar el plan de trabajo y la cotización | Cliente | Planificación | Alta |
| HU-30 | Cambiar un plan aprobado | Desarrollador (Product Owner) / Administrador / Cliente | Planificación | Media |

---

## HU-01 — Agendar cita con la empresa

- **Actor:** Cliente · **Módulo:** Agendamiento · **Prioridad:** Alta
- **Historia:** Como cliente registrado, quiero agendar una cita eligiendo un servicio, una fecha y una hora en un calendario y describiendo lo que necesito, para reunirme con CoreTech y presentar los requerimientos de mi proyecto.
- **RF:** RF-07, RF-08, RF-39 · **RN:** RN-01, RN-02, RN-03, RN-23
- **Pantallas del prototipo:** Cliente · Agendar · 1. Servicio · Cliente · Agendar · 2. Fecha y detalles · Cliente · Agendar · 3. Confirmación · Cliente · Cita registrada

**Camino feliz**

1. El cliente pulsa "Agendar cita" desde su inicio o desde un servicio del catálogo.
2. Elige el servicio (paso 1 de 3).
3. Indica el país donde vive (y la zona horaria si el país tiene varias); el sistema muestra el calendario del mes en su hora local y el cliente puede avanzar al mes siguiente.
4. Elige el día; el sistema muestra las horas libres de ese día en su hora y, si vive fuera de Colombia, el equivalente en hora de Colombia.
5. Elige la hora y la modalidad (presencial o virtual) y escribe la descripción de su necesidad (paso 2 de 3).
6. Revisa el resumen y confirma (paso 3 de 3). Al final de la confirmación ve un aviso informativo: para agendar la cita deberá pagarla antes (el pago todavía no se hace en el portal; la pasarela de pagos es alcance futuro).
7. El sistema crea la cita en estado Pendiente con un código (C-NNNN), guarda el instante con el país y la zona del cliente, bloquea la franja, envía un correo de confirmación y muestra la pantalla "Cita registrada".

**Validaciones**

| Campo | Regla |
|---|---|
| Servicio | Obligatorio; un servicio visible del catálogo (radio). |
| País donde vive | Obligatorio; de la lista; por defecto Colombia. |
| Zona horaria | Obligatoria solo si el país tiene varias (Estados Unidos, México, Brasil, Canadá, España, Australia); zona IANA de la lista. |
| Fecha | Obligatoria; formato AAAA-MM-DD; día con horas libres en la zona del cliente; en Colombia, día hábil no festivo entre +24 h y +30 días (RN-01). |
| Hora | Obligatoria; franja de 1 h que en Colombia inicia entre 08:00–11:00 o 14:00–17:00; se guarda como instante junto con la zona horaria del cliente y se muestra en su hora local y en la de Colombia; ≥ ahora + 24 h. |
| Modalidad | Obligatoria; PRESENCIAL o VIRTUAL. |
| Descripción de la necesidad | Obligatoria; texto de 20 a 500 caracteres; se eliminan espacios al inicio y al final. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| La franja fue tomada por otro cliente mientras confirmaba. | HTTP 409: "La hora que elegiste ya no está disponible, elige otra". Vuelve al paso 2 conservando servicio y descripción. |
| La fecha está a menos de 24 h, a más de 30 días, en fin de semana o festivo. | HTTP 422: "Las citas se agendan de lunes a viernes, con mínimo 24 horas y máximo 30 días de anticipación". |
| El cliente ya tiene una cita a esa misma hora. | La hora aparece marcada "Ya tienes una cita"; si se fuerza por la API, HTTP 409 con ese mismo mensaje. |
| Descripción con menos de 20 caracteres. | No envía el formulario: "Cuéntanos un poco más (mínimo 20 caracteres)". |
| Cambia el país o la zona después de elegir día y hora. | Se borran el día y la hora elegidos y el calendario se vuelve a mostrar en la nueva zona. |
| En su zona, la hora cae en otro día (por ejemplo, Australia). | La hora aparece en el día local correcto y se indica el día y la hora de Colombia. |
| El servicio fue ocultado antes de confirmar. | HTTP 404: "Este servicio ya no está disponible" y regresa al paso 1. |
| Falla el envío del correo. | La cita se guarda igual; el correo queda en la cola de reintentos (RNF-13). |

---

## HU-02 — Crear proyecto desde una cita atendida y asignar equipo

- **Actor:** Administrador · **Módulo:** Proyectos · **Prioridad:** Alta
- **Historia:** Como administrador, quiero convertir una cita atendida en un proyecto y asignarle un equipo, para que el desarrollador (Product Owner) empiece a trabajar y el cliente pueda seguir el avance.
- **RF:** RF-16, RF-17, RF-20 · **RN:** RN-04, RN-05, RN-06, RN-24, RN-27
- **Pantallas del prototipo:** Administrador · Crear proyecto · Administrador · Citas

**Camino feliz**

1. El administrador abre "Crear proyecto" (o "Crear proyecto" desde una cita Atendida).
2. Elige la cita atendida; el sistema carga cliente, servicio y el cuestionario del desarrollador (Product Owner): resumen, urgencia, presupuesto, entrega deseada e idioma.
3. Escribe nombre y alcance, y define fecha de inicio y fecha estimada de entrega.
4. Elige el equipo; el sistema muestra los proyectos activos de cada equipo y deshabilita los que tienen 3.
5. Confirma; el sistema crea el proyecto (código P-NNNN) en estado Activo, 0 %, con su plan de trabajo en borrador copiado de la plantilla de fases del servicio (RN-27). El trabajo empieza cuando el cliente aprueba el plan (HU-28, HU-29).
6. Se notifica al cliente y al desarrollador (Product Owner) y se registra en auditoría.

**Validaciones**

| Campo | Regla |
|---|---|
| Cita | Obligatoria; estado ATENDIDA y sin proyecto asociado. |
| Nombre | Obligatorio; 5 a 60 caracteres. |
| Alcance | Obligatorio; 20 a 600 caracteres. |
| Fecha de inicio | Obligatoria; fecha ≥ hoy. |
| Fecha estimada de entrega | Obligatoria; fecha ≥ inicio + 14 días. Es una fecha inicial: la definitiva es la que el desarrollador (Product Owner) registra en la cotización (HU-28). |
| Equipo | Obligatorio; equipo activo con menos de 3 proyectos activos (radio). |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| El servicio de la cita no tiene una plantilla de fases válida (RN-28). | HTTP 422: "Completa la plantilla de fases de este servicio antes de crear el proyecto". |
| La cita ya tiene un proyecto. | HTTP 409: "Esta cita ya se convirtió en el proyecto P-…". No se crea otro. |
| La cita no está Atendida. | HTTP 409: "Solo una cita atendida puede convertirse en proyecto". |
| El equipo llegó a 3 proyectos activos (incluso por una asignación simultánea). | HTTP 409: "El equipo ya tiene 3 proyectos activos, elige otro". La transacción se revierte. |
| Entrega antes de inicio + 14 días. | "La entrega debe ser al menos 2 semanas después del inicio". |

---

## HU-03 — Registrar el trabajo hecho en la fase actual

- **Actor:** Desarrollador (Product Owner) · **Módulo:** Seguimiento · **Prioridad:** Alta
- **Historia:** Como Desarrollador (Product Owner) del equipo asignado, quiero marcar como hechos los pasos de la fase actual con una nota sencilla para el cliente, para que el cliente vea qué se ha hecho sin necesidad de reuniones.
- **RF:** RF-25, RF-26 · **RN:** RN-07, RN-08, RN-09
- **Pantallas del prototipo:** Equipo · Mis proyectos (inicio) · Equipo · Registrar trabajo

**Camino feliz**

1. El desarrollador (Product Owner) abre "Registrar trabajo" del proyecto.
2. Elige el tipo "Paso hecho" y el paso pendiente de la fase actual.
3. Escribe una nota en lenguaje sencillo y adjunta archivos opcionales (por ejemplo bocetos).
4. Confirma; el paso queda Hecho con fecha y autor y aparece con su marca de verificación en la vista del cliente.
5. El cliente recibe una notificación; si todos los pasos están hechos, se habilita entregar o cerrar la fase (HU-13).

**Validaciones**

| Campo | Regla |
|---|---|
| Tipo | Obligatorio; PASO o CORRECCION. |
| Paso | Obligatorio; paso pendiente o en curso de la fase actual. |
| Nota para el cliente | Obligatoria; 20 a 400 caracteres. |
| Adjuntos | Opcionales; PNG, JPG, SVG o PDF; máximo 5 archivos de 5 MB. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| El usuario no es el desarrollador (Product Owner) del equipo asignado. | HTTP 403: "Solo el desarrollador (Product Owner) del equipo puede registrar trabajo en este proyecto"; queda en auditoría. |
| El paso pertenece a otra fase o ya está hecho. | HTTP 409: "Este paso ya está registrado o no es de la fase actual". |
| El proyecto está pausado, finalizado o cancelado. | HTTP 409: "El proyecto no admite registros en su estado actual". |
| Datos desactualizados (la acción era posible al abrir la pantalla, pero otra pestaña se adelantó y ya registró el paso). | HTTP 409: "El proyecto cambió, recarga para ver lo último"; la pantalla recarga el proyecto. Si el paso ya estaba hecho o era de otra fase al leerlo, se usa el mensaje de la fila anterior. |

---

## HU-04 — Consultar el estado de mi proyecto

- **Actor:** Cliente · **Módulo:** Seguimiento · **Prioridad:** Alta
- **Historia:** Como cliente, quiero ver el avance de mi proyecto por fases y lo que se hizo en cada una, explicado de forma sencilla, para saber en qué va sin conocimientos técnicos.
- **RF:** RF-30 · **RN:** RN-08, RN-10
- **Pantallas del prototipo:** Cliente · Mis proyectos (inicio) · Cliente · Detalle del proyecto · Cliente · Proyecto no encontrado

**Camino feliz**

1. El cliente abre "Mis proyectos" y ve cada proyecto con su porcentaje y su fase actual (o "Plan por aprobar" si aún no aprueba el plan).
2. Entra al detalle y ve la línea de tiempo de las fases de su plan con su estado y el porcentaje que vale cada una (RN-08).
3. Despliega una fase y ve sus pasos con su marca de verificación, fecha, nota y bocetos.
4. Consulta el equipo, el desarrollador (Product Owner) y los datos del proyecto.

**Validaciones**

| Campo | Regla |
|---|---|
| Identificador del proyecto | Obligatorio en la URL; código P-NNNN existente. |
| Propiedad | proyectos.cliente_id debe ser el usuario de la sesión. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| El proyecto pertenece a otro cliente. | HTTP 404 "Proyecto no encontrado" (no revela que existe); queda en auditoría. |
| Sesión vencida. | Redirige al login y vuelve al proyecto tras ingresar. |
| El cliente no tiene proyectos. | Muestra un estado vacío con el botón "Agendar cita". |

---

## HU-05 — Registrarme como cliente

- **Actor:** Visitante · **Módulo:** Acceso · **Prioridad:** Alta
- **Historia:** Como visitante, quiero crear mi cuenta de cliente, para agendar citas y seguir mis proyectos.
- **RF:** RF-01 · **RN:** RN-18, RN-22
- **Pantallas del prototipo:** Crear cuenta · Avisos legales

**Camino feliz**

1. El visitante abre "Crear cuenta".
2. Diligencia nombre, correo, celular, empresa (opcional), contraseña y confirmación.
3. Acepta la política de tratamiento de datos.
4. El sistema crea la cuenta con rol Cliente, guarda la fecha de aceptación y lo lleva a agendar su cita (`/cliente/agendar`, con el servicio elegido si venía de una tarjeta del catálogo).
5. El sistema le da la bienvenida en la campana y por correo, a la dirección con la que se registró: «Te damos la bienvenida a CoreTech Solutions» (D-52).

**Validaciones**

| Campo | Regla |
|---|---|
| Nombre completo | Obligatorio; 3 a 60 caracteres; solo letras y espacios. |
| Correo | Obligatorio; formato de correo; máximo 120; único. |
| Celular | Obligatorio; 10 dígitos que empiezan por 3 (3XXXXXXXXX). |
| Empresa | Opcional; máximo 80 caracteres. |
| Contraseña | Obligatoria; mínimo 8, con mayúscula, número y símbolo. |
| Confirmar contraseña | Obligatoria; igual a la contraseña. |
| Política de datos | Casilla obligatoria. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Correo ya registrado. | HTTP 409: "Ya existe una cuenta con este correo" (campo `email`); la pantalla agrega debajo el enlace "¿Quieres iniciar sesión?" (D-38). |
| Contraseñas distintas. | "Las contraseñas no coinciden". |
| No acepta la política. | No envía el formulario: "Debes aceptar la política de datos para crear la cuenta." (texto del prototipo, D-47). |

---

## HU-06 — Iniciar y cerrar sesión, y recuperar la contraseña

- **Actor:** Todos los usuarios · **Módulo:** Acceso · **Prioridad:** Alta
- **Historia:** Como usuario registrado, quiero ingresar con mi correo y mi contraseña, salir cuando termine y recuperar la contraseña si la olvido, para usar mi panel de forma segura.
- **RF:** RF-02, RF-03, RF-04, RF-05 · **RN:** RN-18, RN-22
- **Pantallas del prototipo:** Iniciar sesión

**Camino feliz**

1. El usuario escribe su correo y su contraseña y pulsa "Ingresar".
2. El sistema valida los datos y lo lleva al inicio de su rol.
   (RF-50, D-50) El cliente también puede pulsar «Continuar con Google» o «Continuar con Microsoft»: si ya tiene cuenta con ese correo, entra a ella; si es nuevo, completa su celular, su empresa y la política en «Completa tu registro» y recibe la bienvenida.
3. Si su cuenta la creó el administrador (es administrador o desarrollador con rol de Product Owner), en el primer ingreso usa la contraseña temporal que recibió por correo y el sistema lo lleva a la pantalla "Cambiar contraseña": escribe la contraseña actual (la temporal), la nueva y su confirmación, y pulsa "Cambiar contraseña" antes de continuar.
4. Para salir, pulsa "Cerrar sesión" en su panel; el sistema termina la sesión y vuelve a la página de inicio de sesión.
5. Si olvidó la contraseña, pulsa "¿Olvidaste tu contraseña?", escribe su correo, recibe un enlace válido por 30 minutos y define una nueva contraseña.

**Validaciones**

| Campo | Regla |
|---|---|
| Correo | Obligatorio; formato de correo. |
| Contraseña | Obligatoria; mínimo 8 caracteres. |
| Recordarme | Opcional; casilla (la sesión dura 30 días en lugar de 8 horas). |
| Contraseña actual (primer ingreso) | Obligatoria; debe coincidir con la contraseña temporal recibida por correo. |
| Nueva contraseña (primer ingreso o recuperación) | Obligatoria; política de RN-22, distinta de la temporal y confirmada en un segundo campo. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Credenciales incorrectas. | HTTP 401: "Correo o contraseña incorrectos" (sin decir cuál falló). |
| 5 intentos fallidos. | HTTP 423: "Cuenta bloqueada 15 minutos por seguridad" (RNF-10). |
| Cuenta desactivada. | HTTP 403: "Tu cuenta está desactivada, contacta al administrador". |
| Con la contraseña temporal intenta ir a otra pantalla sin cambiarla. | El sistema lo devuelve a "Cambiar contraseña" hasta que la cambie. |
| La contraseña actual no coincide con la temporal. | HTTP 422: "La contraseña actual no es correcta". |
| Enlace de recuperación vencido o ya usado. | "Este enlace ya no es válido, solicita uno nuevo". |
| Correo no registrado en recuperación. | Mismo mensaje genérico: "Si el correo existe, te enviamos un enlace". |

---

## HU-07 — Explorar los servicios y la información de la empresa

- **Actor:** Visitante · **Módulo:** Sitio público · **Prioridad:** Media
- **Historia:** Como visitante, quiero conocer los servicios, el proceso de trabajo y los datos de contacto, para decidir si agendo una cita.
- **RF:** RF-06 · **RN:** RN-21
- **Pantallas del prototipo:** Página principal · Avisos legales

**Camino feliz**

1. El visitante abre la página principal.
2. Ve la portada, los servicios visibles en orden, el proceso de trabajo, la misión, visión y contacto.
3. Pulsa "Agendar" en un servicio; si no tiene sesión, va al login y luego al agendamiento con ese servicio elegido.

**Validaciones**

| Campo | Regla |
|---|---|
| Servicio solicitado | Slug existente y visible. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| No hay servicios visibles. | Muestra "Pronto publicaremos nuestros servicios" y el contacto. |
| Imagen de servicio no disponible. | Muestra una imagen genérica con el texto alternativo. |

---

## HU-08 — Consultar y cancelar mis citas

- **Actor:** Cliente · **Módulo:** Agendamiento · **Prioridad:** Alta
- **Historia:** Como cliente, quiero ver mis citas y cancelar las que siguen pendientes, para liberar el horario si ya no puedo asistir.
- **RF:** RF-09, RF-10 · **RN:** RN-03, RN-11
- **Pantallas del prototipo:** Cliente · Mis citas

**Camino feliz**

1. El cliente abre "Mis citas" y filtra por próximas, atendidas o canceladas.
2. En una cita Pendiente pulsa "Cancelar" y confirma en el diálogo.
3. La cita pasa a Cancelada, la franja queda libre y se envía correo.

**Validaciones**

| Campo | Regla |
|---|---|
| Cita | Obligatoria; del cliente en sesión y en estado PENDIENTE. |
| Motivo | Opcional; si lo escribe, de 15 a 300 caracteres. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| La cita ya fue confirmada. | El botón no aparece; por API HTTP 409: "Esta cita ya fue confirmada, escríbenos para reprogramarla". |
| La cita es de otro cliente. | HTTP 404. |

---

## HU-09 — Asignar equipo a una cita y administrar citas

- **Actor:** Administrador · **Módulo:** Administración de citas · **Prioridad:** Alta
- **Historia:** Como administrador, quiero asignar o reasignar el equipo que atenderá cada cita y cancelarla si es necesario, para repartir la carga entre los equipos.
- **RF:** RF-11, RF-12, RF-13 · **RN:** RN-02, RN-05, RN-11, RN-23
- **Pantallas del prototipo:** Administrador · Citas

**Camino feliz**

1. El administrador abre "Citas", filtra las pendientes sin equipo; para clientes en el exterior ve su país y la hora local junto a la de Colombia.
2. Pulsa "Asignar equipo", elige el equipo (ve su carga) y escribe una nota opcional.
3. Confirma; el desarrollador (Product Owner) recibe la cita en su bandeja.
4. Para cancelar, escribe el motivo; el cliente recibe correo.
5. En las citas atendidas abre "Ver cuestionario" para leer lo que registró el desarrollador (Product Owner).

**Validaciones**

| Campo | Regla |
|---|---|
| Equipo | Obligatorio; equipo activo (radio). |
| Nota para el desarrollador (Product Owner) | Opcional; máximo 300 caracteres. |
| Motivo de cancelación | Obligatorio al cancelar; 15 a 300 caracteres. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| La cita ya está atendida o cancelada. | HTTP 409: "Esta cita ya no se puede modificar". |
| Equipo desactivado. | No aparece en la lista; por API HTTP 422. |

---

## HU-10 — Confirmar las citas y llenar el cuestionario de la reunión

- **Actor:** Desarrollador (Product Owner) · **Módulo:** Equipo · **Prioridad:** Alta
- **Historia:** Como Desarrollador (Product Owner), quiero confirmar las citas que me asignan y, después de la reunión, registrar un cuestionario sobre la cita y el cliente, para que el administrador y mi equipo tengan la información para crear el proyecto.
- **RF:** RF-13, RF-14, RF-15, RF-16 · **RN:** RN-12, RN-23, RN-24
- **Pantallas del prototipo:** Equipo · Citas y reuniones

**Camino feliz**

1. El desarrollador (Product Owner) abre "Citas y reuniones"; cada cita muestra la hora de Colombia y, si el cliente vive fuera, su país y hora local.
2. En una cita Pendiente pulsa "Confirmar"; si es virtual, pega el enlace de la reunión.
3. La cita pasa a Confirmada y el cliente recibe el enlace por correo.
4. Pasada la reunión, pulsa "Llenar cuestionario" y registra resumen, descripción del cliente, presupuesto aproximado, idioma, urgencia y, si la dio, la fecha deseada.
5. Al enviarlo, la cita queda Atendida y el cuestionario queda visible para el administrador y el desarrollador (Product Owner) del equipo.

**Validaciones**

| Campo | Regla |
|---|---|
| Enlace de reunión | Obligatorio si es VIRTUAL; URL http(s) válida; máximo 255. |
| Nota para el cliente | Opcional; máximo 300 caracteres. |
| Resumen de la reunión | Obligatorio; 30 a 1000 caracteres. |
| Descripción del cliente | Obligatoria; 30 a 600 caracteres. |
| Presupuesto aproximado | Obligatorio; lista: menos de $5 M, $5–15 M, $15–30 M, más de $30 M o aún no lo define (COP). |
| Fecha deseada de entrega | Opcional; texto de máximo 60 caracteres, como la dijo el cliente. |
| Idioma preferido | Obligatorio; Español, Inglés, Portugués u Otro. |
| Nivel de urgencia | Obligatorio; Baja, Media o Alta (radio). |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Cita virtual sin enlace. | "Las citas virtuales necesitan el enlace de la reunión". |
| Cuestionario incompleto. | No se envía: "Completa el cuestionario: faltan datos" y se marcan los campos. |
| Cuestionario antes de la hora de la cita. | HTTP 409: "La cita aún no ha ocurrido". |
| La cita ya tiene cuestionario. | HTTP 409: "Esta cita ya tiene su cuestionario"; solo se puede consultar. |
| La cita no es de su equipo. | HTTP 403. |

---

## HU-11 — Aprobar una fase o pedir cambios

- **Actor:** Cliente · **Módulo:** Seguimiento · **Prioridad:** Alta
- **Historia:** Como cliente, quiero aprobar una fase entregada o pedir cambios, para asegurar que el proyecto responde a lo que necesito.
- **RF:** RF-31, RF-32, RF-33 · **RN:** RN-08, RN-17
- **Pantallas del prototipo:** Cliente · Proyecto por aprobar

**Camino feliz**

1. El cliente recibe el aviso "Tienes una fase por revisar" con el plazo de 3 días hábiles.
2. Revisa lo hecho en la fase.
3. Pulsa "Aprobar fase": el proyecto suma el porcentaje de la fase y empieza la siguiente.
4. O pulsa "Pedir cambios", elige "Ajuste" o "Algo nuevo" y describe el cambio.
5. Un ajuste usa 1 de las 2 rondas: la fase vuelve a "En curso" con un paso de tipo ajuste y el cliente ve "Ajuste 1 de 2"; algo nuevo crea un cambio de alcance por cotizar y la fase se puede aprobar.
6. El cambio de alcance se cotiza con un cambio de plan AGREGAR_ALCANCE (HU-30, D-32): el desarrollador (Product Owner) registra el costo, los días que agrega a la entrega y el paso que se hará; el administrador lo autoriza y se lo envía al cliente, que lo acepta o no. Si lo acepta, el costo se suma al valor total del proyecto y el trabajo aparece como un paso de alcance en la fase en curso.

**Validaciones**

| Campo | Regla |
|---|---|
| Tipo de cambio | Obligatorio al pedir cambios; AJUSTE o ALCANCE. |
| Descripción del cambio | Obligatoria; 20 a 800 caracteres. |
| Fase | Debe estar EN_REVISION y ser una fase que el plan marca para aprobación del cliente. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Se agotaron las 2 rondas de ajuste. | La opción "Ajuste" se deshabilita: "Ya usaste las 2 rondas; un nuevo cambio se cotiza". |
| Vence el plazo sin respuesta. | Recordatorio a los 2 días hábiles; al vencer, la fase se aprueba automáticamente y se registra como tal. |
| La fase no está en revisión. | HTTP 409: "Esta fase no está esperando tu aprobación". |
| Datos desactualizados (la fase estaba en revisión al abrir la pantalla, pero otra acción la cambió antes de responder). | HTTP 409: "El proyecto cambió, recarga para ver lo último"; la pantalla cierra el diálogo y recarga el proyecto. |

---

## HU-12 — Registrar y terminar correcciones

- **Actor:** Desarrollador (Product Owner) · **Módulo:** Seguimiento · **Prioridad:** Alta
- **Historia:** Como Desarrollador (Product Owner), quiero registrar una corrección sobre una fase, incluso ya aprobada, y marcarla corregida, para mostrar al cliente con transparencia lo que se está arreglando.
- **RF:** RF-27, RF-28 · **RN:** RN-07, RN-16
- **Pantallas del prototipo:** Equipo · Registrar trabajo

**Camino feliz**

1. En "Registrar trabajo" elige el tipo "Corrección".
2. Elige la fase afectada, el origen y escribe título y explicación.
3. Se crea un paso de corrección; si la fase estaba aprobada pasa a "En corrección" y deja de sumar su porcentaje. Con el proyecto En garantía, la fase sigue aprobada y el avance sigue en 100 %: el cliente ve la corrección abierta dentro de la fase (RN-16).
4. Al terminar, pulsa "Marcar corregida" y escribe lo que se resolvió; la fase vuelve a sumar su porcentaje (en garantía, la corrección solo queda terminada).

**Validaciones**

| Campo | Regla |
|---|---|
| Fase | Obligatoria; fase actual o aprobada del proyecto. |
| Origen | Obligatorio; "Lo pidió el cliente", "La encontramos al construir" o "La encontramos en pruebas". |
| Título | Obligatorio; 3 a 80 caracteres. |
| Explicación | Obligatoria; 20 a 400 caracteres. |
| Qué se resolvió | Obligatorio al terminar; 20 a 500 caracteres. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Fase pendiente (aún no empieza). | HTTP 409: "Solo se corrigen fases en curso o aprobadas". |
| Corrección ya terminada. | HTTP 409. |
| Datos desactualizados (otra pestaña terminó la corrección antes). | HTTP 409: "El proyecto cambió, recarga para ver lo último" (misma regla que HU-03). |

---

## HU-13 — Entregar o cerrar una fase

- **Actor:** Desarrollador (Product Owner) · **Módulo:** Seguimiento · **Prioridad:** Alta
- **Historia:** Como Desarrollador (Product Owner), quiero entregar al cliente las fases que él aprueba y cerrar las que cierra el equipo, para avanzar el proyecto hasta el 100 %.
- **RF:** RF-29, RF-34 · **RN:** RN-08, RN-13, RN-16, RN-17, RN-31
- **Pantallas del prototipo:** Equipo · Registrar trabajo · Equipo · Fase entregada

**Camino feliz**

1. Con todos los pasos hechos, aparece "Entregar al cliente" (fases que aprueba el cliente) o "Cerrar fase" (las demás).
2. Al entregar, la fase queda En revisión con plazo de 3 días hábiles y se avisa al cliente.
3. Al cerrar, la fase suma su porcentaje y empieza la siguiente.
4. Al completar la última fase, el proyecto llega al 100 % y queda En garantía 30 días (solo correcciones); al terminar la garantía queda Finalizado (RN-31). Si al cumplirse los 30 días quedan correcciones abiertas, sigue En garantía hasta que se termine la última y entonces queda Finalizado.

**Validaciones**

| Campo | Regla |
|---|---|
| Pasos | Todos los pasos de la fase en estado HECHO (los quitados con un cambio de plan no cuentan). |
| Correcciones | Ninguna corrección abierta en esa fase (las de otras fases no bloquean, RN-16). |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Quedan pasos pendientes. | El botón está deshabilitado: "Faltan N pasos por terminar". |
| La fase tiene correcciones abiertas. | HTTP 409: "Termina las correcciones antes de entregar". |
| Se intenta registrar un paso nuevo en un proyecto en garantía. | HTTP 409: "En garantía solo se registran correcciones". |
| Se intenta registrar una corrección nueva con los 30 días de garantía ya cumplidos (el proyecto sigue En garantía solo por correcciones abiertas). | HTTP 409: "La garantía ya terminó; solo se terminan las correcciones abiertas". |
| Datos desactualizados (la fase estaba en curso al abrir la pantalla, pero otra acción la cambió antes de entregarla o cerrarla). | HTTP 409: "El proyecto cambió, recarga para ver lo último"; la pantalla recarga el proyecto. |

---

## HU-14 — Enviar mensajes sobre un proyecto

- **Actor:** Cliente / desarrollador (Product Owner) · **Módulo:** Comunicación · **Prioridad:** Media
- **Historia:** Como cliente, quiero enviar un mensaje al desarrollador (Product Owner) desde mi proyecto, para resolver dudas sin agendar una reunión.
- **RF:** RF-35 · **RN:** RN-07, RN-14
- **Pantallas del prototipo:** Cliente · Detalle del proyecto

**Camino feliz**

1. El cliente pulsa "Enviar mensaje" en el detalle del proyecto.
2. Escribe tema y mensaje y envía.
3. El desarrollador (Product Owner) recibe la notificación y responde en el mismo hilo.
4. Durante los 5 minutos siguientes a enviarlo, el autor puede editar su mensaje; queda marcado "Editado" y el texto anterior queda en la auditoría. Los mensajes no se borran.

**Validaciones**

| Campo | Regla |
|---|---|
| Tema | Obligatorio cuando escribe el cliente, de la lista: Pregunta sobre el avance, Idea o cambio para el proyecto, Envío de información, Reportar un problema, Otro. El desarrollador (Product Owner) responde en el mismo hilo, sin tema (D-41). |
| Mensaje | Obligatorio; 10 a 1000 caracteres. |
| Edición | Solo el autor y solo durante 5 minutos desde el envío. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Proyecto pausado, finalizado o cancelado (solo se escribe con el proyecto activo o en garantía, RN-14). | El botón se oculta y el hilo queda en solo lectura; por API HTTP 409: "Este proyecto no recibe mensajes en su estado actual". |
| Edita después de 5 minutos. | La opción "Editar" desaparece; por API HTTP 409: "Ya no puedes editar este mensaje". |
| Edita un mensaje de otra persona. | HTTP 403. |
| No es el dueño del proyecto. | HTTP 404. |

---

## HU-15 — Solicitar una reunión de seguimiento

- **Actor:** Cliente · **Módulo:** Comunicación · **Prioridad:** Media
- **Historia:** Como cliente, quiero pedir una reunión proponiendo uno o dos horarios, para hablar con el equipo cuando lo necesite.
- **RF:** RF-36 · **RN:** RN-01, RN-14, RN-15
- **Pantallas del prototipo:** Cliente · Detalle del proyecto

**Camino feliz**

1. Desde el proyecto pulsa "Solicitar reunión".
2. Elige el motivo, explica la razón, la modalidad y una o dos opciones de día y hora.
3. Envía; la solicitud queda Pendiente, asociada automáticamente a la fase en curso del proyecto, y el desarrollador (Product Owner) recibe el aviso.

**Validaciones**

| Campo | Regla |
|---|---|
| Motivo | Obligatorio; lista: Revisar el avance, Cambio en los requerimientos, Duda técnica, Reportar un error, Otro. |
| Razón | Obligatoria; 20 a 500 caracteres. |
| Modalidad | Obligatoria; PRESENCIAL o VIRTUAL. |
| Opción 1 (día y hora) | Obligatoria; día hábil futuro; hora de inicio 8–11 o 14–17 (hora de Colombia, RN-01). |
| Opción 2 | Opcional; mismas reglas y distinta de la opción 1. |
| Proyecto | Activo y con el plan aprobado (RN-14). La fase no la elige el cliente: el sistema guarda la fase en curso. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Ya hay una solicitud pendiente. | HTTP 409: "Ya tienes una solicitud de reunión en espera para este proyecto". |
| El plan aún no está aprobado. | El botón no aparece; por API HTTP 409: "Podrás pedir reuniones de seguimiento cuando apruebes el plan de trabajo". |
| Opciones iguales. | "Las dos opciones deben ser distintas". |

---

## HU-16 — Programar o rechazar solicitudes de reunión

- **Actor:** Desarrollador (Product Owner) / Administrador · **Módulo:** Equipo · **Prioridad:** Media
- **Historia:** Como Desarrollador (Product Owner), quiero programar una solicitud eligiendo uno de los horarios propuestos o rechazarla, para atender a tiempo al cliente.
- **RF:** RF-37, RF-38 · **RN:** RN-12, RN-15
- **Pantallas del prototipo:** Equipo · Citas y reuniones · Administrador · Solicitudes de reunión

**Camino feliz**

1. Abre la solicitud pendiente.
2. Elige una de las opciones y, si es virtual, el enlace.
3. La solicitud queda Programada y el cliente recibe correo.
4. O pulsa "Rechazar" y escribe el motivo.
5. El administrador ve todas las solicitudes en "Solicitudes de reunión" y también puede programarlas, rechazarlas o cancelarlas.
6. Después de la reunión, el desarrollador (Product Owner) llena el resumen: qué se habló, qué pidió el cliente y el siguiente paso. Al enviarlo, la solicitud queda Atendida y el resumen no se edita; lo ven el administrador y el cliente (D-42).

**Validaciones**

| Campo | Regla |
|---|---|
| Horario | Obligatorio; una de las opciones propuestas (radio). |
| Enlace | Obligatorio si es virtual; URL http(s). |
| Motivo de rechazo | Obligatorio al rechazar; 15 a 300 caracteres. |
| Resumen de la reunión | Obligatorio al cerrarla; 30 a 1000 caracteres. |
| Qué pidió el cliente | Obligatorio al cerrarla; 20 a 600 caracteres. |
| Siguiente paso | Obligatorio al cerrarla; lista: "Nada, solo información", "Lo hacemos dentro del plan", "Proponer un cambio de plan". |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| La opción ya pasó o choca con otra cita. | HTTP 409: "Ese horario ya no está disponible, propón otro o rechaza". |
| Resumen antes de la hora programada. | HTTP 409: "La reunión aún no ha ocurrido". |
| La reunión ya tiene su resumen o no está programada. | HTTP 409: "Esta reunión ya no se puede cerrar". |

---

## HU-17 — Gestionar proyectos

- **Actor:** Administrador · **Módulo:** Proyectos · **Prioridad:** Media
- **Historia:** Como administrador, quiero editar, reasignar, pausar, reanudar o cancelar proyectos, para mantener al día la cartera de proyectos.
- **RF:** RF-18 · **RN:** RN-05, RN-13, RN-29
- **Pantallas del prototipo:** Administrador · Proyectos

**Camino feliz**

1. Abre "Proyectos" y filtra por estado (activos, en riesgo —entrega vencida o a 5 días hábiles o menos con avance menor al 80 %, 7 días hábiles sin pasos registrados o plan enviado sin respuesta por más de 3 días hábiles—, plan por aprobar, pausados, en garantía, finalizados, cancelados) o por equipo.
2. Elige la acción en el proyecto.
3. Para pausar o cancelar escribe el motivo.
4. El sistema guarda, notifica al cliente y al equipo y registra en auditoría.

**Validaciones**

| Campo | Regla |
|---|---|
| Nombre / alcance / fechas / equipo | Mismas reglas de HU-02. La fecha de entrega depende del estado del plan (D-33): en borrador o con ajustes pedidos cambia de una vez; con el plan enviado no se cambia (HTTP 409 "El plan está enviado al cliente; espera su respuesta para cambiar la entrega"); con el plan aprobado se crea un cambio CAMBIAR_FECHA ya autorizado, con motivo de 20 a 500 caracteres, que el cliente acepta o no (HU-30). |
| Motivo | Obligatorio al pausar o cancelar; 10 a 300 caracteres. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Reasignar a un equipo con 3 activos. | HTTP 409: "El equipo ya tiene 3 proyectos activos". |
| Reanudar un proyecto cuya propuesta venció o fue rechazada. | El administrador elige el equipo (el mismo u otro con cupo); el proyecto vuelve a Activo, el plan vuelve a Borrador y el desarrollador (Product Owner) lo revisa y lo reenvía (RN-29). |
| Propuesta vencida o rechazada hace 30 días calendario sin respuesta del cliente. | El sistema avisa al administrador para que cancele el proyecto con su motivo; el proyecto no se borra (RN-29). |
| Proyecto finalizado. | Solo lectura: HTTP 409. |

---

## HU-18 — Administrar los servicios del catálogo

- **Actor:** Administrador · **Módulo:** Administración del sitio · **Prioridad:** Media
- **Historia:** Como administrador, quiero crear, editar con vista previa, ordenar y ocultar servicios, para mantener actualizado lo que ofrecemos.
- **RF:** RF-44 · **RN:** RN-21
- **Pantallas del prototipo:** Administrador · Servicios

**Camino feliz**

1. Abre "Servicios", pulsa "Nuevo" o "Editar".
2. Completa nombre, descripción, imagen y texto alternativo, y ve la vista previa.
3. Guarda y ordena con las flechas; marca o desmarca "Visible".

**Validaciones**

| Campo | Regla |
|---|---|
| Nombre | Obligatorio; 4 a 40 caracteres; único. |
| Descripción corta | Obligatoria; 20 a 90 caracteres. |
| Imagen | Obligatoria: una de la galería o una propia en WebP, PNG o JPG de máximo 2 MB (se reconoce por su contenido; decisión del 2026-11-19, P08). |
| Texto alternativo | Obligatorio; 10 a 120 caracteres. |
| Visible | Booleano; por defecto verdadero. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Nombre repetido. | HTTP 409: "Ya existe un servicio con ese nombre". |
| Eliminar un servicio con citas o proyectos. | HTTP 409: "Este servicio tiene citas o proyectos; puedes ocultarlo". |

---

## HU-19 — Editar los textos de la página principal

- **Actor:** Administrador · **Módulo:** Administración del sitio · **Prioridad:** Baja
- **Historia:** Como administrador, quiero editar los textos de portada, proceso, misión, visión y contacto con vista previa, para actualizar el sitio sin programar.
- **RF:** RF-45 · **RN:** RN-20
- **Pantallas del prototipo:** Administrador · Contenido del sitio

**Camino feliz**

1. Abre "Contenido del sitio" y elige la sección.
2. Edita los campos y revisa la vista previa.
3. Publica; el sitio se actualiza y queda en auditoría.

**Validaciones**

| Campo | Regla |
|---|---|
| Cada texto | Obligatorio; longitud mínima y máxima definida en contenido_sitio (por ejemplo título 5–40, misión 30–300). |
| Teléfono de contacto | Patrón [0-9 ]{7,14}. |
| Correo de contacto | Formato de correo. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Texto fuera de los límites. | El campo se marca: "Debe tener entre X y Y caracteres" y no se publica. |

---

## HU-20 — Gestionar las cuentas de usuario

- **Actor:** Administrador · **Módulo:** Seguridad · **Prioridad:** Alta
- **Historia:** Como administrador, quiero crear cuentas de administrador y editar, activar o desactivar las cuentas de todos los usuarios, para controlar quién entra a la plataforma.
- **RF:** RF-05, RF-46 · **RN:** RN-18, RN-25
- **Pantallas del prototipo:** Administrador · Usuarios

**Camino feliz**

1. Abre "Usuarios": ve clientes, desarrolladores (Product Owners) y administradores con su actividad.
2. Pulsa "Crear cuenta de administrador", escribe nombre, celular y correo.
3. El sistema crea la cuenta con contraseña temporal y envía el correo de bienvenida.
4. Puede editar, desactivar o restablecer la contraseña de cualquier cuenta. Desactivar bloquea la cuenta hasta que el administrador la reactive. Las cuentas de desarrollador (Product Owner) se crean al armar un equipo (HU-26).
5. Si un cliente pide que se eliminen sus datos (derecho de supresión, Ley 1581), el administrador pulsa "Anonimizar datos" y confirma: el nombre, el correo, el celular y la empresa se reemplazan por valores anónimos, la cuenta queda desactivada y el historial de citas y proyectos se conserva.

**Validaciones**

| Campo | Regla |
|---|---|
| Nombre | Obligatorio; 5 a 60 caracteres. |
| Celular | Obligatorio; 3XXXXXXXXX. |
| Correo | Obligatorio; cualquier correo válido; único. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Correo repetido. | HTTP 409: "Ya existe una cuenta con este correo". |
| Desactivar a un desarrollador (Product Owner) con proyectos activos. | HTTP 409: "Elige otro desarrollador (Product Owner) para su equipo antes de desactivarlo" (RN-26, D-34; igual que HU-25). |
| El administrador intenta desactivarse a sí mismo. | HTTP 422. |

---

## HU-21 — Configurar roles y permisos

- **Actor:** Administrador · **Módulo:** Seguridad · **Prioridad:** Media
- **Historia:** Como administrador, quiero ajustar qué puede hacer cada rol, para proteger la información.
- **RF:** RF-47 · **RN:** RN-19
- **Pantallas del prototipo:** Administrador · Roles y permisos

**Camino feliz**

1. Abre "Roles y permisos".
2. Marca o desmarca permisos por rol; los fijados aparecen con candado.
3. Guarda; el cambio aplica de inmediato (desde la siguiente acción de cada usuario, sin volver a ingresar, D-35) y queda en auditoría.

**Validaciones**

| Campo | Regla |
|---|---|
| Permiso | Combinación rol–permiso existente. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Quitar un permiso bloqueado. | Casilla deshabilitada; por API HTTP 422: "Este permiso lo exige una regla del negocio". |

---

## HU-22 — Consultar la auditoría

- **Actor:** Administrador · **Módulo:** Seguridad · **Prioridad:** Media
- **Historia:** Como administrador, quiero consultar y exportar el registro de acciones, para saber quién cambió qué y cuándo.
- **RF:** RF-48 · **RN:** RN-20
- **Pantallas del prototipo:** Administrador · Auditoría

**Camino feliz**

1. Abre "Auditoría", filtra por fecha, usuario, categoría o acción.
2. Ve el detalle del valor anterior y nuevo.
3. Exporta el resultado a CSV.

**Validaciones**

| Campo | Regla |
|---|---|
| Rango de fechas | Desde ≤ hasta; máximo 1 año. |
| Usuario / categoría | Opcionales; valores existentes. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Sin resultados. | "No hay registros con esos filtros". |
| Intento de editar o borrar. | No existe la opción en la interfaz; el disparador tg_auditoria_inmutable rechaza UPDATE y DELETE en la base de datos. |

---

## HU-23 — Ver el dashboard del negocio

- **Actor:** Administrador · **Módulo:** Administración · **Prioridad:** Media
- **Historia:** Como administrador, quiero ver indicadores, alertas y la carga de los equipos, para tomar decisiones a tiempo.
- **RF:** RF-49 · **RN:** RN-05, RN-17
- **Pantallas del prototipo:** Administrador · Dashboard

**Camino feliz**

1. Abre el dashboard al ingresar.
2. Ve citas de la semana, citas sin asignar, proyectos activos, planes por aprobar, cambios de plan por autorizar, fases por aprobar o vencidas, proyectos en garantía (con alerta si la garantía ya se cumplió y sigue abierta por correcciones) y la carga de cada equipo.
3. Pulsa una alerta para ir al detalle.

**Validaciones**

| Campo | Regla |
|---|---|
| Periodo | Opcional; semana, mes o trimestre. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Sin datos en el periodo. | Los indicadores muestran 0 y el texto "Sin datos en este periodo". |

---

## HU-24 — Recibir notificaciones

- **Actor:** Todos los usuarios · **Módulo:** Comunicación · **Prioridad:** Media
- **Historia:** Como usuario, quiero recibir avisos por correo y dentro de la plataforma, para enterarme de los cambios sin estar revisando.
- **RF:** RF-39, RF-40 · **RN:** RN-12, RN-17
- **Pantallas del prototipo:** Campana de notificaciones (todos los paneles)

**Camino feliz**

1. Ocurre un evento (cita confirmada, paso hecho, fase por revisar, mensaje).
2. El sistema crea la notificación y encola el correo.
3. El usuario ve el contador en la campana, abre la lista y la marca como leída.

**Validaciones**

| Campo | Regla |
|---|---|
| Notificación | Pertenece al usuario en sesión. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Falla el servidor de correo. | Hasta 3 reintentos; la notificación interna se muestra igual. |

---

## HU-25 — Registrar a los desarrolladores con su especialidad

- **Actor:** Administrador · **Módulo:** Especialidad · **Prioridad:** Alta
- **Historia:** Como administrador, quiero llevar un registro de todos mis desarrolladores con su especialidad, para saber con quién cuento y armar los equipos.
- **RF:** RF-41 · **RN:** RN-25, RN-26
- **Pantallas del prototipo:** Administrador · Desarrolladores

**Camino feliz**

1. Abre "Desarrolladores": ve cuántos hay por especialidad y la lista con su equipo y rol.
2. Pulsa "Registrar desarrollador" y escribe nombre, celular, correo y especialidad.
3. El desarrollador queda en el registro sin cuenta, disponible para sumarse a un equipo.
4. Puede filtrar por especialidad, por desarrolladores (Product Owners) o por quienes no tienen equipo, editar y desactivar.

**Validaciones**

| Campo | Regla |
|---|---|
| Nombre completo | Obligatorio; 5 a 60 caracteres. |
| Celular | Obligatorio; 10 dígitos que empiezan por 3. |
| Correo | Obligatorio; cualquier correo válido; único. |
| Especialidad | Obligatoria; Frontend, Backend, Full stack, Móvil, QA o UX/UI. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Correo repetido. | HTTP 409: "Ya hay un desarrollador registrado con este correo". |
| Desactivar a un desarrollador (Product Owner) con proyectos activos. | HTTP 409: "Elige otro desarrollador (Product Owner) para su equipo antes de desactivarlo" (RN-26). Sin proyectos activos, se desactiva y su cuenta queda bloqueada hasta que el administrador la reactive. |
| Desactivar a un integrante. | Se pide confirmación y sale de su equipo. Si es el único integrante además del desarrollador (Product Owner): HTTP 409 "El equipo de [Product Owner] quedaría sin integrantes; agrega otro antes de desactivarlo" (RN-25, D-43). |
| Cambiar la especialidad de alguien cuyo rol ya no corresponde. | Aviso en el formulario y su rol pasa al primero permitido por la nueva especialidad. |

---

## HU-26 — Armar los equipos de trabajo

- **Actor:** Administrador · **Módulo:** Especialidad · **Prioridad:** Alta
- **Historia:** Como administrador, quiero crear equipos eligiendo su desarrollador (Product Owner) e integrantes con el rol según su especialidad, para que cada proyecto tenga un equipo completo y un responsable con cuenta.
- **RF:** RF-05, RF-42, RF-43 · **RN:** RN-05, RN-18, RN-25, RN-26
- **Pantallas del prototipo:** Administrador · Equipos

**Camino feliz**

1. Abre "Equipos": ve cada equipo con su desarrollador (Product Owner), integrantes, roles y carga de proyectos, y los desarrolladores disponibles.
2. Pulsa "Crear equipo" y elige al desarrollador (Product Owner); el sistema le avisa que la contraseña temporal se enviará a su correo (no se muestra en pantalla).
3. Agrega integrantes; para cada uno elige el rol entre los que permite su especialidad.
4. Guarda: se crea el equipo y la cuenta del desarrollador (Product Owner), que recibe por correo su contraseña temporal y en el primer ingreso la cambia en "Cambiar contraseña" (HU-06).
5. Para cambiar el desarrollador (Product Owner), lo elige en "Editar equipo": el anterior pierde el acceso y queda como integrante.

**Validaciones**

| Campo | Regla |
|---|---|
| Desarrollador (Product Owner) | Obligatorio; desarrollador activo que no esté en otro equipo. |
| Integrantes | Al menos uno; cada desarrollador una sola vez y activo; sin filas vacías. |
| Rol en el equipo | Obligatorio; permitido por la especialidad (Full stack: Frontend, Backend o Full stack). |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Menos de 2 desarrolladores disponibles. | "Necesitas al menos 2 desarrolladores sin equipo. Regístralos en Desarrolladores". |
| Sin integrantes o con filas vacías. | "Agrega al menos un integrante además del desarrollador (Product Owner)" / "Elige el desarrollador de cada fila". |
| Rol que no corresponde a la especialidad (por API). | HTTP 422 y el disparador tg_validar_integrante rechaza el registro. |
| El desarrollador ya está en otro equipo. | No aparece en la lista; por API HTTP 409 (UNIQUE desarrollador_id). |
| Quitar del equipo al único integrante además del desarrollador (Product Owner). | HTTP 409: "El equipo de [Product Owner] quedaría sin integrantes; agrega otro antes de quitarlo" (RN-25, D-43). |

---

## HU-27 — Mantener la plantilla de fases de cada servicio

- **Actor:** Administrador · **Módulo:** Planificación · **Prioridad:** Alta
- **Historia:** Como administrador, quiero definir las fases y pasos de partida de cada servicio y cuáles aprueba el cliente, para que cada proyecto nazca con un plan que se ajuste al tipo de trabajo.
- **RF:** RF-19 · **RN:** RN-27, RN-28
- **Pantallas del prototipo:** Administrador · Plantillas de fases

**Camino feliz**

1. El administrador abre "Plantillas de fases" y elige un servicio de la lista; ve sus fases, pasos y cuántas aprueba el cliente.
2. Agrega, renombra, reordena o quita fases y pasos, escribe qué es cada fase en lenguaje sencillo y marca las que aprueba el cliente.
3. El resumen muestra en vivo el número de fases, el valor de cada una, el total de pasos y cuántas aprueba el cliente.
4. Pulsa "Guardar plantilla"; el sistema valida RN-28 y la guarda en una sola transacción.
5. Los proyectos que se creen desde ese momento usan la nueva plantilla; los existentes conservan su propio plan. Queda en auditoría.

**Validaciones**

| Campo | Regla |
|---|---|
| Fases | Obligatorias; de 2 a 8; nombres distintos dentro del servicio. |
| Nombre de la fase | Obligatorio; 3 a 60 caracteres. |
| Qué es | Opcional; máximo 140 caracteres; lenguaje sencillo. |
| La aprueba el cliente | Casilla; al menos una fase marcada. |
| Pasos | Obligatorios; de 1 a 12 por fase. |
| Título del paso | Obligatorio; 3 a 80 caracteres. |
| Explicación del paso | Opcional; máximo 160 caracteres. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Menos de 2 o más de 8 fases. | No guarda: "El plan necesita al menos 2 fases" / "El plan puede tener máximo 8 fases"; la base de datos también lo rechaza al confirmar (RN-28). |
| Ninguna fase la aprueba el cliente. | No guarda: "Marca al menos una fase que apruebe el cliente". |
| Una fase sin nombre o sin pasos. | Lista de errores arriba: "Fase N: completa el nombre y los pasos". |
| Dos fases con el mismo nombre. | HTTP 422: "Ya hay una fase con ese nombre en este servicio". |
| Sale con cambios sin guardar. | Pregunta si quiere descartarlos; "Deshacer cambios" vuelve a la última versión guardada. |

---

## HU-28 — Ajustar el plan de trabajo y la cotización

- **Actor:** Desarrollador (Product Owner) / Administrador · **Módulo:** Planificación · **Prioridad:** Alta
- **Historia:** Como desarrollador (Product Owner) del equipo asignado, quiero ajustar el plan copiado de la plantilla y registrar la cotización, para enviarle al cliente una propuesta que refleje lo que se habló en la cita.
- **RF:** RF-20, RF-21, RF-22 · **RN:** RN-05, RN-27, RN-28, RN-29
- **Pantallas del prototipo:** Administrador · Plan de trabajo (borrador) · Equipo · Plan de trabajo (enviado)

**Camino feliz**

1. El desarrollador (Product Owner) o el administrador abre el plan del proyecto nuevo, en estado Borrador, con las fases copiadas de la plantilla y la cita de origen.
2. Agrega, renombra, reordena o quita fases y pasos y marca cuáles aprueba el cliente; el resumen recalcula el valor de cada fase.
3. Registra la cotización: valor, fecha estimada de entrega y qué incluye y qué no.
4. Pulsa "Enviar a [cliente]"; revisa el resumen (fases, cuántas aprueba el cliente, valor y entrega) y confirma.
5. El plan pasa a Enviado: el cliente tiene 3 días hábiles para responder y, si no lo hace, la propuesta vence a los 10 días hábiles. El cliente recibe correo y notificación.
6. Mientras el cliente responde, el plan se ve en solo lectura con el plazo, la fecha de vencimiento y la opción "Recordar a [cliente]".

**Validaciones**

| Campo | Regla |
|---|---|
| Fases y pasos | Mismas reglas de HU-27 (RN-28). |
| Valor del proyecto | Obligatorio para enviar; número entero en COP entre 1.000.000 y 200.000.000 (límite contra errores de digitación, RN-29). |
| Fecha estimada de entrega | Obligatoria; ≥ fecha de inicio + 14 días. |
| Qué incluye y qué no | Obligatorio para enviar; 20 a 600 caracteres. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| El plan no cumple RN-28. | No se envía: lista de errores por fase; la base de datos también rechaza el envío. |
| Falta la cotización. | HTTP 422: "Completa el valor y lo que incluye antes de enviar el plan". |
| La entrega queda a menos de 2 semanas del inicio. | "La entrega debe ser al menos 2 semanas después del inicio". |
| Otro usuario no es el desarrollador (Product Owner) del equipo ni administrador. | HTTP 403; queda en auditoría. |
| El plan ya fue enviado o aprobado. | Solo lectura: "Enviaste el plan a [cliente]; si pide ajustes, vuelve a ti con sus comentarios para que lo ajustes y lo reenvíes" (estado AJUSTES_PEDIDOS). Por API, cambiar fases o pasos de un plan enviado, rechazado o vencido: HTTP 409 (la base de datos también lo rechaza). |

---

## HU-29 — Aprobar el plan de trabajo y la cotización

- **Actor:** Cliente · **Módulo:** Planificación · **Prioridad:** Alta
- **Historia:** Como cliente, quiero revisar el plan de trabajo y la cotización de mi proyecto y aprobarlos o pedir ajustes, para saber desde el principio qué se hará, cuánto cuesta y cuándo se entrega.
- **RF:** RF-22 · **RN:** RN-06, RN-29
- **Pantallas del prototipo:** Cliente · Mis proyectos (inicio) · Cliente · Plan de trabajo

**Camino feliz**

1. El cliente recibe el aviso "Plan y cotización listos" y abre la propuesta desde "Mis proyectos".
2. Revisa las fases con sus pasos explicados, cuáles aprueba él y cuánto vale cada una.
3. Revisa la cotización: valor, entrega estimada, garantía, qué incluye y qué no, y hasta cuándo puede responder.
4. Pulsa "Aprobar plan y cotización", confirma la casilla "Leí el plan y estoy de acuerdo" y aprueba: el plan queda fijo y empieza la fase 1.
5. O pulsa "Pedir ajustes" y escribe qué quiere cambiar: el plan vuelve al equipo con su comentario.
6. O pulsa "Rechazar propuesta" si no quiere el plan ni la cotización, escribe el motivo y confirma: el plan queda Rechazado, el proyecto pasa a Pausado (el equipo libera su cupo) y se avisa al administrador y al desarrollador (Product Owner). El cliente recibe un correo: si no responde en 30 días calendario, el proyecto se cancelará. Si responde dentro de ese plazo, el administrador puede reanudarlo; si no, al cumplirse se avisa al administrador para que lo cancele (RN-29).
7. En el celular, "Aprobar", "Pedir ajustes" y "Rechazar" quedan fijos en la parte inferior de la pantalla.

**Validaciones**

| Campo | Regla |
|---|---|
| Confirmación | Casilla obligatoria para aprobar. |
| Qué quieres cambiar | Obligatorio al pedir ajustes; 20 a 600 caracteres. |
| Motivo del rechazo | Obligatorio al rechazar; 20 a 600 caracteres. |
| Estado del plan | Debe estar ENVIADO. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| El plan no está enviado (ya aprobado, vuelto al equipo, rechazado o vencido). | HTTP 409: "Este plan no está esperando tu respuesta". |
| Pasan 3 días hábiles sin respuesta. | Se le recuerda por correo; el plan no se aprueba solo (RN-29). |
| Pasan 10 días hábiles sin respuesta. | La propuesta vence: el proyecto pasa a Pausado y el equipo libera su cupo. El cliente recibe un correo: si no responde en 30 días calendario, el proyecto se cancelará. Puede pedir que se la envíen de nuevo; el administrador reanuda el proyecto y el equipo la reenvía (RN-29). |
| Motivo del rechazo con menos de 20 caracteres. | "Cuéntanos por qué la rechazas (mínimo 20 caracteres)". |
| Comentario con menos de 20 caracteres. | "Escribe al menos 20 caracteres para que [Product Owner] te entienda". |
| El proyecto es de otro cliente. | HTTP 404 "Proyecto no encontrado" (RN-10). |

---

## HU-30 — Cambiar un plan aprobado

- **Actor:** Desarrollador (Product Owner) / Administrador / Cliente · **Módulo:** Planificación · **Prioridad:** Media
- **Historia:** Como desarrollador (Product Owner), quiero proponer agregar una fase, quitar una fase pendiente o cambiar solo la fecha de entrega cuando el proyecto lo necesite, para que el plan siga siendo real sin cambiar lo que el cliente ya aprobó.
- **RF:** RF-23, RF-24 · **RN:** RN-08, RN-30
- **Pantallas del prototipo:** Equipo · Registrar trabajo · Administrador · Proyectos · Cliente · Detalle del proyecto

**Camino feliz**

1. El desarrollador (Product Owner) pulsa "Proponer cambio de plan" y elige el tipo: agregar una fase (nombre, posición, pasos y si la aprueba el cliente), quitar una fase pendiente, cambiar solo la fecha de entrega o quitar un paso pendiente.
2. Escribe el motivo y, salvo al quitar un paso, la nueva fecha de entrega y el valor adicional; la vista previa muestra cómo queda el plan.
3. El administrador lo ve en "Cambios de plan por autorizar" con el plan antes y después (fases, valor de cada fase, avance, entrega y valor) y lo autoriza o lo rechaza con un motivo.
4. Si lo autoriza, el cliente lo ve en el detalle de su proyecto con la misma comparación y pulsa "Aceptar cambio" o "No aceptar".
5. Al aceptarlo, el cambio se aplica: la fase se agrega o se marca quitada (y se recalculan el valor de cada fase y el avance), o solo cambia la fecha de entrega. Se actualizan la fecha de entrega y el valor total del proyecto (cotización inicial más los valores adicionales aceptados); la cotización inicial no se modifica.
6. Quitar un paso pendiente: si la fase la aprueba el cliente, sigue el mismo recorrido (administrador y después cliente). Si la fase la cierra el equipo, el cambio se aplica cuando el administrador lo autoriza y al cliente se le avisa. El paso queda como Quitado (no se borra); las fases, su valor, el avance y la entrega no cambian. Agregar, renombrar o reordenar pasos pendientes no necesita autorización: lo hace el desarrollador (Product Owner) y se avisa al cliente.
7. Cada paso notifica a los involucrados y queda en auditoría; mientras tanto el plan sigue igual.
8. Trabajo extra (AGREGAR_ALCANCE, D-32): cuando el cliente pidió "algo nuevo" (HU-11), el desarrollador (Product Owner) lo cotiza con este mismo recorrido: título y explicación del paso, motivo, costo (valor adicional) y nueva fecha de entrega. Al aceptarlo el cliente, se crea un paso de alcance en la fase en curso (no cuenta en el límite de 12 pasos ni en el porcentaje), se suma el costo al valor total y cambia la entrega.
9. Cambio de fecha del administrador (D-33): si el administrador cambia la entrega de un proyecto con el plan aprobado (HU-17), se crea un CAMBIAR_FECHA ya autorizado y el cliente lo acepta o no como en el paso 4.

**Validaciones**

| Campo | Regla |
|---|---|
| Tipo de cambio | Obligatorio; AGREGAR_FASE, QUITAR_FASE, CAMBIAR_FECHA, QUITAR_PASO o AGREGAR_ALCANCE. |
| Solicitud de alcance | Obligatoria en AGREGAR_ALCANCE; una solicitud de tipo ALCANCE del mismo proyecto en estado POR_COTIZAR. Título del paso de 3 a 80 caracteres y explicación de 20 a 400. |
| Paso que se quita | Obligatorio al quitar un paso; un paso PENDIENTE del plan (no una corrección) de la fase actual o de una pendiente; la fase conserva al menos un paso. |
| Nombre de la fase nueva | Obligatorio al agregar; 3 a 60 caracteres; distinto de las demás fases. |
| Posición | Obligatoria al agregar; después de la última fase aprobada; el plan queda con máximo 8 fases. |
| Pasos de la fase nueva | Obligatorios al agregar; de 1 a 12. |
| Fase que se quita | Obligatoria al quitar; una fase PENDIENTE del proyecto; el plan queda con al menos 2 fases. |
| Motivo | Obligatorio; 20 a 500 caracteres. |
| Nueva fecha de entrega | Obligatoria salvo al quitar un paso; fecha válida; al cambiar solo la fecha, distinta de la actual. |
| Valor adicional | Obligatorio salvo al quitar un paso (vale 0); 0 a 200.000.000 COP. |
| Motivo del rechazo | Obligatorio al rechazar; 10 a 400 caracteres. |

**Excepciones**

| Situación | Respuesta del sistema |
|---|---|
| Ya hay un cambio abierto en el proyecto. | HTTP 409: "Este proyecto ya tiene un cambio de plan esperando respuesta". |
| Se intenta cambiar o quitar una fase aprobada, en curso o en revisión. | HTTP 409: "Solo se quita una fase pendiente; las fases aprobadas no cambian" (RN-30). |
| Se intenta quitar un paso hecho, en curso o de una fase aprobada. | HTTP 409: "Solo se quita un paso que no ha empezado" (RN-30). |
| Quitar el paso dejaría la fase sin pasos. | HTTP 422: "La fase debe conservar al menos un paso" (RN-28). |
| Se intenta quitar un paso sin un cambio aceptado (por API). | HTTP 409: "Para quitar un paso, propón un cambio de plan"; la base de datos también lo rechaza (tg_proteger_pasos). Quien no es el desarrollador (Product Owner) del equipo recibe 403 (D-39). |
| Cambio de fecha con la misma fecha de entrega. | "Elige una fecha distinta a la entrega actual"; la base de datos también lo rechaza. |
| El plan no está aprobado o el proyecto no está activo. | HTTP 409: "Solo se cambia el plan de un proyecto activo con el plan aprobado". |
| El cambio dejaría el plan fuera de 2 a 8 fases o sin fases que apruebe el cliente. | HTTP 422 con la regla incumplida (RN-28). |
| El cliente no acepta. | El cambio queda Rechazado por el cliente con su motivo y el plan sigue igual. |
