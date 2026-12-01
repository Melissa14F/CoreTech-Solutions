# Requerimientos

Fuente: Parcial — CoreTech Solutions (sección 1). Numeración vigente (RF-01 a RF-49, en orden), más RF-50 (ingreso con Google o Microsoft), agregado el 2026-11-19 junto a los de acceso.

## Requerimientos funcionales


### Acceso

| ID | Requerimiento |
|---|---|
| RF-01 | El sistema debe permitir que un visitante se registre como cliente con nombre, correo, celular, empresa (opcional), contraseña y aceptación de la política de tratamiento de datos. |
| RF-02 | El sistema debe permitir que un usuario registrado inicie sesión con su correo y su contraseña, y llevarlo al panel que corresponde a su rol (cliente, desarrollador (Product Owner) o administrador). |
| RF-03 | El sistema debe permitir que el usuario cierre su sesión desde cualquier pantalla de su panel. |
| RF-04 | El sistema debe permitir recuperar la contraseña con un enlace de un solo uso enviado al correo registrado. |
| RF-50 | El sistema debe permitir que un cliente se registre e inicie sesión con su cuenta de Google o Microsoft, además del correo y la contraseña. La primera vez, el cliente completa su celular, su empresa (opcional) y la aceptación de la política de tratamiento de datos; si su correo ya tiene cuenta y el proveedor confirma que es suyo, entra a esa misma cuenta. (Agregado el 2026-11-19, D-50; construido el 2026-11-20 en P13b. Facebook se descartó. Microsoft: cuentas personales.) |
| RF-05 | El sistema debe generar una contraseña temporal para cada cuenta que crea el administrador para un administrador o un desarrollador (Product Owner), enviarla al correo del nuevo usuario y obligarlo a reemplazarla por una propia en su primer ingreso, en la pantalla "Cambiar contraseña" (contraseña actual, nueva contraseña y su confirmación). |

### Sitio público

| ID | Requerimiento |
|---|---|
| RF-06 | El sistema debe mostrar en la página principal los servicios visibles del catálogo con un botón para agendar cada uno, el proceso de trabajo, la misión, la visión, los datos de contacto y los avisos legales. |

### Agendamiento

| ID | Requerimiento |
|---|---|
| RF-07 | El sistema debe permitir al cliente agendar una cita en tres pasos (servicio; fecha, hora, modalidad y descripción de la necesidad; confirmación) y asignarle un código único. |
| RF-08 | El sistema debe pedir el país donde vive el cliente (y la zona horaria cuando el país tiene varias) y mostrar el calendario y las horas libres en su hora local, con el equivalente en hora de Colombia. |
| RF-09 | El sistema debe listar las citas del cliente (próximas, atendidas y canceladas) con filtros y el enlace de la reunión virtual cuando exista. |
| RF-10 | El sistema debe permitir al cliente cancelar una cita en estado Pendiente. |

### Administración de citas

| ID | Requerimiento |
|---|---|
| RF-11 | El sistema debe permitir al administrador asignar o reasignar el equipo que atenderá una cita, mostrando la carga de cada equipo, con una nota opcional para su desarrollador (Product Owner). |
| RF-12 | El sistema debe permitir al administrador cancelar una cita Pendiente o Confirmada indicando el motivo. |
| RF-13 | El sistema debe mostrar al administrador y al desarrollador (Product Owner) del equipo el país del cliente y la hora de cada cita en Colombia y en la hora local del cliente. |

### Atención de citas

| ID | Requerimiento |
|---|---|
| RF-14 | El sistema debe permitir al desarrollador (Product Owner) confirmar las citas asignadas a su equipo, con el enlace de la reunión cuando la cita es virtual. |
| RF-15 | El sistema debe exigir al desarrollador (Product Owner) un cuestionario al cerrar cada cita (resumen, descripción del cliente, presupuesto, idioma y urgencia, más la fecha deseada, que es opcional) y marcar la cita como Atendida al enviarlo. |
| RF-16 | El sistema debe permitir al administrador y al desarrollador (Product Owner) del equipo consultar el cuestionario de cada cita atendida, también al crear el proyecto. |

### Proyectos

