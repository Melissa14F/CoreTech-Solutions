import { useState } from 'react';

import { api } from '../api/cliente';
import { Alerta } from '../componentes/Alerta';
import { Boton } from '../componentes/Boton';
import { useUsuario } from '../sesion/ContextoSesion';
import { separarErrores } from '../paginas/acceso/erroresFormulario';

/**
 * Aviso del panel del cliente que todavía no verificó su correo (V19): se registró con contraseña y el enlace
 * que le enviamos sigue sin abrir. Sin verificar, su cuenta funciona igual; el aviso solo le deja pedir otro enlace.
 * Solo aparece si la API dice que NO está verificado (un dato ausente no lo muestra).
 */
export function AvisoCorreoSinVerificar() {
  const usuario = useUsuario();
  const [enviando, setEnviando] = useState(false);
  const [resultado, setResultado] = useState<{ tipo: 'exito' | 'error'; texto: string } | null>(null);

  if (!usuario || usuario.rol !== 'CLIENTE' || usuario.emailVerificado !== false) return null;

  async function reenviar() {
    setEnviando(true);
    setResultado(null);
    try {
      await api.crear('/auth/reenviar-verificacion');
      setResultado({ tipo: 'exito', texto: 'Te enviamos un enlace nuevo. Revisa tu bandeja de entrada y el correo no deseado.' });
    } catch (error) {
      setResultado({ tipo: 'error', texto: separarErrores(error).general ?? 'No pudimos enviar el enlace. Intenta de nuevo.' });
    } finally {
      setEnviando(false);
    }
  }

  return (
    <section aria-label="Verificación del correo" className="aviso-correo">
      <Alerta tipo="info" titulo="Confirma tu correo">
        {`Enviamos un enlace a ${usuario.email}. Ábrelo para confirmar que es tuyo; así protegemos tu cuenta.`}
      </Alerta>
      <Boton variante="contorno" tamano="pequeno" cargando={enviando} onClick={() => void reenviar()}>
        Reenviar el enlace
      </Boton>
      {resultado && <Alerta tipo={resultado.tipo}>{resultado.texto}</Alerta>}
    </section>
  );
}
