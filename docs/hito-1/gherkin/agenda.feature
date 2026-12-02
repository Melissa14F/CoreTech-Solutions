# language: es
# Generado a partir de ../03-historias-usuario.md (fuente de verdad), con sus textos y códigos HTTP.

Característica: Agenda y citas

  # Como cliente registrado, quiero agendar una cita eligiendo un servicio, una fecha y una hora en un calendario y describiendo lo que necesito, para reunirme con CoreTech y presentar los requerimientos de mi proyecto.

  @HU-01 @RN-01 @RN-02 @RN-03 @RN-23 @camino-feliz
  Escenario: HU-01 Agendar cita con la empresa
    Dado que actúo como Cliente
    Cuando el cliente pulsa "Agendar cita" desde su inicio o desde un servicio del catálogo
    Y elige el servicio (paso 1 de 3)
    Y indica el país donde vive (y la zona horaria si el país tiene varias)
    Entonces el sistema muestra el calendario del mes en su hora local y el cliente puede avanzar al mes siguiente
    Cuando elige el día
    Entonces el sistema muestra las horas libres de ese día en su hora y, si vive fuera de Colombia, el equivalente en hora de Colombia
    Cuando elige la hora y la modalidad (presencial o virtual) y escribe la descripción de su necesidad (paso 2 de 3)
    Y revisa el resumen y confirma (paso 3 de 3). Al final de la confirmación ve un aviso informativo: para agendar la cita deberá pagarla antes (el pago todavía no se hace en el portal; la pasarela de pagos es alcance futuro)
    Entonces el sistema crea la cita en estado Pendiente con un código (C-NNNN), guarda el instante con el país y la zona del cliente, bloquea la franja, envía un correo de confirmación y muestra la pantalla "Cita registrada"

  @HU-01 @validaciones
  Escenario: HU-01 Validaciones de los datos
    Dado que actúo como Cliente
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Servicio | Obligatorio; un servicio visible del catálogo (radio). |
      | País donde vive | Obligatorio; de la lista; por defecto Colombia. |
      | Zona horaria | Obligatoria solo si el país tiene varias (Estados Unidos, México, Brasil, Canadá, España, Australia); zona IANA de la lista. |
      | Fecha | Obligatoria; formato AAAA-MM-DD; día con horas libres en la zona del cliente; en Colombia, día hábil no festivo entre +24 h y +30 días (RN-01). |
      | Hora | Obligatoria; franja de 1 h que en Colombia inicia entre 08:00–11:00 o 14:00–17:00; se guarda como instante junto con la zona horaria del cliente y se muestra en su hora local y en la de Colombia; ≥ ahora + 24 h. |
      | Modalidad | Obligatoria; PRESENCIAL o VIRTUAL. |
      | Descripción de la necesidad | Obligatoria; texto de 20 a 500 caracteres; se eliminan espacios al inicio y al final. |

  @HU-01 @excepcion @HTTP-409
  Escenario: HU-01 La franja fue tomada por otro cliente mientras confirmaba
    Dado que actúo como Cliente
    Cuando la franja fue tomada por otro cliente mientras confirmaba
    Entonces la respuesta del sistema es: HTTP 409: "La hora que elegiste ya no está disponible, elige otra". Vuelve al paso 2 conservando servicio y descripción.

  @HU-01 @excepcion @HTTP-422
  Escenario: HU-01 La fecha está a menos de 24 h, a más de 30 días, en fin de semana o festivo
    Dado que actúo como Cliente
    Cuando la fecha está a menos de 24 h, a más de 30 días, en fin de semana o festivo
    Entonces la respuesta del sistema es: HTTP 422: "Las citas se agendan de lunes a viernes, con mínimo 24 horas y máximo 30 días de anticipación".

  @HU-01 @excepcion @HTTP-409
  Escenario: HU-01 El cliente ya tiene una cita a esa misma hora
    Dado que actúo como Cliente
    Cuando el cliente ya tiene una cita a esa misma hora
    Entonces la respuesta del sistema es: La hora aparece marcada "Ya tienes una cita"; si se fuerza por la API, HTTP 409 con ese mismo mensaje.

  @HU-01 @excepcion
  Escenario: HU-01 Descripción con menos de 20 caracteres
    Dado que actúo como Cliente
    Cuando descripción con menos de 20 caracteres
    Entonces la respuesta del sistema es: No envía el formulario: "Cuéntanos un poco más (mínimo 20 caracteres)".

  @HU-01 @excepcion
  Escenario: HU-01 Cambia el país o la zona después de elegir día y hora
    Dado que actúo como Cliente
    Cuando cambia el país o la zona después de elegir día y hora
    Entonces la respuesta del sistema es: Se borran el día y la hora elegidos y el calendario se vuelve a mostrar en la nueva zona.

  @HU-01 @excepcion
  Escenario: HU-01 En su zona, la hora cae en otro día (por ejemplo, Australia)
    Dado que actúo como Cliente
    Cuando en su zona, la hora cae en otro día (por ejemplo, Australia)
    Entonces la respuesta del sistema es: La hora aparece en el día local correcto y se indica el día y la hora de Colombia.

  @HU-01 @excepcion @HTTP-404
  Escenario: HU-01 El servicio fue ocultado antes de confirmar
    Dado que actúo como Cliente
    Cuando el servicio fue ocultado antes de confirmar
    Entonces la respuesta del sistema es: HTTP 404: "Este servicio ya no está disponible" y regresa al paso 1.

  @HU-01 @excepcion
  Escenario: HU-01 Falla el envío del correo
    Dado que actúo como Cliente
    Cuando falla el envío del correo
    Entonces la respuesta del sistema es: La cita se guarda igual; el correo queda en la cola de reintentos (RNF-13).

  # Como cliente, quiero ver mis citas y cancelar las que siguen pendientes, para liberar el horario si ya no puedo asistir.

  @HU-08 @RN-03 @RN-11 @camino-feliz
  Escenario: HU-08 Consultar y cancelar mis citas
    Dado que actúo como Cliente
    Cuando el cliente abre "Mis citas" y filtra por próximas, atendidas o canceladas
    Y en una cita Pendiente pulsa "Cancelar" y confirma en el diálogo
    Y la cita pasa a Cancelada, la franja queda libre y se envía correo

  @HU-08 @validaciones
  Escenario: HU-08 Validaciones de los datos
    Dado que actúo como Cliente
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Cita | Obligatoria; del cliente en sesión y en estado PENDIENTE. |
      | Motivo | Opcional; si lo escribe, de 15 a 300 caracteres. |

  @HU-08 @excepcion @HTTP-409
  Escenario: HU-08 La cita ya fue confirmada
    Dado que actúo como Cliente
    Cuando la cita ya fue confirmada
    Entonces la respuesta del sistema es: El botón no aparece; por API HTTP 409: "Esta cita ya fue confirmada, escríbenos para reprogramarla".

  @HU-08 @excepcion @HTTP-404
  Escenario: HU-08 La cita es de otro cliente
    Dado que actúo como Cliente
    Cuando la cita es de otro cliente
    Entonces la respuesta del sistema es: HTTP 404.

  # Como administrador, quiero asignar o reasignar el equipo que atenderá cada cita y cancelarla si es necesario, para repartir la carga entre los equipos.

  @HU-09 @RN-02 @RN-05 @RN-11 @RN-23 @camino-feliz
  Escenario: HU-09 Asignar equipo a una cita y administrar citas
    Dado que actúo como Administrador
    Cuando el administrador abre "Citas", filtra las pendientes sin equipo; para clientes en el exterior ve su país y la hora local junto a la de Colombia
    Y pulsa "Asignar equipo", elige el equipo (ve su carga) y escribe una nota opcional
    Y confirma; el desarrollador (Product Owner) recibe la cita en su bandeja
    Y Para cancelar, escribe el motivo; el cliente recibe correo
    Y en las citas atendidas abre "Ver cuestionario" para leer lo que registró el desarrollador (Product Owner)

  @HU-09 @validaciones
  Escenario: HU-09 Validaciones de los datos
    Dado que actúo como Administrador
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Equipo | Obligatorio; equipo activo (radio). |
      | Nota para el desarrollador (Product Owner) | Opcional; máximo 300 caracteres. |
      | Motivo de cancelación | Obligatorio al cancelar; 15 a 300 caracteres. |

  @HU-09 @excepcion @HTTP-409
  Escenario: HU-09 La cita ya está atendida o cancelada
    Dado que actúo como Administrador
    Cuando la cita ya está atendida o cancelada
    Entonces la respuesta del sistema es: HTTP 409: "Esta cita ya no se puede modificar".

  @HU-09 @excepcion @HTTP-422
  Escenario: HU-09 Equipo desactivado
    Dado que actúo como Administrador
    Cuando Equipo desactivado
    Entonces la respuesta del sistema es: No aparece en la lista; por API HTTP 422.

  # Como Desarrollador (Product Owner), quiero confirmar las citas que me asignan y, después de la reunión, registrar un cuestionario sobre la cita y el cliente, para que el administrador y mi equipo tengan la información para crear el proyecto.

  @HU-10 @RN-12 @RN-23 @RN-24 @camino-feliz
  Escenario: HU-10 Confirmar las citas y llenar el cuestionario de la reunión
    Dado que actúo como Desarrollador (Product Owner)
    Cuando el desarrollador (Product Owner) abre "Citas y reuniones"; cada cita muestra la hora de Colombia y, si el cliente vive fuera, su país y hora local
    Y en una cita Pendiente pulsa "Confirmar"; si es virtual, pega el enlace de la reunión
    Y la cita pasa a Confirmada y el cliente recibe el enlace por correo
    Y Pasada la reunión, pulsa "Llenar cuestionario" y registra resumen, descripción del cliente, presupuesto aproximado, idioma, urgencia y, si la dio, la fecha deseada
    Y al enviarlo, la cita queda Atendida y el cuestionario queda visible para el administrador y el desarrollador (Product Owner) del equipo

  @HU-10 @validaciones
  Escenario: HU-10 Validaciones de los datos
    Dado que actúo como Desarrollador (Product Owner)
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Enlace de reunión | Obligatorio si es VIRTUAL; URL http(s) válida; máximo 255. |
      | Nota para el cliente | Opcional; máximo 300 caracteres. |
      | Resumen de la reunión | Obligatorio; 30 a 1000 caracteres. |
      | Descripción del cliente | Obligatoria; 30 a 600 caracteres. |
      | Presupuesto aproximado | Obligatorio; lista: menos de $5 M, $5–15 M, $15–30 M, más de $30 M o aún no lo define (COP). |
      | Fecha deseada de entrega | Opcional; texto de máximo 60 caracteres, como la dijo el cliente. |
      | Idioma preferido | Obligatorio; Español, Inglés, Portugués u Otro. |
      | Nivel de urgencia | Obligatorio; Baja, Media o Alta (radio). |

  @HU-10 @excepcion
  Escenario: HU-10 Cita virtual sin enlace
    Dado que actúo como Desarrollador (Product Owner)
    Cuando Cita virtual sin enlace
    Entonces la respuesta del sistema es: "Las citas virtuales necesitan el enlace de la reunión".

  @HU-10 @excepcion
  Escenario: HU-10 Cuestionario incompleto
    Dado que actúo como Desarrollador (Product Owner)
    Cuando Cuestionario incompleto
    Entonces la respuesta del sistema es: No se envía: "Completa el cuestionario: faltan datos" y se marcan los campos.

  @HU-10 @excepcion @HTTP-409
  Escenario: HU-10 Cuestionario antes de la hora de la cita
    Dado que actúo como Desarrollador (Product Owner)
    Cuando Cuestionario antes de la hora de la cita
    Entonces la respuesta del sistema es: HTTP 409: "La cita aún no ha ocurrido".

  @HU-10 @excepcion @HTTP-409
  Escenario: HU-10 La cita ya tiene cuestionario
    Dado que actúo como Desarrollador (Product Owner)
    Cuando la cita ya tiene cuestionario
    Entonces la respuesta del sistema es: HTTP 409: "Esta cita ya tiene su cuestionario"; solo se puede consultar.

  @HU-10 @excepcion @HTTP-403
  Escenario: HU-10 La cita no es de su equipo
    Dado que actúo como Desarrollador (Product Owner)
    Cuando la cita no es de su equipo
    Entonces la respuesta del sistema es: HTTP 403.
