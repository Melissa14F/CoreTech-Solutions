# language: es
# Generado a partir de ../03-historias-usuario.md (fuente de verdad), con sus textos y códigos HTTP.

Característica: Catálogo y sitio público

  # Como visitante, quiero conocer los servicios, el proceso de trabajo y los datos de contacto, para decidir si agendo una cita.

  @HU-07 @RN-21 @camino-feliz
  Escenario: HU-07 Explorar los servicios y la información de la empresa
    Dado que actúo como Visitante
    Cuando el visitante abre la página principal
    Y ve la portada, los servicios visibles en orden, el proceso de trabajo, la misión, visión y contacto
    Y pulsa "Agendar" en un servicio; si no tiene sesión, va al login y luego al agendamiento con ese servicio elegido

  @HU-07 @validaciones
  Escenario: HU-07 Validaciones de los datos
    Dado que actúo como Visitante
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Servicio solicitado | Slug existente y visible. |

  @HU-07 @excepcion
  Escenario: HU-07 No hay servicios visibles
    Dado que actúo como Visitante
    Cuando no hay servicios visibles
    Entonces la respuesta del sistema es: Muestra "Pronto publicaremos nuestros servicios" y el contacto.

  @HU-07 @excepcion
  Escenario: HU-07 Imagen de servicio no disponible
    Dado que actúo como Visitante
    Cuando Imagen de servicio no disponible
    Entonces la respuesta del sistema es: Muestra una imagen genérica con el texto alternativo.

  # Como administrador, quiero crear, editar con vista previa, ordenar y ocultar servicios, para mantener actualizado lo que ofrecemos.

  @HU-18 @RN-21 @camino-feliz
  Escenario: HU-18 Administrar los servicios del catálogo
    Dado que actúo como Administrador
    Cuando abre "Servicios", pulsa "Nuevo" o "Editar"
    Y completa nombre, descripción, imagen y texto alternativo, y ve la vista previa
    Y guarda y ordena con las flechas; marca o desmarca "Visible"

  @HU-18 @validaciones
  Escenario: HU-18 Validaciones de los datos
    Dado que actúo como Administrador
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Nombre | Obligatorio; 4 a 40 caracteres; único. |
      | Descripción corta | Obligatoria; 20 a 90 caracteres. |
      | Imagen | Obligatoria: una de la galería o una propia en WebP, PNG o JPG de máximo 2 MB (se reconoce por su contenido; decisión del 2026-11-19, P08). |
      | Texto alternativo | Obligatorio; 10 a 120 caracteres. |
      | Visible | Booleano; por defecto verdadero. |

  @HU-18 @excepcion @HTTP-409
  Escenario: HU-18 Nombre repetido
    Dado que actúo como Administrador
    Cuando Nombre repetido
    Entonces la respuesta del sistema es: HTTP 409: "Ya existe un servicio con ese nombre".

  @HU-18 @excepcion @HTTP-409
  Escenario: HU-18 Eliminar un servicio con citas o proyectos
    Dado que actúo como Administrador
    Cuando Eliminar un servicio con citas o proyectos
    Entonces la respuesta del sistema es: HTTP 409: "Este servicio tiene citas o proyectos; puedes ocultarlo".

  # Como administrador, quiero editar los textos de portada, proceso, misión, visión y contacto con vista previa, para actualizar el sitio sin programar.

  @HU-19 @RN-20 @camino-feliz
  Escenario: HU-19 Editar los textos de la página principal
    Dado que actúo como Administrador
    Cuando abre "Contenido del sitio" y elige la sección
    Y edita los campos y revisa la vista previa
    Y Publica; el sitio se actualiza y queda en auditoría

  @HU-19 @validaciones
  Escenario: HU-19 Validaciones de los datos
    Dado que actúo como Administrador
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Cada texto | Obligatorio; longitud mínima y máxima definida en contenido_sitio (por ejemplo título 5–40, misión 30–300). |
      | Teléfono de contacto | Patrón [0-9 ]{7,14}. |
      | Correo de contacto | Formato de correo. |

  @HU-19 @excepcion
  Escenario: HU-19 Texto fuera de los límites
    Dado que actúo como Administrador
    Cuando Texto fuera de los límites
    Entonces la respuesta del sistema es: El campo se marca: "Debe tener entre X y Y caracteres" y no se publica.
