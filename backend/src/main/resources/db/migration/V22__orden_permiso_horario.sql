-- V22 · Corrige el lugar de "Cambiar el horario y los festivos" en la matriz de Roles y permisos.
--
-- V20 quería ponerlo justo después de "Editar el contenido de la página principal", pero tomó el lugar 17, que desde
-- V11 era el de ese permiso (sitio.contenido), y lo corrió al 18. Quedó entre los dos permisos de «Sitio web», y como
-- la pantalla agrupa filas seguidas, mostraba «Sitio web» dos veces y «Gestión y seguridad» partido en dos (React
-- además avisaba de dos hijos con la misma clave). Aquí se intercambian: sitio.contenido vuelve al 17 y
-- agenda.configurar pasa al 18, junto a los demás permisos de «Gestión y seguridad». V20 no se edita: ya está aplicada.

-- ux_permisos_orden no es diferible: se usa un lugar libre de paso.
UPDATE permisos SET orden = 1000 WHERE codigo = 'agenda.configurar';
UPDATE permisos SET orden = 17   WHERE codigo = 'sitio.contenido';
UPDATE permisos SET orden = 18   WHERE codigo = 'agenda.configurar';
