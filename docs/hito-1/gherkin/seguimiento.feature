# language: es
# Generado a partir de ../03-historias-usuario.md (fuente de verdad), con sus textos y códigos HTTP.

Característica: Seguimiento

  # Como Desarrollador (Product Owner) del equipo asignado, quiero marcar como hechos los pasos de la fase actual con una nota sencilla para el cliente, para que el cliente vea qué se ha hecho sin necesidad de reuniones.

  @HU-03 @RN-07 @RN-08 @RN-09 @camino-feliz
  Escenario: HU-03 Registrar el trabajo hecho en la fase actual
    Dado que actúo como Desarrollador (Product Owner)
    Cuando el desarrollador (Product Owner) abre "Registrar trabajo" del proyecto
    Y elige el tipo "Paso hecho" y el paso pendiente de la fase actual
    Y escribe una nota en lenguaje sencillo y adjunta archivos opcionales (por ejemplo bocetos)
    Y confirma; el paso queda Hecho con fecha y autor y aparece con su marca de verificación en la vista del cliente
    Y el cliente recibe una notificación; si todos los pasos están hechos, se habilita entregar o cerrar la fase (HU-13)

  @HU-03 @validaciones
  Escenario: HU-03 Validaciones de los datos
    Dado que actúo como Desarrollador (Product Owner)
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Tipo | Obligatorio; PASO o CORRECCION. |
      | Paso | Obligatorio; paso pendiente o en curso de la fase actual. |
      | Nota para el cliente | Obligatoria; 20 a 400 caracteres. |
      | Adjuntos | Opcionales; PNG, JPG, SVG o PDF; máximo 5 archivos de 5 MB. |

  @HU-03 @excepcion @HTTP-403
  Escenario: HU-03 El usuario no es el desarrollador (Product Owner) del equipo asignado
    Dado que actúo como Desarrollador (Product Owner)
    Cuando el usuario no es el desarrollador (Product Owner) del equipo asignado
    Entonces la respuesta del sistema es: HTTP 403: "Solo el desarrollador (Product Owner) del equipo puede registrar trabajo en este proyecto"; queda en auditoría.

  @HU-03 @excepcion @HTTP-409
  Escenario: HU-03 El paso pertenece a otra fase o ya está hecho
    Dado que actúo como Desarrollador (Product Owner)
    Cuando el paso pertenece a otra fase o ya está hecho
    Entonces la respuesta del sistema es: HTTP 409: "Este paso ya está registrado o no es de la fase actual".

  @HU-03 @excepcion @HTTP-409
  Escenario: HU-03 El proyecto está pausado, finalizado o cancelado
    Dado que actúo como Desarrollador (Product Owner)
    Cuando el proyecto está pausado, finalizado o cancelado
    Entonces la respuesta del sistema es: HTTP 409: "El proyecto no admite registros en su estado actual".

  @HU-03 @excepcion @HTTP-409
  Escenario: HU-03 Datos desactualizados (la acción era posible al abrir la pantalla, pero otra pestaña se adelantó y ya registró el paso)
    Dado que actúo como Desarrollador (Product Owner)
    Cuando Datos desactualizados (la acción era posible al abrir la pantalla, pero otra pestaña se adelantó y ya registró el paso)
    Entonces la respuesta del sistema es: HTTP 409: "El proyecto cambió, recarga para ver lo último"; la pantalla recarga el proyecto. Si el paso ya estaba hecho o era de otra fase al leerlo, se usa el mensaje de la fila anterior.

  # Como cliente, quiero ver el avance de mi proyecto por fases y lo que se hizo en cada una, explicado de forma sencilla, para saber en qué va sin conocimientos técnicos.

  @HU-04 @RN-08 @RN-10 @camino-feliz
  Escenario: HU-04 Consultar el estado de mi proyecto
    Dado que actúo como Cliente
    Cuando el cliente abre "Mis proyectos" y ve cada proyecto con su porcentaje y su fase actual (o "Plan por aprobar" si aún no aprueba el plan)
    Y entra al detalle y ve la línea de tiempo de las fases de su plan con su estado y el porcentaje que vale cada una (RN-08)
    Y Despliega una fase y ve sus pasos con su marca de verificación, fecha, nota y bocetos
    Y consulta el equipo, el desarrollador (Product Owner) y los datos del proyecto

  @HU-04 @validaciones
  Escenario: HU-04 Validaciones de los datos
    Dado que actúo como Cliente
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Identificador del proyecto | Obligatorio en la URL; código P-NNNN existente. |
      | Propiedad | proyectos.cliente_id debe ser el usuario de la sesión. |

  @HU-04 @excepcion @HTTP-404
  Escenario: HU-04 El proyecto pertenece a otro cliente
    Dado que actúo como Cliente
    Cuando el proyecto pertenece a otro cliente
    Entonces la respuesta del sistema es: HTTP 404 "Proyecto no encontrado" (no revela que existe); queda en auditoría.

  @HU-04 @excepcion
  Escenario: HU-04 Sesión vencida
    Dado que actúo como Cliente
    Cuando Sesión vencida
    Entonces la respuesta del sistema es: Redirige al login y vuelve al proyecto tras ingresar.

  @HU-04 @excepcion
  Escenario: HU-04 El cliente no tiene proyectos
    Dado que actúo como Cliente
    Cuando el cliente no tiene proyectos
    Entonces la respuesta del sistema es: Muestra un estado vacío con el botón "Agendar cita".

  # Como cliente, quiero aprobar una fase entregada o pedir cambios, para asegurar que el proyecto responde a lo que necesito.

  @HU-11 @RN-08 @RN-17 @camino-feliz
  Escenario: HU-11 Aprobar una fase o pedir cambios
    Dado que actúo como Cliente
    Cuando el cliente recibe el aviso "Tienes una fase por revisar" con el plazo de 3 días hábiles
    Y revisa lo hecho en la fase
    Y pulsa "Aprobar fase": el proyecto suma el porcentaje de la fase y empieza la siguiente
    Y O pulsa "Pedir cambios", elige "Ajuste" o "Algo nuevo" y describe el cambio
    Y un ajuste usa 1 de las 2 rondas: la fase vuelve a "En curso" con un paso de tipo ajuste y el cliente ve "Ajuste 1 de 2"; algo nuevo crea un cambio de alcance por cotizar y la fase se puede aprobar
    Y el cambio de alcance se cotiza con un cambio de plan AGREGAR_ALCANCE (HU-30, D-32): el desarrollador (Product Owner) registra el costo, los días que agrega a la entrega y el paso que se hará; el administrador lo autoriza y se lo envía al cliente, que lo acepta o no. Si lo acepta, el costo se suma al valor total del proyecto y el trabajo aparece como un paso de alcance en la fase en curso

  @HU-11 @validaciones
  Escenario: HU-11 Validaciones de los datos
    Dado que actúo como Cliente
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Tipo de cambio | Obligatorio al pedir cambios; AJUSTE o ALCANCE. |
      | Descripción del cambio | Obligatoria; 20 a 800 caracteres. |
      | Fase | Debe estar EN_REVISION y ser una fase que el plan marca para aprobación del cliente. |

  @HU-11 @excepcion
  Escenario: HU-11 Se agotaron las 2 rondas de ajuste
    Dado que actúo como Cliente
    Cuando se agotaron las 2 rondas de ajuste
    Entonces la respuesta del sistema es: La opción "Ajuste" se deshabilita: "Ya usaste las 2 rondas; un nuevo cambio se cotiza".

  @HU-11 @excepcion
  Escenario: HU-11 Vence el plazo sin respuesta
    Dado que actúo como Cliente
    Cuando Vence el plazo sin respuesta
    Entonces la respuesta del sistema es: Recordatorio a los 2 días hábiles; al vencer, la fase se aprueba automáticamente y se registra como tal.

  @HU-11 @excepcion @HTTP-409
  Escenario: HU-11 La fase no está en revisión
    Dado que actúo como Cliente
    Cuando la fase no está en revisión
    Entonces la respuesta del sistema es: HTTP 409: "Esta fase no está esperando tu aprobación".

  @HU-11 @excepcion @HTTP-409
  Escenario: HU-11 Datos desactualizados (la fase estaba en revisión al abrir la pantalla, pero otra acción la cambió antes de responder)
    Dado que actúo como Cliente
    Cuando Datos desactualizados (la fase estaba en revisión al abrir la pantalla, pero otra acción la cambió antes de responder)
    Entonces la respuesta del sistema es: HTTP 409: "El proyecto cambió, recarga para ver lo último"; la pantalla cierra el diálogo y recarga el proyecto.

  # Como Desarrollador (Product Owner), quiero registrar una corrección sobre una fase, incluso ya aprobada, y marcarla corregida, para mostrar al cliente con transparencia lo que se está arreglando.

  @HU-12 @RN-07 @RN-16 @camino-feliz
  Escenario: HU-12 Registrar y terminar correcciones
    Dado que actúo como Desarrollador (Product Owner)
    Cuando en "Registrar trabajo" elige el tipo "Corrección"
    Y elige la fase afectada, el origen y escribe título y explicación
    Entonces se crea un paso de corrección; si la fase estaba aprobada pasa a "En corrección" y deja de sumar su porcentaje. Con el proyecto En garantía, la fase sigue aprobada y el avance sigue en 100 %: el cliente ve la corrección abierta dentro de la fase (RN-16)
    Cuando al terminar, pulsa "Marcar corregida" y escribe lo que se resolvió; la fase vuelve a sumar su porcentaje (en garantía, la corrección solo queda terminada)

  @HU-12 @validaciones
  Escenario: HU-12 Validaciones de los datos
    Dado que actúo como Desarrollador (Product Owner)
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Fase | Obligatoria; fase actual o aprobada del proyecto. |
      | Origen | Obligatorio; "Lo pidió el cliente", "La encontramos al construir" o "La encontramos en pruebas". |
      | Título | Obligatorio; 3 a 80 caracteres. |
      | Explicación | Obligatoria; 20 a 400 caracteres. |
      | Qué se resolvió | Obligatorio al terminar; 20 a 500 caracteres. |

  @HU-12 @excepcion @HTTP-409
  Escenario: HU-12 Fase pendiente (aún no empieza)
    Dado que actúo como Desarrollador (Product Owner)
    Cuando Fase pendiente (aún no empieza)
    Entonces la respuesta del sistema es: HTTP 409: "Solo se corrigen fases en curso o aprobadas".

  @HU-12 @excepcion @HTTP-409
  Escenario: HU-12 Corrección ya terminada
    Dado que actúo como Desarrollador (Product Owner)
    Cuando Corrección ya terminada
    Entonces la respuesta del sistema es: HTTP 409.

  @HU-12 @excepcion @HTTP-409
  Escenario: HU-12 Datos desactualizados (otra pestaña terminó la corrección antes)
    Dado que actúo como Desarrollador (Product Owner)
    Cuando Datos desactualizados (otra pestaña terminó la corrección antes)
    Entonces la respuesta del sistema es: HTTP 409: "El proyecto cambió, recarga para ver lo último" (misma regla que HU-03).

  # Como Desarrollador (Product Owner), quiero entregar al cliente las fases que él aprueba y cerrar las que cierra el equipo, para avanzar el proyecto hasta el 100 %.

  @HU-13 @RN-08 @RN-13 @RN-16 @RN-17 @RN-31 @camino-feliz
  Escenario: HU-13 Entregar o cerrar una fase
    Dado que actúo como Desarrollador (Product Owner)
    Cuando con todos los pasos hechos, aparece "Entregar al cliente" (fases que aprueba el cliente) o "Cerrar fase" (las demás)
    Y al entregar, la fase queda En revisión con plazo de 3 días hábiles y se avisa al cliente
    Y al cerrar, la fase suma su porcentaje y empieza la siguiente
    Y al completar la última fase, el proyecto llega al 100 % y queda En garantía 30 días (solo correcciones); al terminar la garantía queda Finalizado (RN-31). Si al cumplirse los 30 días quedan correcciones abiertas, sigue En garantía hasta que se termine la última y entonces queda Finalizado

  @HU-13 @validaciones
  Escenario: HU-13 Validaciones de los datos
    Dado que actúo como Desarrollador (Product Owner)
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Pasos | Todos los pasos de la fase en estado HECHO (los quitados con un cambio de plan no cuentan). |
      | Correcciones | Ninguna corrección abierta en esa fase (las de otras fases no bloquean, RN-16). |

  @HU-13 @excepcion
  Escenario: HU-13 Quedan pasos pendientes
    Dado que actúo como Desarrollador (Product Owner)
    Cuando Quedan pasos pendientes
    Entonces la respuesta del sistema es: El botón está deshabilitado: "Faltan N pasos por terminar".

  @HU-13 @excepcion @HTTP-409
  Escenario: HU-13 La fase tiene correcciones abiertas
    Dado que actúo como Desarrollador (Product Owner)
    Cuando la fase tiene correcciones abiertas
    Entonces la respuesta del sistema es: HTTP 409: "Termina las correcciones antes de entregar".

  @HU-13 @excepcion @HTTP-409
  Escenario: HU-13 Se intenta registrar un paso nuevo en un proyecto en garantía
    Dado que actúo como Desarrollador (Product Owner)
    Cuando se intenta registrar un paso nuevo en un proyecto en garantía
    Entonces la respuesta del sistema es: HTTP 409: "En garantía solo se registran correcciones".

  @HU-13 @excepcion @HTTP-409
  Escenario: HU-13 Se intenta registrar una corrección nueva con los 30 días de garantía ya cumplidos (el proyecto sigue En garantía solo por correcciones abiertas)
    Dado que actúo como Desarrollador (Product Owner)
    Cuando se intenta registrar una corrección nueva con los 30 días de garantía ya cumplidos (el proyecto sigue En garantía solo por correcciones abiertas)
    Entonces la respuesta del sistema es: HTTP 409: "La garantía ya terminó; solo se terminan las correcciones abiertas".

  @HU-13 @excepcion @HTTP-409
  Escenario: HU-13 Datos desactualizados (la fase estaba en curso al abrir la pantalla, pero otra acción la cambió antes de entregarla o cerrarla)
    Dado que actúo como Desarrollador (Product Owner)
    Cuando Datos desactualizados (la fase estaba en curso al abrir la pantalla, pero otra acción la cambió antes de entregarla o cerrarla)
    Entonces la respuesta del sistema es: HTTP 409: "El proyecto cambió, recarga para ver lo último"; la pantalla recarga el proyecto.
