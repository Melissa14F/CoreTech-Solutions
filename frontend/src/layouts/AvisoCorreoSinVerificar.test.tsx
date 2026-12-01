import { screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';

import { ANDRES, LAURA, abrirEn, errores, simularApi } from '../pruebas/aplicacion';

const SIN_VERIFICAR = { ...LAURA, emailVerificado: false };

describe('Aviso de correo sin verificar (V19)', () => {
  it('el cliente con el correo sin verificar ve el aviso con su dirección y puede reenviar el enlace', async () => {
    const fetchSimulado = simularApi(SIN_VERIFICAR, {
      'GET /notificaciones': { estado: 200, cuerpo: [] },
      'POST /auth/reenviar-verificacion': { estado: 202, cuerpo: { mensaje: 'Te enviamos un enlace nuevo' } },
    });
    abrirEn('/cliente/proyectos');

    expect(await screen.findByText('Confirma tu correo')).toBeInTheDocument();
    // La dirección también sale en el menú del panel: se busca solo dentro del aviso
    expect(within(screen.getByRole('region', { name: 'Verificación del correo' })).getByText(/laura\.gomez@correo\.com/)).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'Reenviar el enlace' }));

    expect(await screen.findByText('Te enviamos un enlace nuevo. Revisa tu bandeja de entrada y el correo no deseado.')).toBeInTheDocument();
    expect(fetchSimulado.mock.calls.some(([url, op]) => url === '/api/v1/auth/reenviar-verificacion' && op?.method === 'POST')).toBe(true);
  });

  it('si no se pudo reenviar, muestra el motivo', async () => {
    simularApi(SIN_VERIFICAR, {
      'GET /notificaciones': { estado: 200, cuerpo: [] },
      'POST /auth/reenviar-verificacion': { estado: 409, cuerpo: errores({ mensaje: 'Tu correo ya está verificado' }) },
    });
    abrirEn('/cliente/proyectos');

    await userEvent.click(await screen.findByRole('button', { name: 'Reenviar el enlace' }));
    expect(await screen.findByText('Tu correo ya está verificado')).toBeInTheDocument();
  });

  it.each([
    ['con el correo verificado', { ...LAURA, emailVerificado: true }, '/cliente/proyectos'],
    ['si la API no trae el dato', LAURA, '/cliente/proyectos'],
    ['en el panel del equipo', { ...ANDRES, emailVerificado: false }, '/equipo/proyectos'],
  ])('no aparece %s', async (_caso, usuario, ruta) => {
    simularApi(usuario, { 'GET /notificaciones': { estado: 200, cuerpo: [] } });
    abrirEn(ruta);
    await screen.findByRole('main');
    expect(screen.queryByText('Confirma tu correo')).not.toBeInTheDocument();
  });
});