| ID | Requerimiento |
|---|---|
| RF-17 | El sistema debe permitir al administrador crear un proyecto a partir de una cita atendida con nombre, alcance, fecha de inicio, fecha estimada de entrega y equipo, y crear su plan de trabajo en borrador a partir de la plantilla de fases de su servicio (RF-20). |
| RF-18 | El sistema debe permitir al administrador editar un proyecto, reasignar su equipo, pausarlo, reanudarlo o cancelarlo indicando el motivo. Con el plan aprobado, un cambio de la fecha de entrega lo debe aceptar el cliente (RF-24). |

### Planificación

| ID | Requerimiento |
|---|---|
| RF-19 | El sistema debe permitir al administrador mantener la plantilla de fases de cada servicio: agregar, renombrar, reordenar y quitar fases y pasos, escribir qué es cada fase en lenguaje sencillo y marcar qué fases aprueba el cliente. |
| RF-20 | El sistema debe copiar la plantilla del servicio como plan de trabajo en borrador al crear el proyecto, y permitir al desarrollador (Product Owner) y al administrador ajustarlo (agregar, renombrar, reordenar y quitar fases y pasos) mientras no esté aprobado. |
| RF-21 | El sistema debe permitir registrar la cotización del proyecto junto con el plan: valor en pesos colombianos, fecha estimada de entrega y qué incluye y qué no. |
| RF-22 | El sistema debe enviar el plan y la cotización al cliente y permitirle aprobarlos, pedir ajustes o rechazarlos con un comentario; al aprobarlos, el plan queda fijo y empieza la fase 1. Si los rechaza, o si no responde en 10 días hábiles (la propuesta vence), el proyecto pasa a Pausado; en ambos casos se avisa al cliente que el proyecto se cancelará si no responde en 30 días calendario, y cumplido ese plazo se avisa al administrador para que lo cancele. |
| RF-23 | El sistema debe permitir al desarrollador (Product Owner) proponer un cambio de un plan aprobado (agregar una fase, quitar una fase pendiente, cambiar solo la fecha de entrega o cotizar un cambio de alcance que pidió el cliente) con el motivo, la nueva fecha de entrega y el valor adicional, o quitar un paso pendiente con el motivo. |
| RF-24 | El sistema debe permitir al administrador autorizar o rechazar un cambio de plan propuesto y al cliente aceptarlo o no, mostrando el plan antes y después (número de fases, valor de cada fase, avance, entrega y valor adicional). Quitar un paso de una fase que no aprueba el cliente se aplica al autorizarlo el administrador, con aviso al cliente. |

### Seguimiento

| ID | Requerimiento |
|---|---|
| RF-25 | El sistema debe mostrar al desarrollador (Product Owner) los proyectos de su equipo con su fase actual, sus pendientes del día y el cupo de proyectos del equipo. |
| RF-26 | El sistema debe permitir al desarrollador (Product Owner) marcar como hecho un paso de la fase actual con una nota para el cliente y archivos adjuntos opcionales (por ejemplo, bocetos). |
| RF-27 | El sistema debe permitir al desarrollador (Product Owner) registrar una corrección sobre la fase actual o sobre una fase aprobada, indicando su origen. |
| RF-28 | El sistema debe permitir al desarrollador (Product Owner) marcar una corrección como terminada con una nota de lo que se resolvió. |
| RF-29 | El sistema debe permitir al desarrollador (Product Owner) entregar al cliente las fases que el plan marca para su aprobación y cerrar las demás. |
| RF-30 | El sistema debe mostrar al cliente sus proyectos y el detalle de cada uno: porcentaje de avance, fases, pasos con su estado, notas, bocetos, correcciones, equipo y datos del proyecto. |
| RF-31 | El sistema debe permitir al cliente aprobar una fase entregada. |
| RF-32 | El sistema debe permitir al cliente pedir cambios sobre una fase entregada, indicando si es un ajuste o algo nuevo (cambio de alcance). |
| RF-33 | El sistema debe recordar al cliente las fases pendientes de aprobación y darlas por aprobadas cuando venza el plazo. |
| RF-34 | El sistema debe dejar el proyecto En garantía durante 30 días al completar su última fase, permitir solo correcciones en ese tiempo y marcarlo Finalizado cuando termine; si al cumplirse los 30 días quedan correcciones abiertas, el proyecto sigue En garantía hasta que se terminen. |

### Comunicación

