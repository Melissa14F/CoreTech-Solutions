# language: es
# Generado a partir de ../03-historias-usuario.md (fuente de verdad), con sus textos y códigos HTTP.

Característica: Especialidad

  # Como administrador, quiero llevar un registro de todos mis desarrolladores con su especialidad, para saber con quién cuento y armar los equipos.

  @HU-25 @RN-25 @RN-26 @camino-feliz
  Escenario: HU-25 Registrar a los desarrolladores con su especialidad
    Dado que actúo como Administrador
    Cuando abre "Desarrolladores": ve cuántos hay por especialidad y la lista con su equipo y rol
    Y pulsa "Registrar desarrollador" y escribe nombre, celular, correo y especialidad
    Y el desarrollador queda en el registro sin cuenta, disponible para sumarse a un equipo
    Y puede filtrar por especialidad, por desarrolladores (Product Owners) o por quienes no tienen equipo, editar y desactivar

  @HU-25 @validaciones
  Escenario: HU-25 Validaciones de los datos
    Dado que actúo como Administrador
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Nombre completo | Obligatorio; 5 a 60 caracteres. |
      | Celular | Obligatorio; 10 dígitos que empiezan por 3. |
      | Correo | Obligatorio; cualquier correo válido; único. |
      | Especialidad | Obligatoria; Frontend, Backend, Full stack, Móvil, QA o UX/UI. |

  @HU-25 @excepcion @HTTP-409
  Escenario: HU-25 Correo repetido
    Dado que actúo como Administrador
    Cuando correo repetido
    Entonces la respuesta del sistema es: HTTP 409: "Ya hay un desarrollador registrado con este correo".

  @HU-25 @excepcion @HTTP-409
  Escenario: HU-25 Desactivar a un desarrollador (Product Owner) con proyectos activos
    Dado que actúo como Administrador
    Cuando Desactivar a un desarrollador (Product Owner) con proyectos activos
    Entonces la respuesta del sistema es: HTTP 409: "Elige otro desarrollador (Product Owner) para su equipo antes de desactivarlo" (RN-26). Sin proyectos activos, se desactiva y su cuenta queda bloqueada hasta que el administrador la reactive.

  @HU-25 @excepcion @HTTP-409
  Escenario: HU-25 Desactivar a un integrante
    Dado que actúo como Administrador
    Cuando Desactivar a un integrante
    Entonces la respuesta del sistema es: Se pide confirmación y sale de su equipo. Si es el único integrante además del desarrollador (Product Owner): HTTP 409 "El equipo de [Product Owner] quedaría sin integrantes; agrega otro antes de desactivarlo" (RN-25, D-43).

  @HU-25 @excepcion
  Escenario: HU-25 Cambiar la especialidad de alguien cuyo rol ya no corresponde
    Dado que actúo como Administrador
    Cuando Cambiar la especialidad de alguien cuyo rol ya no corresponde
    Entonces la respuesta del sistema es: Aviso en el formulario y su rol pasa al primero permitido por la nueva especialidad.

  # Como administrador, quiero crear equipos eligiendo su desarrollador (Product Owner) e integrantes con el rol según su especialidad, para que cada proyecto tenga un equipo completo y un responsable con cuenta.

  @HU-26 @RN-05 @RN-18 @RN-25 @RN-26 @camino-feliz
  Escenario: HU-26 Armar los equipos de trabajo
    Dado que actúo como Administrador
    Cuando abre "Equipos": ve cada equipo con su desarrollador (Product Owner), integrantes, roles y carga de proyectos, y los desarrolladores disponibles
    Y pulsa "Crear equipo" y elige al desarrollador (Product Owner)
    Entonces el sistema le avisa que la contraseña temporal se enviará a su correo (no se muestra en pantalla)
    Cuando agrega integrantes; para cada uno elige el rol entre los que permite su especialidad
    Y guarda: se crea el equipo y la cuenta del desarrollador (Product Owner), que recibe por correo su contraseña temporal y en el primer ingreso la cambia en "Cambiar contraseña" (HU-06)
    Y Para cambiar el desarrollador (Product Owner), lo elige en "Editar equipo": el anterior pierde el acceso y queda como integrante

  @HU-26 @validaciones
  Escenario: HU-26 Validaciones de los datos
    Dado que actúo como Administrador
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Desarrollador (Product Owner) | Obligatorio; desarrollador activo que no esté en otro equipo. |
      | Integrantes | Al menos uno; cada desarrollador una sola vez y activo; sin filas vacías. |
      | Rol en el equipo | Obligatorio; permitido por la especialidad (Full stack: Frontend, Backend o Full stack). |

  @HU-26 @excepcion
  Escenario: HU-26 Menos de 2 desarrolladores disponibles
    Dado que actúo como Administrador
    Cuando Menos de 2 desarrolladores disponibles
    Entonces la respuesta del sistema es: "Necesitas al menos 2 desarrolladores sin equipo. Regístralos en Desarrolladores".

  @HU-26 @excepcion
  Escenario: HU-26 Sin integrantes o con filas vacías
    Dado que actúo como Administrador
    Cuando sin integrantes o con filas vacías
    Entonces la respuesta del sistema es: "Agrega al menos un integrante además del desarrollador (Product Owner)" / "Elige el desarrollador de cada fila".

  @HU-26 @excepcion @HTTP-422
  Escenario: HU-26 Rol que no corresponde a la especialidad (por API)
    Dado que actúo como Administrador
    Cuando Rol que no corresponde a la especialidad (por API)
    Entonces la respuesta del sistema es: HTTP 422 y el disparador tg_validar_integrante rechaza el registro.

  @HU-26 @excepcion @HTTP-409
  Escenario: HU-26 El desarrollador ya está en otro equipo
    Dado que actúo como Administrador
    Cuando el desarrollador ya está en otro equipo
    Entonces la respuesta del sistema es: No aparece en la lista; por API HTTP 409 (UNIQUE desarrollador_id).

  @HU-26 @excepcion @HTTP-409
  Escenario: HU-26 Quitar del equipo al único integrante además del desarrollador (Product Owner)
    Dado que actúo como Administrador
    Cuando Quitar del equipo al único integrante además del desarrollador (Product Owner)
    Entonces la respuesta del sistema es: HTTP 409: "El equipo de [Product Owner] quedaría sin integrantes; agrega otro antes de quitarlo" (RN-25, D-43).
