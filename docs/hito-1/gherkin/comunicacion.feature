# language: es
# Generado a partir de ../03-historias-usuario.md (fuente de verdad), con sus textos y códigos HTTP.

Característica: Comunicación

  # Como cliente, quiero enviar un mensaje al desarrollador (Product Owner) desde mi proyecto, para resolver dudas sin agendar una reunión.

  @HU-14 @RN-07 @RN-14 @camino-feliz
  Escenario: HU-14 Enviar mensajes sobre un proyecto
    Dado que actúo como Cliente / desarrollador (Product Owner)
    Cuando el cliente pulsa "Enviar mensaje" en el detalle del proyecto
    Y escribe tema y mensaje y envía
    Y el desarrollador (Product Owner) recibe la notificación y responde en el mismo hilo
    Y Durante los 5 minutos siguientes a enviarlo, el autor puede editar su mensaje; queda marcado "Editado" y el texto anterior queda en la auditoría. Los mensajes no se borran

  @HU-14 @validaciones
  Escenario: HU-14 Validaciones de los datos
    Dado que actúo como Cliente / desarrollador (Product Owner)
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Tema | Obligatorio cuando escribe el cliente, de la lista: Pregunta sobre el avance, Idea o cambio para el proyecto, Envío de información, Reportar un problema, Otro. El desarrollador (Product Owner) responde en el mismo hilo, sin tema (D-41). |
      | Mensaje | Obligatorio; 10 a 1000 caracteres. |
      | Edición | Solo el autor y solo durante 5 minutos desde el envío. |

  @HU-14 @excepcion @HTTP-409
  Escenario: HU-14 Proyecto pausado, finalizado o cancelado (solo se escribe con el proyecto activo o en garantía, RN-14)
    Dado que actúo como Cliente / desarrollador (Product Owner)
    Cuando Proyecto pausado, finalizado o cancelado (solo se escribe con el proyecto activo o en garantía, RN-14)
    Entonces la respuesta del sistema es: El botón se oculta y el hilo queda en solo lectura; por API HTTP 409: "Este proyecto no recibe mensajes en su estado actual".

  @HU-14 @excepcion @HTTP-409
  Escenario: HU-14 Edita después de 5 minutos
    Dado que actúo como Cliente / desarrollador (Product Owner)
    Cuando edita después de 5 minutos
    Entonces la respuesta del sistema es: La opción "Editar" desaparece; por API HTTP 409: "Ya no puedes editar este mensaje".

  @HU-14 @excepcion @HTTP-403
  Escenario: HU-14 Edita un mensaje de otra persona
    Dado que actúo como Cliente / desarrollador (Product Owner)
    Cuando edita un mensaje de otra persona
    Entonces la respuesta del sistema es: HTTP 403.

  @HU-14 @excepcion @HTTP-404
  Escenario: HU-14 No es el dueño del proyecto
    Dado que actúo como Cliente / desarrollador (Product Owner)
    Cuando no es el dueño del proyecto
    Entonces la respuesta del sistema es: HTTP 404.

  # Como cliente, quiero pedir una reunión proponiendo uno o dos horarios, para hablar con el equipo cuando lo necesite.

  @HU-15 @RN-01 @RN-14 @RN-15 @camino-feliz
  Escenario: HU-15 Solicitar una reunión de seguimiento
    Dado que actúo como Cliente
    Cuando desde el proyecto pulsa "Solicitar reunión"
    Y elige el motivo, explica la razón, la modalidad y una o dos opciones de día y hora
    Y envía; la solicitud queda Pendiente, asociada automáticamente a la fase en curso del proyecto, y el desarrollador (Product Owner) recibe el aviso

  @HU-15 @validaciones
  Escenario: HU-15 Validaciones de los datos
    Dado que actúo como Cliente
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Motivo | Obligatorio; lista: Revisar el avance, Cambio en los requerimientos, Duda técnica, Reportar un error, Otro. |
      | Razón | Obligatoria; 20 a 500 caracteres. |
      | Modalidad | Obligatoria; PRESENCIAL o VIRTUAL. |
      | Opción 1 (día y hora) | Obligatoria; día hábil futuro; hora de inicio 8–11 o 14–17 (hora de Colombia, RN-01). |
      | Opción 2 | Opcional; mismas reglas y distinta de la opción 1. |
      | Proyecto | Activo y con el plan aprobado (RN-14). La fase no la elige el cliente: el sistema guarda la fase en curso. |

  @HU-15 @excepcion @HTTP-409
  Escenario: HU-15 Ya hay una solicitud pendiente
    Dado que actúo como Cliente
    Cuando Ya hay una solicitud pendiente
    Entonces la respuesta del sistema es: HTTP 409: "Ya tienes una solicitud de reunión en espera para este proyecto".

  @HU-15 @excepcion @HTTP-409
  Escenario: HU-15 El plan aún no está aprobado
    Dado que actúo como Cliente
    Cuando el plan aún no está aprobado
    Entonces la respuesta del sistema es: El botón no aparece; por API HTTP 409: "Podrás pedir reuniones de seguimiento cuando apruebes el plan de trabajo".

  @HU-15 @excepcion
  Escenario: HU-15 Opciones iguales
    Dado que actúo como Cliente
    Cuando Opciones iguales
    Entonces la respuesta del sistema es: "Las dos opciones deben ser distintas".

  # Como Desarrollador (Product Owner), quiero programar una solicitud eligiendo uno de los horarios propuestos o rechazarla, para atender a tiempo al cliente.

  @HU-16 @RN-12 @RN-15 @camino-feliz
  Escenario: HU-16 Programar o rechazar solicitudes de reunión
    Dado que actúo como Desarrollador (Product Owner) / Administrador
    Cuando abre la solicitud pendiente
    Y elige una de las opciones y, si es virtual, el enlace
    Y la solicitud queda Programada y el cliente recibe correo
    Y O pulsa "Rechazar" y escribe el motivo
    Y el administrador ve todas las solicitudes en "Solicitudes de reunión" y también puede programarlas, rechazarlas o cancelarlas
    Y después de la reunión, el desarrollador (Product Owner) llena el resumen: qué se habló, qué pidió el cliente y el siguiente paso. Al enviarlo, la solicitud queda Atendida y el resumen no se edita; lo ven el administrador y el cliente (D-42)

  @HU-16 @validaciones
  Escenario: HU-16 Validaciones de los datos
    Dado que actúo como Desarrollador (Product Owner) / Administrador
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Horario | Obligatorio; una de las opciones propuestas (radio). |
      | Enlace | Obligatorio si es virtual; URL http(s). |
      | Motivo de rechazo | Obligatorio al rechazar; 15 a 300 caracteres. |
      | Resumen de la reunión | Obligatorio al cerrarla; 30 a 1000 caracteres. |
      | Qué pidió el cliente | Obligatorio al cerrarla; 20 a 600 caracteres. |
      | Siguiente paso | Obligatorio al cerrarla; lista: "Nada, solo información", "Lo hacemos dentro del plan", "Proponer un cambio de plan". |

  @HU-16 @excepcion @HTTP-409
  Escenario: HU-16 La opción ya pasó o choca con otra cita
    Dado que actúo como Desarrollador (Product Owner) / Administrador
    Cuando la opción ya pasó o choca con otra cita
    Entonces la respuesta del sistema es: HTTP 409: "Ese horario ya no está disponible, propón otro o rechaza".

  @HU-16 @excepcion @HTTP-409
  Escenario: HU-16 Resumen antes de la hora programada
    Dado que actúo como Desarrollador (Product Owner) / Administrador
    Cuando Resumen antes de la hora programada
    Entonces la respuesta del sistema es: HTTP 409: "La reunión aún no ha ocurrido".

  @HU-16 @excepcion @HTTP-409
  Escenario: HU-16 La reunión ya tiene su resumen o no está programada
    Dado que actúo como Desarrollador (Product Owner) / Administrador
    Cuando la reunión ya tiene su resumen o no está programada
    Entonces la respuesta del sistema es: HTTP 409: "Esta reunión ya no se puede cerrar".

  # Como usuario, quiero recibir avisos por correo y dentro de la plataforma, para enterarme de los cambios sin estar revisando.

  @HU-24 @RN-12 @RN-17 @camino-feliz
  Escenario: HU-24 Recibir notificaciones
    Dado que actúo como Todos los usuarios
    Cuando Ocurre un evento (cita confirmada, paso hecho, fase por revisar, mensaje)
    Entonces el sistema crea la notificación y encola el correo
    Cuando el usuario ve el contador en la campana, abre la lista y la marca como leída

  @HU-24 @validaciones
  Escenario: HU-24 Validaciones de los datos
    Dado que actúo como Todos los usuarios
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Notificación | Pertenece al usuario en sesión. |

  @HU-24 @excepcion
  Escenario: HU-24 Falla el servidor de correo
    Dado que actúo como Todos los usuarios
    Cuando falla el servidor de correo
    Entonces la respuesta del sistema es: Hasta 3 reintentos; la notificación interna se muestra igual.
