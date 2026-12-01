import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';

import type { DiaHorario, Festivo, Horario } from '../../administracion/horarioFestivos';
import { PATRICIA, abrirEn, cuerpoEnviado, errores, simularApi } from '../../pruebas/aplicacion';

const NOMBRES = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes'];
const HORARIO: Horario = {
  dias: NOMBRES.map((nombre, i): DiaHorario => ({
    dia: i + 1, nombre,
    tramos: [{ inicio: '08:00', fin: '12:00' }, { inicio: '14:00', fin: '18:00' }],
  })),
};
/** El viernes con la tarde más corta: los días ya no son iguales. */
const HORARIO_DISTINTO: Horario = {
  dias: HORARIO.dias.map((d) => (d.dia === 5 ? { ...d, tramos: [{ inicio: '08:00', fin: '12:00' }, { inicio: '14:00', fin: '17:00' }] } : d)),
};
/** Solo los días sin atención de la empresa: los festivos de Colombia no llegan aquí. */
const CIERRES: Festivo[] = [
  { fecha: '2026-01-05', motivo: 'Jornada interna', pasado: true },
  { fecha: '2026-12-15', motivo: 'Cierre de fin de año', pasado: false },
];

function abrir(manejadores: Parameters<typeof simularApi>[1] = {}, horario: Horario = HORARIO, cierres: Festivo[] = CIERRES) {
  const fetchSimulado = simularApi(PATRICIA, {
    'GET /horario-laboral': { estado: 200, cuerpo: horario },
    'GET /dias-no-habiles': { estado: 200, cuerpo: cierres },
    ...manejadores,
  });
  abrirEn('/admin/horario');
  return fetchSimulado;
}

