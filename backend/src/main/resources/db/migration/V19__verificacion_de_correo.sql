-- V19 · Verificación del correo de los clientes que se registran con contraseña.
--
-- El registro con correo y contraseña no comprobaba que el correo fuera de quien lo escribía. Alguien podía crear la cuenta
-- con el correo de otra persona y, si esa persona entraba después con Google o Microsoft, el ingreso externo se unía a
-- la cuenta del impostor, que seguía conociendo la contraseña. Ahora:
--   * cada cliente nuevo recibe un enlace por correo y, al abrirlo, su correo queda verificado;
--   * el ingreso externo que se une a una cuenta con el correo SIN verificar descarta la contraseña de esa cuenta
--     (el proveedor sí demostró que el correo es de quien entra);
--   * quien se registra con Google o Microsoft nace verificado, porque el proveedor ya lo comprobó.

ALTER TABLE usuarios ADD COLUMN email_verificado_at timestamptz;

COMMENT ON COLUMN usuarios.email_verificado_at IS 'Cuándo se comprobó que el correo es de la persona: abrió el enlace del correo, entró con Google o Microsoft, o cambió la contraseña temporal que recibió por correo. NULL = sin verificar';

-- Las cuentas que ya existen: el personal recibió su contraseña temporal por correo y quien se registró con Google o
-- Microsoft ya lo comprobó con el proveedor. Los clientes con contraseña quedan sin verificar y reciben el aviso.
UPDATE usuarios u
   SET email_verificado_at = now()
 WHERE u.rol_id IN (SELECT id FROM roles WHERE codigo <> 'CLIENTE')
    OR EXISTS (SELECT 1 FROM cuentas_externas c WHERE c.usuario_id = u.id);

CREATE TABLE tokens_verificacion_correo (
  id         uuid         PRIMARY KEY DEFAULT gen_random_uuid(),
  usuario_id uuid         NOT NULL REFERENCES usuarios (id) DEFERRABLE INITIALLY IMMEDIATE,
  token_hash varchar(255) NOT NULL UNIQUE,
  expira_at  timestamptz  NOT NULL,
  usado_at   timestamptz,
  created_at timestamptz  NOT NULL DEFAULT now()
);

COMMENT ON TABLE tokens_verificacion_correo IS 'Enlace del correo para verificar la dirección de un cliente (V19). Solo se guarda el hash SHA-256 del token';
COMMENT ON COLUMN tokens_verificacion_correo.expira_at IS '48 horas después de pedirlo';
COMMENT ON COLUMN tokens_verificacion_correo.usado_at IS 'Un solo uso';
