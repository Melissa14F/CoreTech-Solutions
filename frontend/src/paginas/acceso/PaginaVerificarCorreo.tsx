import { useEffect, useRef, useState } from 'react';
import { useSearchParams } from 'react-router-dom';

import { api } from '../../api/cliente';
import { Alerta } from '../../componentes/Alerta';
import { EnlaceBoton } from '../../componentes/Boton';
import { Cargando } from '../../componentes/Cargando';
import { PlantillaAcceso } from '../../layouts/PlantillaAcceso';
import { useSesion } from '../../sesion/ContextoSesion';
import { panelDeRol } from '../../sesion/rutas';
import '../../styles/vistas/registro.css';
import { LATERAL_VERIFICAR } from './laterales';

const ENLACE_INVALIDO = 'Este enlace ya no es válido, pide uno nuevo';

/**
 * Verificar el correo con el enlace que llegó al buzón (V19). Vista nueva sin prototipo, como /restablecer (D-37):
 * usa el diseño de cambiar-contrasena.html. El enlace se puede abrir en otro dispositivo, con o sin sesión.
 */
export function PaginaVerificarCorreo() {
  const [parametros] = useSearchParams();
  const token = parametros.get('token') ?? '';
  const { sesion, recargar } = useSesion();
  const [estado, setEstado] = useState<'verificando' | 'listo' | 'invalido'>(token ? 'verificando' : 'invalido');
  const [mensaje, setMensaje] = useState('');
  // El enlace sirve una sola vez: aunque React ejecute el efecto dos veces (modo estricto), la petición sale una vez
  const enviado = useRef(false);

  useEffect(() => {
    if (!token || enviado.current) return;
    enviado.current = true;
    api.crear<{ mensaje: string }>('/auth/verificar-correo', { token }, { sinRedirigirEn401: true })
      .then((respuesta) => {
        setMensaje(respuesta.mensaje);
        setEstado('listo');
        void recargar(); // si hay sesión, el aviso de «confirma tu correo» desaparece
      })
      .catch(() => setEstado('invalido'));
  }, [token, recargar]);

  const conectado = sesion.estado === 'conectado' ? sesion.usuario : null;

  return (
    <PlantillaAcceso tituloPestana="Verificar correo" lateral={LATERAL_VERIFICAR}>
      <h1 className="acceso__titulo">Verifica tu correo</h1>

      {estado === 'verificando' && <Cargando texto="Verificando tu correo…" />}

      {estado === 'listo' && (
        <>
          <Alerta tipo="exito" titulo={mensaje} />
          {conectado
            ? <EnlaceBoton a={panelDeRol(conectado.rol)} tamano="grande" bloque>Ir a mi panel</EnlaceBoton>
            : <EnlaceBoton a="/ingresar" tamano="grande" bloque>Iniciar sesión</EnlaceBoton>}
        </>
      )}

      {estado === 'invalido' && (
        <>
          <Alerta tipo="error" titulo={ENLACE_INVALIDO}>
            Los enlaces valen 48 horas y sirven una sola vez. Entra a tu cuenta y pide otro desde el aviso «Confirma tu correo».
          </Alerta>
          <EnlaceBoton a="/ingresar" tamano="grande" bloque>Iniciar sesión</EnlaceBoton>
        </>
      )}
    </PlantillaAcceso>
  );
}