describe('Horario y cierres (RN-01, RNF-06)', () => {
  it('con el mismo horario todos los días muestra solo la mañana y la tarde, sin un bloque por día', async () => {
    abrir();

    expect(await screen.findByRole('heading', { level: 1, name: 'Horario y cierres' })).toBeInTheDocument();
    expect(await screen.findByLabelText('Mañana, desde')).toHaveValue('08:00');
    expect(screen.getByLabelText('Mañana, hasta')).toHaveValue('12:00');
    expect(screen.getByLabelText('Tarde, desde')).toHaveValue('14:00');
    expect(screen.getByLabelText('Tarde, hasta')).toHaveValue('18:00');
    expect(screen.queryByRole('group', { name: 'Lunes' })).not.toBeInTheDocument();
    expect(screen.getByText(/festivos de Colombia ya están incluidos/)).toBeInTheDocument();
  });

  it('guarda el mismo horario para los cinco días y avisa cuántas citas quedan fuera', async () => {
    const fetchSimulado = abrir({
      'PUT /horario-laboral': { estado: 200, cuerpo: { horario: HORARIO, citasFueraDelHorario: 2 } },
    });
    await userEvent.selectOptions(await screen.findByLabelText('Tarde, hasta'), '17:00');
    await userEvent.click(screen.getByRole('button', { name: 'Guardar horario' }));

    expect(await screen.findByText('Horario guardado')).toBeInTheDocument();
    expect(screen.getByText(/2 citas pendientes o confirmadas quedaron fuera del horario nuevo/)).toBeInTheDocument();
    const cuerpo = cuerpoEnviado(fetchSimulado, 'PUT', '/horario-laboral') as { dias: DiaHorario[] };
    expect(cuerpo.dias).toHaveLength(5);
    for (const dia of cuerpo.dias) {
      expect(dia.tramos).toEqual([{ inicio: '08:00', fin: '12:00' }, { inicio: '14:00', fin: '17:00' }]);
    }
  });

  it('con días distintos los muestra por día (para no perder lo que ya hay)', async () => {
    abrir({}, HORARIO_DISTINTO);

    expect(await screen.findByLabelText('Viernes, tramo 2, hasta')).toHaveValue('17:00');
    expect(screen.getByLabelText('Lunes, tramo 2, hasta')).toHaveValue('18:00');
    expect(screen.queryByLabelText('Mañana, desde')).not.toBeInTheDocument();
  });

  it('«Cambiar un día» abre el detalle por día; se puede quitar y agregar tramos', async () => {
    const fetchSimulado = abrir({
      'PUT /horario-laboral': { estado: 200, cuerpo: { horario: HORARIO, citasFueraDelHorario: 0 } },
    });
    await userEvent.click(await screen.findByRole('button', { name: 'Cambiar un día' }));
    await userEvent.click(await screen.findByRole('button', { name: 'Quitar el tramo 2 del martes' }));
    await userEvent.click(screen.getByRole('button', { name: 'Quitar el tramo 1 del martes' }));
    expect(screen.getByText('Martes: no se atiende')).toBeInTheDocument();

    await userEvent.click(screen.getByRole('button', { name: 'Agregar tramo el martes' }));
    expect(screen.getByLabelText('Martes, tramo 1, desde')).toHaveValue('08:00');
    expect(screen.getByLabelText('Martes, tramo 1, hasta')).toHaveValue('12:00');

    await userEvent.click(screen.getByRole('button', { name: 'Guardar horario' }));
    expect(await screen.findByText('Horario guardado')).toBeInTheDocument();
    expect(screen.queryByText(/quedaron fuera/)).not.toBeInTheDocument();
    expect((cuerpoEnviado(fetchSimulado, 'PUT', '/horario-laboral') as { dias: DiaHorario[] }).dias[1]?.tramos)
      .toEqual([{ inicio: '08:00', fin: '12:00' }]);
  });

  it('si el horario no es válido (422), muestra el mensaje y no dice que se guardó', async () => {
    abrir({
      'PUT /horario-laboral': { estado: 422, cuerpo: errores({ campo: 'horario', mensaje: 'Lunes: el tramo 12:00 a 08:00 termina antes de empezar.' }) },
    });
    await userEvent.click(await screen.findByRole('button', { name: 'Guardar horario' }));

    expect(await screen.findByText('Lunes: el tramo 12:00 a 08:00 termina antes de empezar.')).toBeInTheDocument();
    expect(screen.queryByText('Horario guardado')).not.toBeInTheDocument();
  });

  it('lista solo los días sin atención que vienen; los que ya pasaron no aparecen', async () => {
    abrir();

    const lista = await screen.findByRole('list', { name: 'Días sin atención' });
    expect(within(lista).getByText('mar 15 dic 2026')).toBeInTheDocument();
    expect(within(lista).getByText('Cierre de fin de año')).toBeInTheDocument();
    expect(within(lista).getByRole('button', { name: 'Quitar el día sin atención del mar 15 dic 2026' })).toBeInTheDocument();
    expect(screen.queryByText('Jornada interna')).not.toBeInTheDocument();
  });

  it('sin días sin atención lo dice en una línea', async () => {
    abrir({}, HORARIO, []);

    expect(await screen.findByText('No hay días sin atención programados.')).toBeInTheDocument();
    expect(screen.queryByRole('list', { name: 'Días sin atención' })).not.toBeInTheDocument();
  });

  it('agrega un día sin atención, recarga la lista y avisa qué citas había ese día', async () => {
    const fetchSimulado = abrir({
      'POST /dias-no-habiles': { estado: 201, cuerpo: { fecha: '2026-12-16', motivo: 'Jornada de inventario', citasAfectadas: [{ codigo: 'C-0064', hora: '10:00', estado: 'PENDIENTE' }] } },
    });
    await userEvent.type(await screen.findByLabelText('Fecha'), '2026-12-16');
    await userEvent.type(screen.getByLabelText('Motivo'), 'Jornada de inventario');
    await userEvent.click(screen.getByRole('button', { name: 'Agregar día' }));

    expect(await screen.findByText('Agregamos el día sin atención del mié 16 dic 2026')).toBeInTheDocument();
    expect(screen.getByText(/C-0064 \(10:00\)/)).toBeInTheDocument();
    expect(cuerpoEnviado(fetchSimulado, 'POST', '/dias-no-habiles')).toEqual({ fecha: '2026-12-16', motivo: 'Jornada de inventario' });
    await waitFor(() => expect(fetchSimulado.mock.calls.filter(([url]) => url === '/api/v1/dias-no-habiles').length).toBeGreaterThan(1));
  });

  it('un día repetido o que ya es festivo muestra el error junto a su campo', async () => {
    abrir({
      'POST /dias-no-habiles': { estado: 409, cuerpo: errores({ campo: 'fecha', mensaje: 'Ese día ya es festivo en Colombia' }) },
    });
    await userEvent.type(await screen.findByLabelText('Fecha'), '2026-12-25');
    await userEvent.type(screen.getByLabelText('Motivo'), 'Cierre');
    await userEvent.click(screen.getByRole('button', { name: 'Agregar día' }));

    expect(await screen.findByText('Ese día ya es festivo en Colombia')).toBeInTheDocument();
  });

  it('quitar un día pide confirmar y luego lo borra', async () => {
    const fetchSimulado = abrir({ 'DELETE /dias-no-habiles/2026-12-15': { estado: 204 } });
    await userEvent.click(await screen.findByRole('button', { name: 'Quitar el día sin atención del mar 15 dic 2026' }));

    const dialogo = await screen.findByRole('dialog', { name: '¿Quitar este día sin atención?' });
    expect(within(dialogo).getByText(/mar 15 dic 2026/)).toBeInTheDocument();
    await userEvent.click(within(dialogo).getByRole('button', { name: 'Quitar día' }));

    await waitFor(() => expect(fetchSimulado.mock.calls.some(([url, op]) => url === '/api/v1/dias-no-habiles/2026-12-15' && op?.method === 'DELETE')).toBe(true));
    expect(await screen.findByText('Quitamos el día sin atención del mar 15 dic 2026')).toBeInTheDocument();
  });

  it('si no se puede cargar, lo dice (el encabezado sigue)', async () => {
    simularApi(PATRICIA, {
      'GET /horario-laboral': { estado: 403, cuerpo: errores({ mensaje: 'No tienes permiso para hacer esta acción' }) },
      'GET /dias-no-habiles': { estado: 403, cuerpo: errores({ mensaje: 'No tienes permiso para hacer esta acción' }) },
    });
    abrirEn('/admin/horario');

    expect(await screen.findByRole('heading', { level: 1, name: 'Horario y cierres' })).toBeInTheDocument();
    expect((await screen.findAllByText('No tienes permiso para hacer esta acción')).length).toBeGreaterThan(0);
  });
});