| ID | Requerimiento |
|---|---|
| RF-35 | El sistema debe permitir el envío de mensajes entre el cliente y el desarrollador (Product Owner) dentro de cada proyecto, y que el autor edite su mensaje durante los 5 minutos siguientes a enviarlo. |
| RF-36 | El sistema debe permitir al cliente solicitar una reunión de seguimiento con motivo, razón, modalidad y una o dos opciones de horario. |
| RF-37 | El sistema debe permitir al desarrollador (Product Owner) programar una solicitud de reunión eligiendo uno de los horarios propuestos, o rechazarla con un motivo, y, después de la reunión, registrar su resumen (qué se habló, qué pidió el cliente y el siguiente paso), con lo que la solicitud queda Atendida. |
| RF-38 | El sistema debe permitir al administrador consultar todas las solicitudes de reunión y programarlas, rechazarlas o cancelarlas. |
| RF-39 | El sistema debe enviar un correo y una notificación interna a los involucrados en cada cambio de estado de citas, planes de trabajo, fases, cambios de plan y solicitudes, y con cada mensaje nuevo. |
| RF-40 | El sistema debe mostrar a cada usuario sus notificaciones internas y permitir marcarlas como leídas. |

### Especialidad

| ID | Requerimiento |
|---|---|
| RF-41 | El sistema debe permitir al administrador registrar, editar, activar y desactivar desarrolladores con nombre, celular, correo y especialidad, y consultarlos con filtros. |
| RF-42 | El sistema debe permitir al administrador crear y editar equipos eligiendo un desarrollador (Product Owner) e integrantes del registro de desarrolladores, cada uno con un rol permitido por su especialidad. |
| RF-43 | El sistema debe crear una cuenta para el desarrollador que se asigna como Product Owner de un equipo (con la contraseña temporal de RF-05) y quitarle el acceso cuando deja de serlo. |

### Administración del sitio

| ID | Requerimiento |
|---|---|
| RF-44 | El sistema debe permitir al administrador crear, editar con vista previa, ordenar, ocultar y eliminar servicios del catálogo. |
| RF-45 | El sistema debe permitir al administrador editar los textos de la página principal con vista previa antes de publicar. |

### Seguridad y control

| ID | Requerimiento |
|---|---|
| RF-46 | El sistema debe permitir al administrador crear cuentas de administrador (con la contraseña temporal de RF-05), editar las cuentas de todos los usuarios, activarlas o desactivarlas, restablecer contraseñas y anonimizar los datos personales de un cliente que lo solicite (derecho de supresión, Ley 1581). |
| RF-47 | El sistema debe permitir al administrador configurar los permisos de cada rol, sin quitar los fijados por reglas del negocio. |
| RF-48 | El sistema debe registrar cada acción que cambie datos y permitir al administrador consultar ese registro con filtros y exportarlo a CSV. |
| RF-49 | El sistema debe mostrar al administrador un dashboard con citas de la semana, citas sin asignar, proyectos activos, planes por aprobar, cambios de plan por autorizar, fases por aprobar o vencidas, proyectos en garantía y carga de cada equipo. |

## Requerimientos no funcionales

