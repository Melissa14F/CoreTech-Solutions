# Prototipo de alta fidelidad (referencia visual)

Carpeta `prototipo/`: HTML, CSS y JavaScript estáticos. Desde el 2026-11-19 también guarda el código de la aplicación: `prototipo/backend/` (API Spring Boot) y `prototipo/frontend/` (SPA en React); las pantallas estáticas siguen en la raíz de la carpeta. Se abre con `prototipo/index.html` (o `mapa.html` para ver todas las pantallas). También está publicado como vista previa en claude.ai.

**Es la referencia de diseño, textos y validaciones de la SPA en React.** No se reutiliza su JavaScript (es solo demostración, sin backend); sí se reutilizan los estilos, los textos y los mensajes de error.

## Cómo pasarlo a React

- **Tokens de diseño:** `css/global.css` (colores `--color-*`, tipografía Inter / Plus Jakarta Sans, espaciados, radios, sombras). Cópialos tal cual a `prototipo/frontend/src/styles/tokens.css`.
- **Componentes:** el CSS usa BEM en español (`.tarjeta-servicio__titulo`, `.boton--secundario`). `css/plantillas/` = piezas reutilizables (tabla, tarjetas, panel, línea de tiempo, agendamiento, acceso) → componentes React compartidos. `css/vistas/` = estilos de una sola pantalla → la página correspondiente.
- **Guía de estilos:** `guia-estilos.html` muestra botones, campos, insignias de estado, alertas y tablas.
- **Accesibilidad ya resuelta (mantenerla):** contraste ≥ 4,5:1, foco visible, objetivos táctiles ≥ 24 px, campos de 16 px en móvil, tablas que pasan a tarjetas hasta 1365 px, `aria-label` en botones de solo icono, enlace "Saltar al contenido". Verificado con axe-core sin violaciones en 375 y 1440 px.
- **Mensajes:** los textos de error bajo cada campo son los mismos que debe devolver la API en los 422.
- **Desplazamiento:** cada pantalla nueva se abre desde arriba (`js/principal.js` lo hace en el prototipo; en React, un componente que sube al inicio en cada cambio de ruta, salvo que la URL tenga un ancla `#`).

## Cuentas de demostración

En el prototipo el login redirige según el correo. Son las mismas del backend en el perfil `dev` (`R__datos_demo.sql`), todas con la contraseña `Prueba#12345`:

| Rol | Persona | Correo | Panel |
|---|---|---|---|
| Cliente | Laura Gómez | `laura.gomez@correo.com` | `cliente/mis-proyectos.html` |
| Desarrollador (Product Owner) | Andrés Pérez | `andres.perez@coretechsolutions.co` | `desarrollador/proyectos.html` |
| Administradora | Patricia León | `patricia.leon@coretechsolutions.co` | `admin/dashboard.html` |

Otros usuarios de ejemplo están en `admin/usuarios.html`.

## Pantallas → rutas de la SPA

| Pantalla del prototipo | Ruta sugerida en React | HU |
|---|---|---|
| `index.html` (inicio, catálogo, equipo) | `/` | HU-07 |
| `registro.html` · `login.html` | `/registro` · `/ingresar` | HU-05, HU-06 |
| `cambiar-contrasena.html` (primer ingreso con contraseña temporal) | `/cambiar-contrasena` | HU-06, HU-20, HU-26 |
| Sin prototipo: restablecer la contraseña desde el enlace del correo (nueva contraseña y su confirmación, con el diseño de `cambiar-contrasena.html`, D-37). "¿Olvidaste tu contraseña?" sigue en `login.html` | `/restablecer?token=…` | HU-06 |
| Sin prototipo (V19): el enlace del correo que verifica la dirección de un cliente; también el aviso «Confirma tu correo» con «Reenviar el enlace» que ve el cliente en su panel mientras no la verifique | `/verificar-correo?token=…` | HU-05 |
| `legal.html` | `/legal` | — |
| `cliente/agendar-servicio.html` → `agendar-fecha.html` → `agendar-confirmar.html` → `cita-registrada.html` | `/cliente/agendar` (asistente de 3 pasos) | HU-01 |
| `cliente/mis-citas.html` | `/cliente/citas` | HU-08 |
| `cliente/mis-proyectos.html` | `/cliente/proyectos` | HU-04 |
| `cliente/proyecto-*.html` · `proyecto-no-encontrado.html` | `/cliente/proyectos/:codigo` | HU-04, HU-11, HU-14, HU-15 |
| `cliente/plan-inventario-salon.html` | `/cliente/proyectos/:codigo/propuesta` | HU-29, HU-30 |
| `desarrollador/proyectos.html` | `/equipo/proyectos` | HU-03 |
| `desarrollador/citas-reuniones.html` (el resumen de la reunión de seguimiento no tiene prototipo: usa el diseño del cuestionario de la cita, D-42) | `/equipo/citas` | HU-10, HU-16 |
| `desarrollador/registrar-avance-*.html` | `/equipo/proyectos/:codigo/registrar` | HU-03, HU-12, HU-13 |
| `desarrollador/plan-de-trabajo-*.html` | `/equipo/proyectos/:codigo/plan` | HU-28, HU-30 |
| `admin/dashboard.html` | `/admin` | HU-23 |
| `admin/citas.html` | `/admin/citas` | HU-09 |
| `admin/crear-proyecto.html` · `admin/proyectos.html` | `/admin/proyectos/nuevo` · `/admin/proyectos` | HU-02, HU-17 |
| `admin/plan-de-trabajo-*.html` | `/admin/proyectos/:codigo/plan` | HU-28, HU-30 |
| `admin/plantillas-fases.html` | `/admin/plantillas` | HU-27 |
| `admin/solicitudes.html` | `/admin/solicitudes` | HU-16 |
| `admin/servicios.html` · `admin/contenido.html` | `/admin/servicios` · `/admin/contenido` | HU-18, HU-19 |
| `admin/usuarios.html` · `admin/roles-permisos.html` · `admin/auditoria.html` | `/admin/usuarios` · `/admin/roles` · `/admin/auditoria` | HU-20, HU-21, HU-22 |
| `admin/desarrolladores.html` · `admin/equipos.html` | `/admin/especialidad/desarrolladores` · `/admin/especialidad/equipos` | HU-25, HU-26 |
| Sin prototipo (RN-01, RNF-06): «Horario y cierres»: el horario de atención de lunes a viernes y los días sin atención que decide la empresa (los festivos de Colombia son automáticos) | `/admin/horario` | — |
| Sin prototipo (D-51): «Correo del sistema», para conectar la cuenta de Gmail | `/admin/correo` | HU-24 |
| Campana de notificaciones (en todos los paneles) | componente global | HU-24 |
