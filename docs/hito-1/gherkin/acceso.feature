# language: es
# Generado a partir de ../03-historias-usuario.md (fuente de verdad), con sus textos y códigos HTTP.

Característica: Acceso, usuarios y seguridad

  # Como visitante, quiero crear mi cuenta de cliente, para agendar citas y seguir mis proyectos.

  @HU-05 @RN-18 @RN-22 @camino-feliz
  Escenario: HU-05 Registrarme como cliente
    Dado que actúo como Visitante
    Cuando el visitante abre "Crear cuenta"
    Y Diligencia nombre, correo, celular, empresa (opcional), contraseña y confirmación
    Y Acepta la política de tratamiento de datos
    Entonces el sistema crea la cuenta con rol Cliente, guarda la fecha de aceptación y lo lleva a agendar su cita (`/cliente/agendar`, con el servicio elegido si venía de una tarjeta del catálogo)
    Y el sistema le da la bienvenida en la campana y por correo, a la dirección con la que se registró: «Te damos la bienvenida a CoreTech Solutions» (D-52)

  @HU-05 @validaciones
  Escenario: HU-05 Validaciones de los datos
    Dado que actúo como Visitante
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Nombre completo | Obligatorio; 3 a 60 caracteres; solo letras y espacios. |
      | Correo | Obligatorio; formato de correo; máximo 120; único. |
      | Celular | Obligatorio; 10 dígitos que empiezan por 3 (3XXXXXXXXX). |
      | Empresa | Opcional; máximo 80 caracteres. |
      | Contraseña | Obligatoria; mínimo 8, con mayúscula, número y símbolo. |
      | Confirmar contraseña | Obligatoria; igual a la contraseña. |
      | Política de datos | Casilla obligatoria. |

  @HU-05 @excepcion @HTTP-409
  Escenario: HU-05 Correo ya registrado
    Dado que actúo como Visitante
    Cuando correo ya registrado
    Entonces la respuesta del sistema es: HTTP 409: "Ya existe una cuenta con este correo" (campo `email`); la pantalla agrega debajo el enlace "¿Quieres iniciar sesión?" (D-38).

  @HU-05 @excepcion
  Escenario: HU-05 Contraseñas distintas
    Dado que actúo como Visitante
    Cuando Contraseñas distintas
    Entonces la respuesta del sistema es: "Las contraseñas no coinciden".

  @HU-05 @excepcion
  Escenario: HU-05 No acepta la política
    Dado que actúo como Visitante
    Cuando no acepta la política
    Entonces la respuesta del sistema es: No envía el formulario: "Debes aceptar la política de datos para crear la cuenta." (texto del prototipo, D-47).

  # Como usuario registrado, quiero ingresar con mi correo y mi contraseña, salir cuando termine y recuperar la contraseña si la olvido, para usar mi panel de forma segura.

  @HU-06 @RN-18 @RN-22 @camino-feliz
  Escenario: HU-06 Iniciar y cerrar sesión, y recuperar la contraseña
    Dado que actúo como Todos los usuarios
    Cuando el usuario escribe su correo y su contraseña y pulsa "Ingresar"
    Entonces el sistema valida los datos y lo lleva al inicio de su rol
    Cuando si su cuenta la creó el administrador (es administrador o desarrollador con rol de Product Owner), en el primer ingreso usa la contraseña temporal que recibió por correo y el sistema lo lleva a la pantalla "Cambiar contraseña": escribe la contraseña actual (la temporal), la nueva y su confirmación, y pulsa "Cambiar contraseña" antes de continuar
    Y Para salir, pulsa "Cerrar sesión" en su panel
    Entonces el sistema termina la sesión y vuelve a la página de inicio de sesión
    Cuando si olvidó la contraseña, pulsa "¿Olvidaste tu contraseña?", escribe su correo, recibe un enlace válido por 30 minutos y define una nueva contraseña

  @HU-06 @validaciones
  Escenario: HU-06 Validaciones de los datos
    Dado que actúo como Todos los usuarios
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Correo | Obligatorio; formato de correo. |
      | Contraseña | Obligatoria; mínimo 8 caracteres. |
      | Recordarme | Opcional; casilla (la sesión dura 30 días en lugar de 8 horas). |
      | Contraseña actual (primer ingreso) | Obligatoria; debe coincidir con la contraseña temporal recibida por correo. |
      | Nueva contraseña (primer ingreso o recuperación) | Obligatoria; política de RN-22, distinta de la temporal y confirmada en un segundo campo. |

  @HU-06 @excepcion @HTTP-401
  Escenario: HU-06 Credenciales incorrectas
    Dado que actúo como Todos los usuarios
    Cuando Credenciales incorrectas
    Entonces la respuesta del sistema es: HTTP 401: "Correo o contraseña incorrectos" (sin decir cuál falló).

  @HU-06 @excepcion @HTTP-423
  Escenario: HU-06 5 intentos fallidos
    Dado que actúo como Todos los usuarios
    Cuando 5 intentos fallidos
    Entonces la respuesta del sistema es: HTTP 423: "Cuenta bloqueada 15 minutos por seguridad" (RNF-10).

  @HU-06 @excepcion @HTTP-403
  Escenario: HU-06 Cuenta desactivada
    Dado que actúo como Todos los usuarios
    Cuando Cuenta desactivada
    Entonces la respuesta del sistema es: HTTP 403: "Tu cuenta está desactivada, contacta al administrador".

  @HU-06 @excepcion
  Escenario: HU-06 Con la contraseña temporal intenta ir a otra pantalla sin cambiarla
    Dado que actúo como Todos los usuarios
    Cuando con la contraseña temporal intenta ir a otra pantalla sin cambiarla
    Entonces la respuesta del sistema es: El sistema lo devuelve a "Cambiar contraseña" hasta que la cambie.

  @HU-06 @excepcion @HTTP-422
  Escenario: HU-06 La contraseña actual no coincide con la temporal
    Dado que actúo como Todos los usuarios
    Cuando la contraseña actual no coincide con la temporal
    Entonces la respuesta del sistema es: HTTP 422: "La contraseña actual no es correcta".

  @HU-06 @excepcion
  Escenario: HU-06 Enlace de recuperación vencido o ya usado
    Dado que actúo como Todos los usuarios
    Cuando Enlace de recuperación vencido o ya usado
    Entonces la respuesta del sistema es: "Este enlace ya no es válido, solicita uno nuevo".

  @HU-06 @excepcion
  Escenario: HU-06 Correo no registrado en recuperación
    Dado que actúo como Todos los usuarios
    Cuando correo no registrado en recuperación
    Entonces la respuesta del sistema es: Mismo mensaje genérico: "Si el correo existe, te enviamos un enlace".

  # Como administrador, quiero crear cuentas de administrador y editar, activar o desactivar las cuentas de todos los usuarios, para controlar quién entra a la plataforma.

  @HU-20 @RN-18 @RN-25 @camino-feliz
  Escenario: HU-20 Gestionar las cuentas de usuario
    Dado que actúo como Administrador
    Cuando abre "Usuarios": ve clientes, desarrolladores (Product Owners) y administradores con su actividad
    Y pulsa "Crear cuenta de administrador", escribe nombre, celular y correo
    Entonces el sistema crea la cuenta con contraseña temporal y envía el correo de bienvenida
    Cuando puede editar, desactivar o restablecer la contraseña de cualquier cuenta. Desactivar bloquea la cuenta hasta que el administrador la reactive. Las cuentas de desarrollador (Product Owner) se crean al armar un equipo (HU-26)
    Y si un cliente pide que se eliminen sus datos (derecho de supresión, Ley 1581), el administrador pulsa "Anonimizar datos" y confirma: el nombre, el correo, el celular y la empresa se reemplazan por valores anónimos, la cuenta queda desactivada y el historial de citas y proyectos se conserva

  @HU-20 @validaciones
  Escenario: HU-20 Validaciones de los datos
    Dado que actúo como Administrador
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Nombre | Obligatorio; 5 a 60 caracteres. |
      | Celular | Obligatorio; 3XXXXXXXXX. |
      | Correo | Obligatorio; cualquier correo válido; único. |

  @HU-20 @excepcion @HTTP-409
  Escenario: HU-20 Correo repetido
    Dado que actúo como Administrador
    Cuando correo repetido
    Entonces la respuesta del sistema es: HTTP 409: "Ya existe una cuenta con este correo".

  @HU-20 @excepcion @HTTP-409
  Escenario: HU-20 Desactivar a un desarrollador (Product Owner) con proyectos activos
    Dado que actúo como Administrador
    Cuando Desactivar a un desarrollador (Product Owner) con proyectos activos
    Entonces la respuesta del sistema es: HTTP 409: "Elige otro desarrollador (Product Owner) para su equipo antes de desactivarlo" (RN-26, D-34; igual que HU-25).

  @HU-20 @excepcion @HTTP-422
  Escenario: HU-20 El administrador intenta desactivarse a sí mismo
    Dado que actúo como Administrador
    Cuando el administrador intenta desactivarse a sí mismo
    Entonces la respuesta del sistema es: HTTP 422.

  # Como administrador, quiero ajustar qué puede hacer cada rol, para proteger la información.

  @HU-21 @RN-19 @camino-feliz
  Escenario: HU-21 Configurar roles y permisos
    Dado que actúo como Administrador
    Cuando abre "Roles y permisos"
    Y marca o desmarca permisos por rol; los fijados aparecen con candado
    Y guarda; el cambio aplica de inmediato (desde la siguiente acción de cada usuario, sin volver a ingresar, D-35) y queda en auditoría

  @HU-21 @validaciones
  Escenario: HU-21 Validaciones de los datos
    Dado que actúo como Administrador
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Permiso | Combinación rol–permiso existente. |

  @HU-21 @excepcion @HTTP-422
  Escenario: HU-21 Quitar un permiso bloqueado
    Dado que actúo como Administrador
    Cuando Quitar un permiso bloqueado
    Entonces la respuesta del sistema es: Casilla deshabilitada; por API HTTP 422: "Este permiso lo exige una regla del negocio".

  # Como administrador, quiero consultar y exportar el registro de acciones, para saber quién cambió qué y cuándo.

  @HU-22 @RN-20 @camino-feliz
  Escenario: HU-22 Consultar la auditoría
    Dado que actúo como Administrador
    Cuando abre "Auditoría", filtra por fecha, usuario, categoría o acción
    Y ve el detalle del valor anterior y nuevo
    Y Exporta el resultado a CSV

  @HU-22 @validaciones
  Escenario: HU-22 Validaciones de los datos
    Dado que actúo como Administrador
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Rango de fechas | Desde ≤ hasta; máximo 1 año. |
      | Usuario / categoría | Opcionales; valores existentes. |

  @HU-22 @excepcion
  Escenario: HU-22 Sin resultados
    Dado que actúo como Administrador
    Cuando sin resultados
    Entonces la respuesta del sistema es: "No hay registros con esos filtros".

  @HU-22 @excepcion
  Escenario: HU-22 Intento de editar o borrar
    Dado que actúo como Administrador
    Cuando Intento de editar o borrar
    Entonces la respuesta del sistema es: No existe la opción en la interfaz; el disparador tg_auditoria_inmutable rechaza UPDATE y DELETE en la base de datos.
