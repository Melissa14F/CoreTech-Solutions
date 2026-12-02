# language: es
# Generado a partir de ../03-historias-usuario.md (fuente de verdad), con sus textos y códigos HTTP.

Característica: Dashboard

  # Como administrador, quiero ver indicadores, alertas y la carga de los equipos, para tomar decisiones a tiempo.

  @HU-23 @RN-05 @RN-17 @camino-feliz
  Escenario: HU-23 Ver el dashboard del negocio
    Dado que actúo como Administrador
    Cuando abre el dashboard al ingresar
    Y ve citas de la semana, citas sin asignar, proyectos activos, planes por aprobar, cambios de plan por autorizar, fases por aprobar o vencidas, proyectos en garantía (con alerta si la garantía ya se cumplió y sigue abierta por correcciones) y la carga de cada equipo
    Y pulsa una alerta para ir al detalle

  @HU-23 @validaciones
  Escenario: HU-23 Validaciones de los datos
    Dado que actúo como Administrador
    Cuando envío los datos
    Entonces el sistema aplica estas reglas
      | campo | regla |
      | Periodo | Opcional; semana, mes o trimestre. |

  @HU-23 @excepcion
  Escenario: HU-23 Sin datos en el periodo
    Dado que actúo como Administrador
    Cuando sin datos en el periodo
    Entonces la respuesta del sistema es: Los indicadores muestran 0 y el texto "Sin datos en este periodo".
