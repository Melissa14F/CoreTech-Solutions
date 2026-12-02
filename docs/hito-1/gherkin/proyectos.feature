# language: es
# Generado a partir de ../03-historias-usuario.md (fuente de verdad), con sus textos y códigos HTTP.

Característica: Proyectos y planificación

  # Como administrador, quiero convertir una cita atendida en un proyecto y asignarle un equipo, para que el desarrollador (Product Owner) empiece a trabajar y el cliente pueda seguir el avance.

  @HU-02 @RN-04 @RN-05 @RN-06 @RN-24 @RN-27 @camino-feliz
  Escenario: HU-02 Crear proyecto desde una cita atendida y asignar equipo
    Dado que actúo como Administrador
    Cuando el administrador abre "Crear proyecto" (o "Crear proyecto" desde una cita Atendida)
    Y elige la cita atendida
    Entonces el sistema carga cliente, servicio y el cuestionario del desarrollador (Product Owner): resumen, urgencia, presupuesto, entrega deseada e idioma
    Cuando escribe nombre y alcance, y define fecha de inicio y fecha estimada de entrega
    Y elige el equipo
    Entonces el sistema muestra los proyectos activos de cada equipo y deshabilita los que tienen 3
    Cuando confirma
    Entonces el sistema crea el proyecto (código P-NNNN) en estado Activo, 0 %, con su plan de trabajo en borrador copiado de la plantilla de fases del servicio (RN-27). El trabajo empieza cuando el cliente aprueba el plan (HU-28, HU-29)
    Y se notifica al cliente y al desarrollador (Product Owner) y se registra en auditoría

  @HU-02 @validaciones
  Escenario: HU-02 Validaciones de los datos
    Dado que actúo como Administrador
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Cita | Obligatoria; estado ATENDIDA y sin proyecto asociado. |
      | Nombre | Obligatorio; 5 a 60 caracteres. |
      | Alcance | Obligatorio; 20 a 600 caracteres. |
      | Fecha de inicio | Obligatoria; fecha ≥ hoy. |
      | Fecha estimada de entrega | Obligatoria; fecha ≥ inicio + 14 días. Es una fecha inicial: la definitiva es la que el desarrollador (Product Owner) registra en la cotización (HU-28). |
      | Equipo | Obligatorio; equipo activo con menos de 3 proyectos activos (radio). |

  @HU-02 @excepcion @HTTP-422
  Escenario: HU-02 El servicio de la cita no tiene una plantilla de fases válida (RN-28)
    Dado que actúo como Administrador
    Cuando el servicio de la cita no tiene una plantilla de fases válida (RN-28)
    Entonces la respuesta del sistema es: HTTP 422: "Completa la plantilla de fases de este servicio antes de crear el proyecto".

  @HU-02 @excepcion @HTTP-409
  Escenario: HU-02 La cita ya tiene un proyecto
    Dado que actúo como Administrador
    Cuando la cita ya tiene un proyecto
    Entonces la respuesta del sistema es: HTTP 409: "Esta cita ya se convirtió en el proyecto P-…". No se crea otro.

  @HU-02 @excepcion @HTTP-409
  Escenario: HU-02 La cita no está Atendida
    Dado que actúo como Administrador
    Cuando la cita no está Atendida
    Entonces la respuesta del sistema es: HTTP 409: "Solo una cita atendida puede convertirse en proyecto".

  @HU-02 @excepcion @HTTP-409
  Escenario: HU-02 El equipo llegó a 3 proyectos activos (incluso por una asignación simultánea)
    Dado que actúo como Administrador
    Cuando el equipo llegó a 3 proyectos activos (incluso por una asignación simultánea)
    Entonces la respuesta del sistema es: HTTP 409: "El equipo ya tiene 3 proyectos activos, elige otro". La transacción se revierte.

  @HU-02 @excepcion
  Escenario: HU-02 Entrega antes de inicio + 14 días
    Dado que actúo como Administrador
    Cuando Entrega antes de inicio + 14 días
    Entonces la respuesta del sistema es: "La entrega debe ser al menos 2 semanas después del inicio".

  # Como administrador, quiero editar, reasignar, pausar, reanudar o cancelar proyectos, para mantener al día la cartera de proyectos.

  @HU-17 @RN-05 @RN-13 @RN-29 @camino-feliz
  Escenario: HU-17 Gestionar proyectos
    Dado que actúo como Administrador
    Cuando abre "Proyectos" y filtra por estado (activos, en riesgo —entrega vencida o a 5 días hábiles o menos con avance menor al 80 %, 7 días hábiles sin pasos registrados o plan enviado sin respuesta por más de 3 días hábiles—, plan por aprobar, pausados, en garantía, finalizados, cancelados) o por equipo
    Y elige la acción en el proyecto
    Y Para pausar o cancelar escribe el motivo
    Entonces el sistema guarda, notifica al cliente y al equipo y registra en auditoría

  @HU-17 @validaciones
  Escenario: HU-17 Validaciones de los datos
    Dado que actúo como Administrador
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Nombre / alcance / fechas / equipo | Mismas reglas de HU-02. La fecha de entrega depende del estado del plan (D-33): en borrador o con ajustes pedidos cambia de una vez; con el plan enviado no se cambia (HTTP 409 "El plan está enviado al cliente; espera su respuesta para cambiar la entrega"); con el plan aprobado se crea un cambio CAMBIAR_FECHA ya autorizado, con motivo de 20 a 500 caracteres, que el cliente acepta o no (HU-30). |
      | Motivo | Obligatorio al pausar o cancelar; 10 a 300 caracteres. |

  @HU-17 @excepcion @HTTP-409
  Escenario: HU-17 Reasignar a un equipo con 3 activos
    Dado que actúo como Administrador
    Cuando Reasignar a un equipo con 3 activos
    Entonces la respuesta del sistema es: HTTP 409: "El equipo ya tiene 3 proyectos activos".

  @HU-17 @excepcion
  Escenario: HU-17 Reanudar un proyecto cuya propuesta venció o fue rechazada
    Dado que actúo como Administrador
    Cuando Reanudar un proyecto cuya propuesta venció o fue rechazada
    Entonces la respuesta del sistema es: El administrador elige el equipo (el mismo u otro con cupo); el proyecto vuelve a Activo, el plan vuelve a Borrador y el desarrollador (Product Owner) lo revisa y lo reenvía (RN-29).

  @HU-17 @excepcion
  Escenario: HU-17 Propuesta vencida o rechazada hace 30 días calendario sin respuesta del cliente
    Dado que actúo como Administrador
    Cuando Propuesta vencida o rechazada hace 30 días calendario sin respuesta del cliente
    Entonces la respuesta del sistema es: El sistema avisa al administrador para que cancele el proyecto con su motivo; el proyecto no se borra (RN-29).

  @HU-17 @excepcion @HTTP-409
  Escenario: HU-17 Proyecto finalizado
    Dado que actúo como Administrador
    Cuando Proyecto finalizado
    Entonces la respuesta del sistema es: Solo lectura: HTTP 409.

  # Como administrador, quiero definir las fases y pasos de partida de cada servicio y cuáles aprueba el cliente, para que cada proyecto nazca con un plan que se ajuste al tipo de trabajo.

  @HU-27 @RN-27 @RN-28 @camino-feliz
  Escenario: HU-27 Mantener la plantilla de fases de cada servicio
    Dado que actúo como Administrador
    Cuando el administrador abre "Plantillas de fases" y elige un servicio de la lista; ve sus fases, pasos y cuántas aprueba el cliente
    Y agrega, renombra, reordena o quita fases y pasos, escribe qué es cada fase en lenguaje sencillo y marca las que aprueba el cliente
    Y el resumen muestra en vivo el número de fases, el valor de cada una, el total de pasos y cuántas aprueba el cliente
    Y pulsa "Guardar plantilla"
    Entonces el sistema valida RN-28 y la guarda en una sola transacción
    Cuando los proyectos que se creen desde ese momento usan la nueva plantilla; los existentes conservan su propio plan. Queda en auditoría

  @HU-27 @validaciones
  Escenario: HU-27 Validaciones de los datos
    Dado que actúo como Administrador
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Fases | Obligatorias; de 2 a 8; nombres distintos dentro del servicio. |
      | Nombre de la fase | Obligatorio; 3 a 60 caracteres. |
      | Qué es | Opcional; máximo 140 caracteres; lenguaje sencillo. |
      | La aprueba el cliente | Casilla; al menos una fase marcada. |
      | Pasos | Obligatorios; de 1 a 12 por fase. |
      | Título del paso | Obligatorio; 3 a 80 caracteres. |
      | Explicación del paso | Opcional; máximo 160 caracteres. |

  @HU-27 @excepcion
  Escenario: HU-27 Menos de 2 o más de 8 fases
    Dado que actúo como Administrador
    Cuando Menos de 2 o más de 8 fases
    Entonces la respuesta del sistema es: No guarda: "El plan necesita al menos 2 fases" / "El plan puede tener máximo 8 fases"; la base de datos también lo rechaza al confirmar (RN-28).

  @HU-27 @excepcion
  Escenario: HU-27 Ninguna fase la aprueba el cliente
    Dado que actúo como Administrador
    Cuando Ninguna fase la aprueba el cliente
    Entonces la respuesta del sistema es: No guarda: "Marca al menos una fase que apruebe el cliente".

  @HU-27 @excepcion
  Escenario: HU-27 Una fase sin nombre o sin pasos
    Dado que actúo como Administrador
    Cuando una fase sin nombre o sin pasos
    Entonces la respuesta del sistema es: Lista de errores arriba: "Fase N: completa el nombre y los pasos".

  @HU-27 @excepcion @HTTP-422
  Escenario: HU-27 Dos fases con el mismo nombre
    Dado que actúo como Administrador
    Cuando dos fases con el mismo nombre
    Entonces la respuesta del sistema es: HTTP 422: "Ya hay una fase con ese nombre en este servicio".

  @HU-27 @excepcion
  Escenario: HU-27 Sale con cambios sin guardar
    Dado que actúo como Administrador
    Cuando Sale con cambios sin guardar
    Entonces la respuesta del sistema es: Pregunta si quiere descartarlos; "Deshacer cambios" vuelve a la última versión guardada.

  # Como desarrollador (Product Owner) del equipo asignado, quiero ajustar el plan copiado de la plantilla y registrar la cotización, para enviarle al cliente una propuesta que refleje lo que se habló en la cita.

  @HU-28 @RN-05 @RN-27 @RN-28 @RN-29 @camino-feliz
  Escenario: HU-28 Ajustar el plan de trabajo y la cotización
    Dado que actúo como Desarrollador (Product Owner) / Administrador
    Cuando el desarrollador (Product Owner) o el administrador abre el plan del proyecto nuevo, en estado Borrador, con las fases copiadas de la plantilla y la cita de origen
    Y agrega, renombra, reordena o quita fases y pasos y marca cuáles aprueba el cliente; el resumen recalcula el valor de cada fase
    Y Registra la cotización: valor, fecha estimada de entrega y qué incluye y qué no
    Y pulsa "Enviar a [cliente]"; revisa el resumen (fases, cuántas aprueba el cliente, valor y entrega) y confirma
    Y el plan pasa a Enviado: el cliente tiene 3 días hábiles para responder y, si no lo hace, la propuesta vence a los 10 días hábiles. El cliente recibe correo y notificación
    Y Mientras el cliente responde, el plan se ve en solo lectura con el plazo, la fecha de vencimiento y la opción "Recordar a [cliente]"

  @HU-28 @validaciones
  Escenario: HU-28 Validaciones de los datos
    Dado que actúo como Desarrollador (Product Owner) / Administrador
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Fases y pasos | Mismas reglas de HU-27 (RN-28). |
      | Valor del proyecto | Obligatorio para enviar; número entero en COP entre 1.000.000 y 200.000.000 (límite contra errores de digitación, RN-29). |
      | Fecha estimada de entrega | Obligatoria; ≥ fecha de inicio + 14 días. |
      | Qué incluye y qué no | Obligatorio para enviar; 20 a 600 caracteres. |

  @HU-28 @excepcion
  Escenario: HU-28 El plan no cumple RN-28
    Dado que actúo como Desarrollador (Product Owner) / Administrador
    Cuando el plan no cumple RN-28
    Entonces la respuesta del sistema es: No se envía: lista de errores por fase; la base de datos también rechaza el envío.

  @HU-28 @excepcion @HTTP-422
  Escenario: HU-28 Falta la cotización
    Dado que actúo como Desarrollador (Product Owner) / Administrador
    Cuando Falta la cotización
    Entonces la respuesta del sistema es: HTTP 422: "Completa el valor y lo que incluye antes de enviar el plan".

  @HU-28 @excepcion
  Escenario: HU-28 La entrega queda a menos de 2 semanas del inicio
    Dado que actúo como Desarrollador (Product Owner) / Administrador
    Cuando la entrega queda a menos de 2 semanas del inicio
    Entonces la respuesta del sistema es: "La entrega debe ser al menos 2 semanas después del inicio".

  @HU-28 @excepcion @HTTP-403
  Escenario: HU-28 Otro usuario no es el desarrollador (Product Owner) del equipo ni administrador
    Dado que actúo como Desarrollador (Product Owner) / Administrador
    Cuando otro usuario no es el desarrollador (Product Owner) del equipo ni administrador
    Entonces la respuesta del sistema es: HTTP 403; queda en auditoría.

  @HU-28 @excepcion @HTTP-409
  Escenario: HU-28 El plan ya fue enviado o aprobado
    Dado que actúo como Desarrollador (Product Owner) / Administrador
    Cuando el plan ya fue enviado o aprobado
    Entonces la respuesta del sistema es: Solo lectura: "Enviaste el plan a [cliente]; si pide ajustes, vuelve a ti con sus comentarios para que lo ajustes y lo reenvíes" (estado AJUSTES_PEDIDOS). Por API, cambiar fases o pasos de un plan enviado, rechazado o vencido: HTTP 409 (la base de datos también lo rechaza).

  # Como cliente, quiero revisar el plan de trabajo y la cotización de mi proyecto y aprobarlos o pedir ajustes, para saber desde el principio qué se hará, cuánto cuesta y cuándo se entrega.

  @HU-29 @RN-06 @RN-29 @camino-feliz
  Escenario: HU-29 Aprobar el plan de trabajo y la cotización
    Dado que actúo como Cliente
    Cuando el cliente recibe el aviso "Plan y cotización listos" y abre la propuesta desde "Mis proyectos"
    Y revisa las fases con sus pasos explicados, cuáles aprueba él y cuánto vale cada una
    Y revisa la cotización: valor, entrega estimada, garantía, qué incluye y qué no, y hasta cuándo puede responder
    Y pulsa "Aprobar plan y cotización", confirma la casilla "Leí el plan y estoy de acuerdo" y aprueba: el plan queda fijo y empieza la fase 1
    Y O pulsa "Pedir ajustes" y escribe qué quiere cambiar: el plan vuelve al equipo con su comentario
    Y O pulsa "Rechazar propuesta" si no quiere el plan ni la cotización, escribe el motivo y confirma: el plan queda Rechazado, el proyecto pasa a Pausado (el equipo libera su cupo) y se avisa al administrador y al desarrollador (Product Owner). El cliente recibe un correo: si no responde en 30 días calendario, el proyecto se cancelará. Si responde dentro de ese plazo, el administrador puede reanudarlo; si no, al cumplirse se avisa al administrador para que lo cancele (RN-29)
    Y en el celular, "Aprobar", "Pedir ajustes" y "Rechazar" quedan fijos en la parte inferior de la pantalla

  @HU-29 @validaciones
  Escenario: HU-29 Validaciones de los datos
    Dado que actúo como Cliente
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Confirmación | Casilla obligatoria para aprobar. |
      | Qué quieres cambiar | Obligatorio al pedir ajustes; 20 a 600 caracteres. |
      | Motivo del rechazo | Obligatorio al rechazar; 20 a 600 caracteres. |
      | Estado del plan | Debe estar ENVIADO. |

  @HU-29 @excepcion @HTTP-409
  Escenario: HU-29 El plan no está enviado (ya aprobado, vuelto al equipo, rechazado o vencido)
    Dado que actúo como Cliente
    Cuando el plan no está enviado (ya aprobado, vuelto al equipo, rechazado o vencido)
    Entonces la respuesta del sistema es: HTTP 409: "Este plan no está esperando tu respuesta".

  @HU-29 @excepcion
  Escenario: HU-29 Pasan 3 días hábiles sin respuesta
    Dado que actúo como Cliente
    Cuando Pasan 3 días hábiles sin respuesta
    Entonces la respuesta del sistema es: Se le recuerda por correo; el plan no se aprueba solo (RN-29).

  @HU-29 @excepcion
  Escenario: HU-29 Pasan 10 días hábiles sin respuesta
    Dado que actúo como Cliente
    Cuando Pasan 10 días hábiles sin respuesta
    Entonces la respuesta del sistema es: La propuesta vence: el proyecto pasa a Pausado y el equipo libera su cupo. El cliente recibe un correo: si no responde en 30 días calendario, el proyecto se cancelará. Puede pedir que se la envíen de nuevo; el administrador reanuda el proyecto y el equipo la reenvía (RN-29).

  @HU-29 @excepcion
  Escenario: HU-29 Motivo del rechazo con menos de 20 caracteres
    Dado que actúo como Cliente
    Cuando Motivo del rechazo con menos de 20 caracteres
    Entonces la respuesta del sistema es: "Cuéntanos por qué la rechazas (mínimo 20 caracteres)".

  @HU-29 @excepcion
  Escenario: HU-29 Comentario con menos de 20 caracteres
    Dado que actúo como Cliente
    Cuando Comentario con menos de 20 caracteres
    Entonces la respuesta del sistema es: "Escribe al menos 20 caracteres para que [Product Owner] te entienda".

  @HU-29 @excepcion @HTTP-404
  Escenario: HU-29 El proyecto es de otro cliente
    Dado que actúo como Cliente
    Cuando el proyecto es de otro cliente
    Entonces la respuesta del sistema es: HTTP 404 "Proyecto no encontrado" (RN-10).

  # Como desarrollador (Product Owner), quiero proponer agregar una fase, quitar una fase pendiente o cambiar solo la fecha de entrega cuando el proyecto lo necesite, para que el plan siga siendo real sin cambiar lo que el cliente ya aprobó.

  @HU-30 @RN-08 @RN-30 @camino-feliz
  Escenario: HU-30 Cambiar un plan aprobado
    Dado que actúo como Desarrollador (Product Owner) / Administrador / Cliente
    Cuando el desarrollador (Product Owner) pulsa "Proponer cambio de plan" y elige el tipo: agregar una fase (nombre, posición, pasos y si la aprueba el cliente), quitar una fase pendiente, cambiar solo la fecha de entrega o quitar un paso pendiente
    Y escribe el motivo y, salvo al quitar un paso, la nueva fecha de entrega y el valor adicional; la vista previa muestra cómo queda el plan
    Y el administrador lo ve en "Cambios de plan por autorizar" con el plan antes y después (fases, valor de cada fase, avance, entrega y valor) y lo autoriza o lo rechaza con un motivo
    Y si lo autoriza, el cliente lo ve en el detalle de su proyecto con la misma comparación y pulsa "Aceptar cambio" o "No aceptar"
    Y al aceptarlo, el cambio se aplica: la fase se agrega o se marca quitada (y se recalculan el valor de cada fase y el avance), o solo cambia la fecha de entrega. Se actualizan la fecha de entrega y el valor total del proyecto (cotización inicial más los valores adicionales aceptados); la cotización inicial no se modifica
    Y Quitar un paso pendiente: si la fase la aprueba el cliente, sigue el mismo recorrido (administrador y después cliente). Si la fase la cierra el equipo, el cambio se aplica cuando el administrador lo autoriza y al cliente se le avisa. El paso queda como Quitado (no se borra); las fases, su valor, el avance y la entrega no cambian. Agregar, renombrar o reordenar pasos pendientes no necesita autorización: lo hace el desarrollador (Product Owner) y se avisa al cliente
    Y cada paso notifica a los involucrados y queda en auditoría; mientras tanto el plan sigue igual
    Y Trabajo extra (AGREGAR_ALCANCE, D-32): cuando el cliente pidió "algo nuevo" (HU-11), el desarrollador (Product Owner) lo cotiza con este mismo recorrido: título y explicación del paso, motivo, costo (valor adicional) y nueva fecha de entrega. Al aceptarlo el cliente, se crea un paso de alcance en la fase en curso (no cuenta en el límite de 12 pasos ni en el porcentaje), se suma el costo al valor total y cambia la entrega
    Y Cambio de fecha del administrador (D-33): si el administrador cambia la entrega de un proyecto con el plan aprobado (HU-17), se crea un CAMBIAR_FECHA ya autorizado y el cliente lo acepta o no como en el paso 4

  @HU-30 @validaciones
  Escenario: HU-30 Validaciones de los datos
    Dado que actúo como Desarrollador (Product Owner) / Administrador / Cliente
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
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

  @HU-30 @excepcion @HTTP-409
  Escenario: HU-30 Ya hay un cambio abierto en el proyecto
    Dado que actúo como Desarrollador (Product Owner) / Administrador / Cliente
    Cuando Ya hay un cambio abierto en el proyecto
    Entonces la respuesta del sistema es: HTTP 409: "Este proyecto ya tiene un cambio de plan esperando respuesta".

  @HU-30 @excepcion @HTTP-409
  Escenario: HU-30 Se intenta cambiar o quitar una fase aprobada, en curso o en revisión
    Dado que actúo como Desarrollador (Product Owner) / Administrador / Cliente
    Cuando se intenta cambiar o quitar una fase aprobada, en curso o en revisión
    Entonces la respuesta del sistema es: HTTP 409: "Solo se quita una fase pendiente; las fases aprobadas no cambian" (RN-30).

  @HU-30 @excepcion @HTTP-409
  Escenario: HU-30 Se intenta quitar un paso hecho, en curso o de una fase aprobada
    Dado que actúo como Desarrollador (Product Owner) / Administrador / Cliente
    Cuando se intenta quitar un paso hecho, en curso o de una fase aprobada
    Entonces la respuesta del sistema es: HTTP 409: "Solo se quita un paso que no ha empezado" (RN-30).

  @HU-30 @excepcion @HTTP-422
  Escenario: HU-30 Quitar el paso dejaría la fase sin pasos
    Dado que actúo como Desarrollador (Product Owner) / Administrador / Cliente
    Cuando Quitar el paso dejaría la fase sin pasos
    Entonces la respuesta del sistema es: HTTP 422: "La fase debe conservar al menos un paso" (RN-28).

  @HU-30 @excepcion @HTTP-409
  Escenario: HU-30 Se intenta quitar un paso sin un cambio aceptado (por API)
    Dado que actúo como Desarrollador (Product Owner) / Administrador / Cliente
    Cuando se intenta quitar un paso sin un cambio aceptado (por API)
    Entonces la respuesta del sistema es: HTTP 409: "Para quitar un paso, propón un cambio de plan"; la base de datos también lo rechaza (tg_proteger_pasos). Quien no es el desarrollador (Product Owner) del equipo recibe 403 (D-39).

  @HU-30 @excepcion
  Escenario: HU-30 Cambio de fecha con la misma fecha de entrega
    Dado que actúo como Desarrollador (Product Owner) / Administrador / Cliente
    Cuando Cambio de fecha con la misma fecha de entrega
    Entonces la respuesta del sistema es: "Elige una fecha distinta a la entrega actual"; la base de datos también lo rechaza.

  @HU-30 @excepcion @HTTP-409
  Escenario: HU-30 El plan no está aprobado o el proyecto no está activo
    Dado que actúo como Desarrollador (Product Owner) / Administrador / Cliente
    Cuando el plan no está aprobado o el proyecto no está activo
    Entonces la respuesta del sistema es: HTTP 409: "Solo se cambia el plan de un proyecto activo con el plan aprobado".

  @HU-30 @excepcion @HTTP-422
  Escenario: HU-30 El cambio dejaría el plan fuera de 2 a 8 fases o sin fases que apruebe el cliente
    Dado que actúo como Desarrollador (Product Owner) / Administrador / Cliente
    Cuando el cambio dejaría el plan fuera de 2 a 8 fases o sin fases que apruebe el cliente
    Entonces la respuesta del sistema es: HTTP 422 con la regla incumplida (RN-28).

  @HU-30 @excepcion
  Escenario: HU-30 El cliente no acepta
    Dado que actúo como Desarrollador (Product Owner) / Administrador / Cliente
    Cuando el cliente no acepta
    Entonces la respuesta del sistema es: El cambio queda Rechazado por el cliente con su motivo y el plan sigue igual.
