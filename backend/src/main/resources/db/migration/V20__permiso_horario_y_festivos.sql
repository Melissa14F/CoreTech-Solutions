-- V20 · Permiso para cambiar el horario de atención y los festivos desde el panel (RN-01, RNF-06).
--
-- Hasta ahora el horario (horario_laboral) y los festivos (dias_no_habiles) solo se cambiaban con una migración. El permiso
-- va en la matriz de Roles y permisos justo después de "Editar el contenido de la página principal". Es solo de la
-- administración: el Product Owner y el cliente no lo pueden tener.

-- ux_permisos_orden no es diferible: se corre el orden en dos pasos para dejar libre el lugar 17.
UPDATE permisos SET orden = orden + 100 WHERE orden >= 17;
UPDATE permisos SET orden = orden - 99  WHERE orden >= 117;

INSERT INTO permisos (codigo, modulo, descripcion, nombre, ayuda, regla, orden) VALUES
  ('agenda.configurar', 'agenda', 'Cambiar el horario de atención y los festivos del agendamiento (RN-01, RNF-06)',
   'Cambiar el horario y los festivos', 'Horas en las que se agendan citas y días que no cuentan como hábiles.', 'RN-01', 17);

INSERT INTO rol_permisos (rol_id, permiso_id, bloqueado)
SELECT r.id, p.id, true
  FROM roles r JOIN permisos p ON p.codigo = 'agenda.configurar'
 WHERE r.codigo = 'ADMINISTRADOR';

INSERT INTO rol_permisos_vetados (rol_id, permiso_id, motivo)
SELECT r.id, p.id, 'No aplica a este rol'
  FROM roles r JOIN permisos p ON p.codigo = 'agenda.configurar'
 WHERE r.codigo IN ('CLIENTE', 'PRODUCT_OWNER');
