# Plan de desarrollo

Orden pensado para tener algo que funcione de punta a punta lo antes posible. Cada incremento termina con pruebas pasando y la HU verificada contra sus criterios en `03-historias-usuario.md`.

## Sprint 0 — Base del proyecto

- Monorepo: `prototipo/backend/` (Spring Boot 3, Java 17, Maven), `prototipo/frontend/` (React 18 + Vite + TypeScript), `prototipo/docker-compose.yml` (PostgreSQL 15, API, Nginx).
- Flyway con `V1__esquema_inicial.sql` = `db/coretech_solutions_completo.sql`. Datos demo en el perfil `dev`.
- Paquetes de los módulos vacíos + prueba de arquitectura (Spring Modulith o ArchUnit) que falle si un módulo usa internos de otro.
- Manejador global de errores con el formato `{ errores: [{ campo, mensaje }] }` y los códigos de `04-api.md`.
- Frontend: tokens de diseño del prototipo, layout de los tres paneles, enrutador y cliente HTTP.

## Sprint 1 — Acceso y catálogo

HU-05, HU-06, HU-07, HU-18, HU-19, HU-20, HU-21 (matriz de roles), HU-22. Seguridad con JWT en cookie HttpOnly, BCrypt, bloqueo tras 5 intentos (423), recuperación de contraseña por correo. Auditoría transversal desde aquí (RN-20).

## Sprint 2 — Agenda

HU-24, HU-01, HU-08, HU-09, HU-10. Notificaciones internas y por correo primero (P10); disponibilidad con horario laboral, festivos y zona horaria del cliente (RN-01, RN-23); franja única (RN-02, 409 si se ocupa); confirmación con enlace; cuestionario que deja la cita ATENDIDA. Primeros correos (cola + `TareaEnvioCorreos`).

## Sprint 3 — Especialidad, proyectos y planificación

HU-25, HU-26, HU-27, HU-02, HU-17, HU-28, HU-29. Equipos con su Product Owner y cupo; crear proyecto desde una cita atendida copiando la plantilla; plan en borrador → enviado con cotización → aprobado o ajustes; vencimiento a los 10 días hábiles (tarea programada).

## Sprint 4 — Seguimiento

HU-03, HU-04, HU-11, HU-12, HU-13. Pasos hechos con nota y adjuntos, entrega de fases, aprobación del cliente o aprobación automática a los 3 días hábiles, correcciones, rondas de ajuste, avance por fases, garantía de 30 días.

## Sprint 5 — Comunicación, cambios de plan y administración

HU-14, HU-15, HU-16, HU-30, HU-23. (El orden de las HU sigue los prompts de `09-prompts-desarrollo.md` y la trazabilidad de `PROGRESO.md`.)

## Sprint 6 — Cierre

Pruebas de los RNF (rendimiento con 200 usuarios, accesibilidad con axe, respaldo y restauración), despliegue con Docker y HTTPS, manual corto de usuario.

## Definición de terminado (para cada HU)

- [ ] Camino feliz, validaciones y excepciones de la HU implementadas con los códigos HTTP indicados.
- [ ] Reglas de negocio validadas en el servicio (no solo en la interfaz) con pruebas unitarias.
- [ ] Prueba de integración del endpoint (Testcontainers con PostgreSQL) incluyendo permisos: otro rol → 403, recurso ajeno → 404.
- [ ] Pantalla igual al prototipo, adaptable (375 / 768 / 1280 px) y sin violaciones de axe.
- [ ] La acción queda en auditoría; si cambia un estado, envía la notificación.