| ID | Atributo | Descripción | Criterio medible |
|---|---|---|---|
| RNF-01 | Seguridad · control de acceso | Cada rol solo puede usar las funciones que tiene permitidas; las del administrador quedan ocultas y bloqueadas para los demás. | 100 % de los endpoints cubiertos por la matriz de roles; 0 accesos indebidos en las pruebas automáticas; los intentos rechazados responden 403 (o 404 cuando el recurso pertenece a otro cliente, para no revelar que existe, RN-10) y quedan en la auditoría. |
| RNF-02 | Integridad | Lo que se publica al cliente (pasos y notas), las fases aprobadas, las respuestas al plan de trabajo, los cuestionarios de cita y la auditoría no se editan ni se borran; los cambios se registran como registros nuevos. Los mensajes del chat solo se editan durante 5 minutos y no se borran. | 0 operaciones UPDATE o DELETE aceptadas sobre pasos publicados, fases aprobadas, respuestas al plan, cuestionarios de cita y auditoría (disparadores en la base de datos); 0 ediciones de un mensaje después de 5 minutos; 100 % de los cambios de estado con su registro de auditoría. |
| RNF-03 | Usabilidad · diseño adaptable | Las pantallas se adaptan a celular, tableta y computador, y un cliente nuevo agenda una cita sin ayuda. | Agendar en 3 pasos y en menos de 2 minutos en una prueba con 5 usuarios; 0 desplazamiento horizontal entre 320 y 2560 px; cada error de un formulario se muestra junto al campo. |
| RNF-04 | Rendimiento | Las operaciones principales responden rápido incluso con muchos usuarios a la vez. | Agendar, abrir el detalle de un proyecto y registrar un paso: respuesta de la API < 500 ms en el P95 con 200 usuarios simultáneos; contenido principal visible (LCP) < 2,5 s en red 4G. |
| RNF-05 | Disponibilidad · recuperación | El sistema se recupera solo de una caída y los datos se pueden restaurar. | Disponibilidad ≥ 99 % mensual; respaldo diario; pérdida máxima de datos de 24 h; restauración en menos de 4 h. |
| RNF-06 | Mantenibilidad · configuración | Los horarios de atención, festivos, servicios, plantillas de fases de cada servicio (fases, pasos y cuáles aprueba el cliente) y textos del sitio se cambian desde el panel, sin modificar el código. | Esos cambios se hacen sin un nuevo despliegue; un servicio nuevo con su propia plantilla de 2 a 8 fases se publica sin programar; cobertura de pruebas ≥ 70 % en la capa de servicios; 0 problemas críticos en el análisis estático. |
| RNF-07 | Accesibilidad | La interfaz cumple las pautas WCAG 2.1 nivel AA y ofrece un panel de accesibilidad (tamaño de texto, contraste, modos de daltonismo, lectura en voz alta, entre otros). | Lighthouse Accesibilidad ≥ 90 en todas las pantallas; contraste de texto ≥ 4,5:1; 100 % de las funciones usables con teclado; foco visible y etiquetas para lectores de pantalla. |
| RNF-08 | Compatibilidad | El sistema funciona en los navegadores más usados en computador y celular. | Últimas 2 versiones de Chrome, Edge, Firefox y Safari (incluidos Safari en iOS y Chrome en Android) sin errores de consola. |
| RNF-09 | Protección de datos personales | El tratamiento de datos cumple la Ley 1581 de 2012: el cliente acepta la política al registrarse, sus datos solo los ven quienes los necesitan y lo que ya no se necesita no se guarda indefinidamente. | 100 % de los clientes con fecha de aceptación guardada; tráfico solo por HTTPS (TLS 1.2 o superior); datos personales visibles solo para su dueño, su equipo y el administrador. Conservación: proyectos, citas y auditoría se conservan; tareas diarias borran los enlaces de recuperación vencidos, las notificaciones leídas con más de 6 meses y los archivos adjuntos de proyectos cancelados o finalizados hace más de 12 meses (queda el registro); a solicitud del cliente, el administrador anonimiza sus datos personales sin borrar el historial. |
| RNF-10 | Seguridad · credenciales | Las contraseñas se guardan cifradas y el acceso resiste los intentos de adivinarlas (la política de contraseña está en RN-22). | Hash BCrypt con costo 10; bloqueo de 15 min tras 5 intentos fallidos; enlace de recuperación válido 30 min y de un solo uso; la sesión vence a las 8 h (30 días con "Recordarme"). |
| RNF-11 | Restricción de diseño | El sistema se construye con las tecnologías definidas por el equipo. | Frontend en React 18; backend en Spring Boot 3 (Java 17) con API REST JSON en /api/v1; base de datos PostgreSQL 15; despliegue en contenedores Docker. |
| RNF-12 | Localización · zona horaria | La interfaz está en español de Colombia y las horas de las citas se muestran en la zona del cliente. | 100 % de la interfaz en español; montos en pesos colombianos (COP); fecha y hora guardadas como instante (timestamptz) con la zona IANA del cliente; conversión correcta en zonas con horario de verano (pruebas con Nueva York, Madrid y Sídney). |
| RNF-13 | Oportunidad de las notificaciones | Los correos y avisos de cambios de estado llegan a tiempo. | El 95 % de los correos sale en menos de 1 minuto desde el cambio, mediante una cola de envío asíncrona con reintentos. |
| RNF-14 | Comprensibilidad para el cliente | Lo que ve el cliente sobre su proyecto está escrito en lenguaje sencillo, sin términos técnicos. | Cada fase del plan tiene una explicación de máximo 140 caracteres y cada paso del plan, de máximo 160 (opcional en ambos); una corrección o un ajuste se explica en 20 a 400 caracteres; las notas al cliente se revisan contra una lista de términos técnicos a evitar. |
