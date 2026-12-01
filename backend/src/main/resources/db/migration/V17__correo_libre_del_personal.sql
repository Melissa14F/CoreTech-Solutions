-- El personal (administradores y desarrolladores) puede registrarse con cualquier correo válido, no solo con el
-- dominio de la empresa: la restricción del correo de desarrolladores pasa a revisar únicamente el formato.
ALTER TABLE desarrolladores DROP CONSTRAINT ck_dev_correo;
ALTER TABLE desarrolladores
  ADD CONSTRAINT ck_dev_correo CHECK (correo ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$');
COMMENT ON COLUMN usuarios.email IS 'Único (RN-18). Cualquier correo válido';
COMMENT ON COLUMN desarrolladores.correo IS 'Cualquier correo válido';
