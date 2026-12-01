import { screen } from '@testing-library/react';

import { LAURA, abrirEn, cuerpoEnviado, errores, simularApi } from '../../pruebas/aplicacion';

describe('Verificar el correo con el enlace (V19)', () => {
  it('sin token dice que el enlace no es válido y ofrece pedir otro', async () => {
    simularApi(null);
    abrirEn('/verificar-correo');
    expect(await screen.findByText('Este enlace ya no es válido, pide uno nuevo')).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Iniciar sesión' })).toHaveAttribute('href', '/ingresar');
  });

  it('manda el token del enlace una sola vez y confirma que el correo quedó verificado', async () => {
    const fetchSimulado = simularApi(null, {
      'POST /auth/verificar-correo': { estado: 200, cuerpo: { mensaje: 'Listo, tu correo quedó verificado.' } },
    });
    abrirEn('/verificar-correo?token=abc123');

    expect(await screen.findByText('Listo, tu correo quedó verificado.')).toBeInTheDocument();
    expect(cuerpoEnviado(fetchSimulado, 'POST', '/auth/verificar-correo')).toEqual({ token: 'abc123' });
    const envios = fetchSimulado.mock.calls.filter(([url, op]) => url === '/api/v1/auth/verificar-correo' && op?.method === 'POST');
    expect(envios).toHaveLength(1);
    expect(screen.getByRole('link', { name: 'Iniciar sesión' })).toHaveAttribute('href', '/ingresar');
  });

  it('con un enlace vencido o ya usado (422 de token) lo dice y explica cómo pedir otro', async () => {
    simularApi(null, {
      'POST /auth/verificar-correo': { estado: 422, cuerpo: errores({ campo: 'token', mensaje: 'Este enlace ya no es válido, pide uno nuevo' }) },
    });
    abrirEn('/verificar-correo?token=vencido');

    expect(await screen.findByText('Este enlace ya no es válido, pide uno nuevo')).toBeInTheDocument();
    expect(screen.getByText(/Entra a tu cuenta y pide otro/)).toBeInTheDocument();
  });

  it('con sesión iniciada, al terminar lleva a su panel', async () => {
    simularApi(LAURA, {
      'POST /auth/verificar-correo': { estado: 200, cuerpo: { mensaje: 'Listo, tu correo quedó verificado.' } },
    });
    abrirEn('/verificar-correo?token=abc123');

    expect(await screen.findByText('Listo, tu correo quedó verificado.')).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Ir a mi panel' })).toHaveAttribute('href', '/cliente/proyectos');
  });
});
