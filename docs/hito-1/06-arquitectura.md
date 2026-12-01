# Arquitectura

Fuente: Práctica de Aplicación 1 — Vista arquitectónica C4. Diagramas en `docs/arquitectura/` (código Mermaid `.mmd` + imagen `.png`).

## Estilo: monolito modular con capas internas

Un solo backend (un despliegue, una base de datos) dividido en **módulos por dominio**. Dentro de cada módulo hay capas: controlador → servicio → repositorio.

Por qué (resumen de la justificación con los RNF):
- **RNF-02 integridad:** una sola base con transacciones ACID y disparadores.
- **RNF-04 rendimiento (< 500 ms P95, 200 usuarios):** los módulos se llaman en el mismo proceso.
- **RNF-05 disponibilidad y respaldo:** pocos contenedores; un respaldo cubre todo.
- **RNF-11 stack:** React + Spring Boot + PostgreSQL + Docker encaja directo.
- **RNF-13 correos < 1 min con reintentos:** eventos internos + envío asíncrono.
- Microservicios descartados: transacciones distribuidas y operación más compleja de lo que el equipo necesita.

## Contenedores (C4 nivel 2)

| Contenedor | Tecnología | Responsabilidad |
|---|---|---|
| Aplicación web (SPA) | React 18 + Vite | Paneles de cliente, equipo y administración; adaptable y accesible (WCAG 2.1 AA) |
| Proxy inverso | Nginx | HTTPS (TLS 1.2+), entrega la SPA y enruta `/api/v1` a la API |
| API backend | Java 17 + Spring Boot 3 | Monolito modular: reglas de negocio, seguridad por roles, tareas programadas y correos |
| Base de datos | PostgreSQL 15 | 27 tablas con restricciones y disparadores |
| Almacenamiento de archivos | Volumen Docker | Bocetos y adjuntos de los pasos |
| Externo: servidor SMTP | — | Correos de avisos |

## Componentes de la API (C4 nivel 3)

Los nombres van en español, como el resto del código: `Controlador<Recurso>` en `web/` y `Servicio<Recurso>` en `aplicacion/` (D-45). Los de `acceso` ya existen; los demás son los nombres previstos.

| Módulo | Paquete | Controladores | Servicios (reglas) |
|---|---|---|---|
| Acceso y seguridad | `acceso` | ControladorAutenticacion, ControladorUsuarios, ControladorRoles, ControladorAuditoria | ServicioAutenticacion, ServicioRecuperacion, ServicioUsuarios (BCrypt, bloqueo, RN-18, RN-19, RN-22) |
| Agenda | `agenda` | ControladorCitas, ControladorHorario | ServicioCitas (RN-01 a RN-03, RN-11, RN-12, RN-23, RN-24), ServicioDisponibilidad |
| Proyectos y planificación | `proyectos` | ControladorProyectos, ControladorPlan, ControladorCambiosPlan, ControladorPlantillas | ServicioProyectos (RN-04 a RN-06, RN-13), ServicioPlanTrabajo y ServicioCambiosPlan (RN-27 a RN-30) |
| Seguimiento | `seguimiento` | ControladorFases, ControladorPasos | ServicioSeguimiento (RN-07 a RN-09, RN-16, RN-17) |
| Comunicación | `comunicacion` | ControladorMensajes, ControladorSolicitudesReunion, ControladorNotificaciones | ServicioMensajes, ServicioSolicitudesReunion (RN-14, RN-15), ServicioNotificaciones |
| Catálogo y sitio | `catalogo` | ControladorServicios, ControladorContenido | ServicioCatalogo, ServicioContenido (RN-21, RNF-06) |
| Especialidad | `especialidad` | ControladorDesarrolladores, ControladorEquipos | ServicioDesarrolladores, ServicioEquipos (RN-25, RN-26) |

> Los diagramas de `docs/arquitectura/` (`.mmd` y `.png`) son la entrega de la Práctica C4 y conservan los nombres en inglés de entonces (`AuthController`, `AuditoriaListener`, `EnvioCorreoJob`…). Equivalen a los de esta tabla; en el código mandan los nombres en español.

Transversales (`compartido`): `ConfiguracionSeguridad` con `FiltroSesion` y `FiltroOrigen` (RNF-01, RNF-10), `RegistroAuditoria`, que cada servicio llama dentro de su transacción (RN-20, RNF-02), el envío de correos (`ServidorCorreo`, `PlantillasCorreo` y `CorreoSaliente`; la cola `ServicioNotificaciones` + `TareaEnvioCorreos` vive en `comunicacion` desde P10 y se alimenta con el evento `AvisoSolicitado`, RNF-13), `TareasProgramadas` (`@Scheduled`: vencer el plan a los 10 días hábiles y, a los 30 días calendario de vencido o rechazado, avisar al administrador para cancelarlo — RN-29; aprobar fases vencidas — RN-17; cerrar garantías: pasa a FINALIZADO el proyecto con la garantía cumplida y sin correcciones abiertas; si tiene correcciones abiertas, lo deja En garantía y avisa al administrador — RN-13/RN-31; conservación de datos: borrar tokens vencidos, notificaciones leídas de más de 6 meses y archivos adjuntos de proyectos cerrados hace más de 12 meses — RNF-09), `ArchivoStorage`, `CalendarioHabil` (días hábiles con festivos de `dias_no_habiles`), manejador global de errores.

> En el diagrama C4 Comunicación y Especialidad aparecen dentro de otros grupos para simplificar el dibujo; en el código son paquetes propios.

## Reglas de dependencia

1. Controlador → servicio → repositorio. Un controlador nunca usa un repositorio.
2. Un módulo usa a otro **solo** por su servicio público (interfaz en la raíz del paquete) o por un evento (`ApplicationEventPublisher`). Nunca importa repositorios ni entidades internas de otro módulo.
3. Las entidades JPA no salen del módulo: la API responde con DTO (records de Java).
4. Las reglas de negocio viven en los servicios, no en los controladores ni en la interfaz.
5. Se verifica con pruebas de arquitectura (Spring Modulith o ArchUnit).
