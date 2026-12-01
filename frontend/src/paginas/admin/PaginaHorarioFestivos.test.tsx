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
const FESTIVOS: Festivo[] = [
  { fecha: '2026-01-01', motivo: 'Festivo · Año Nuevo', pasado: true },
  { fecha: '2026-12-08', motivo: 'Festivo · Inmaculada Concepción', pasado: false },
  { fecha: '2026-12-25', motivo: 'Festivo · Navidad', pasado: false },
];

function abrir(manejadores: Parameters<typeof simularApi>[1] = {}) {
  const fetchSimulado = simularApi(PATRICIA, {
    'GET /horario-laboral': { estado: 200, cuerpo: HORARIO },
    'GET /dias-no-habiles': { estado: 200, cuerpo: FESTIVOS },
    ...manejadores,
  });
  abrirEn('/admin/horario');
  return fetchSimulado;
}

describe('Horario y festivos (RN-01, RNF-06)', () => {
  it('muestra el horario con sus tramos y los festivos que vienen; los que ya pasaron aparecen aparte y sin acción', async () => {
    abrir();

    expect(await screen.findByRole('heading', { level: 1, name: 'Horario y festivos' })).toBeInTheDocument();
    expect(await screen.findByLabelText('Lunes, tramo 1, desde')).toHaveValue('08:00');
    expect(screen.getByLabelText('Viernes, tramo 2, hasta')).toHaveValue('18:00');

    const proximos = await screen.findByRole('table', { name: 'Festivos que vienen' });
    expect(within(proximos).getByText('mar 8 dic 2026')).toBeInTheDocument();
    expect(within(proximos).getByText('Festivo · Navidad')).toBeInTheDocument();
    expect(within(proximos).getAllByRole('button', { name: /^Quitar el festivo/ })).toHaveLength(2);

    const pasados = screen.getByRole('table', { name: 'Festivos que ya pasaron' });
    expect(within(pasados).getByText('jue 1 ene 2026')).toBeInTheDocument();
    expect(within(pasados).queryByRole('button')).not.toBeInTheDocument();
  });

  it('guarda el horario con los cinco días y avisa cuántas citas quedan fuera', async () => {
    const fetchSimulado = abrir({
      'PUT /horario-laboral': { estado: 200, cuerpo: { horario: HORARIO, citasFueraDelHorario: 2 } },
    });
    await userEvent.selectOptions(await screen.findByLabelText('Viernes, tramo 2, hasta'), '17:00');
    await userEvent.click(screen.getByRole('button', { name: 'Quitar el tramo 1 del lunes' }));
    await userEvent.click(screen.getByRole('button', { name: 'Guardar horario' }));

    expect(await screen.findByText('Guardamos el horario nuevo')).toBeInTheDocument();
    expect(screen.getByText(/2 citas pendientes o confirmadas quedaron fuera del horario nuevo/)).toBeInTheDocument();
    const cuerpo = cuerpoEnviado(fetchSimulado, 'PUT', '/horario-laboral') as { dias: DiaHorario[] };
    expect(cuerpo.dias).toHaveLength(5);
    expect(cuerpo.dias[0]?.tramos).toEqual([{ inicio: '14:00', fin: '18:00' }]);
    expect(cuerpo.dias[4]?.tramos[1]).toEqual({ inicio: '14:00', fin: '17:00' });
  });

  it('sin citas afuera solo confirma; un día sin tramos dice que no se atiende y se le puede agregar uno', async () => {
    const fetchSimulado = abrir({
      'PUT /horario-laboral': { estado: 200, cuerpo: { horario: HORARIO, citasFueraDelHorario: 0 } },
    });
    await userEvent.click(await screen.findByRole('button', { name: 'Quitar el tramo 2 del martes' }));
    await userEvent.click(screen.getByRole('button', { name: 'Quitar el tramo 1 del martes' }));
    expect(screen.getByText('Martes: no se atiende')).toBeInTheDocument();

    await userEvent.click(screen.getByRole('button', { name: 'Agregar tramo el martes' }));
    expect(screen.getByLabelText('Martes, tramo 1, desde')).toHaveValue('08:00');
    expect(screen.getByLabelText('Martes, tramo 1, hasta')).toHaveValue('12:00');

    await userEvent.click(screen.getByRole('button', { name: 'Guardar horario' }));
    expect(await screen.findByText('Guardamos el horario nuevo')).toBeInTheDocument();
    expect(screen.queryByText(/quedaron fuera/)).not.toBeInTheDocument();
    expect((cuerpoEnviado(fetchSimulado, 'PUT', '/horario-laboral') as { dias: DiaHorario[] }).dias[1]?.tramos)
      .toEqual([{ inicio: '08:00', fin: '12:00' }]);
  });

  it('si el horario no es válido (422), muestra el mensaje y no dice que se guardó', async () => {
    abrir({
      'PUT /horario-laboral': { estado: 422, cuerpo: errores({ campo: 'horario', mensaje: 'Lunes: los tramos 08:00 a 12:00 y 11:00 a 15:00 se cruzan.' }) },
    });
    await userEvent.click(await screen.findByRole('button', { name: 'Guardar horario' }));

    expect(await screen.findByText('Lunes: los tramos 08:00 a 12:00 y 11:00 a 15:00 se cruzan.')).toBeInTheDocument();
    expect(screen.queryByText('Guardamos el horario nuevo')).not.toBeInTheDocument();
  });

  it('agrega un festivo, recarga la lista y avisa qué citas había ese día', async () => {
    const fetchSimulado = abrir({
      'POST /dias-no-habiles': { estado: 201, cuerpo: { fecha: '2026-12-15', motivo: 'Cierre de fin de año', citasAfectadas: [{ codigo: 'C-0064', hora: '10:00', estado: 'PENDIENTE' }] } },
    });
    await userEvent.type(await screen.findByLabelText('Fecha del festivo'), '2026-12-15');
    await userEvent.type(screen.getByLabelText('Motivo'), 'Cierre de fin de año');
    await userEvent.click(screen.getByRole('button', { name: 'Agregar festivo' }));

    expect(await screen.findByText('Agregamos el festivo del mar 15 dic 2026')).toBeInTheDocument();
    expect(screen.getByText(/C-0064 \(10:00\)/)).toBeInTheDocument();
    expect(cuerpoEnviado(fetchSimulado, 'POST', '/dias-no-habiles')).toEqual({ fecha: '2026-12-15', motivo: 'Cierre de fin de año' });
    // Recargó la lista
    await waitFor(() => expect(fetchSimulado.mock.calls.filter(([url]) => url === '/api/v1/dias-no-habiles').length).toBeGreaterThan(1));
  });

  it('un festivo repetido o inválido muestra el error junto a su campo', async () => {
    abrir({
      'POST /dias-no-habiles': { estado: 409, cuerpo: errores({ campo: 'fecha', mensaje: 'Ese día ya está como festivo' }) },
    });
    await userEvent.type(await screen.findByLabelText('Fecha del festivo'), '2026-12-25');
    await userEvent.type(screen.getByLabelText('Motivo'), 'Navidad');
    await userEvent.click(screen.getByRole('button', { name: 'Agregar festivo' }));

    expect(await screen.findByText('Ese día ya está como festivo')).toBeInTheDocument();
  });

  it('quitar un festivo pide confirmar y luego lo borra', async () => {
    const fetchSimulado = abrir({ 'DELETE /dias-no-habiles/2026-12-25': { estado: 204 } });
    await userEvent.click(await screen.findByRole('button', { name: 'Quitar el festivo del vie 25 dic 2026' }));

    const dialogo = await screen.findByRole('dialog', { name: '¿Quitar este festivo?' });
    expect(within(dialogo).getByText(/vie 25 dic 2026/)).toBeInTheDocument();
    await userEvent.click(within(dialogo).getByRole('button', { name: 'Quitar festivo' }));

    await waitFor(() => expect(fetchSimulado.mock.calls.some(([url, op]) => url === '/api/v1/dias-no-habiles/2026-12-25' && op?.method === 'DELETE')).toBe(true));
    expect(await screen.findByText('Quitamos el festivo del vie 25 dic 2026')).toBeInTheDocument();
  });

  it('si no se puede cargar, lo dice (el encabezado sigue)', async () => {
    simularApi(PATRICIA, {
      'GET /horario-laboral': { estado: 403, cuerpo: errores({ mensaje: 'No tienes permiso para hacer esta acción' }) },
      'GET /dias-no-habiles': { estado: 403, cuerpo: errores({ mensaje: 'No tienes permiso para hacer esta acción' }) },
    });
    abrirEn('/admin/horario');

    expect(await screen.findByRole('heading', { level: 1, name: 'Horario y festivos' })).toBeInTheDocument();
    expect((await screen.findAllByText('No tienes permiso para hacer esta acción')).length).toBeGreaterThan(0);
  });
});
