/** Horario de atención y festivos del agendamiento (RN-01, RNF-06): la API de /horario-laboral y /dias-no-habiles. */
import { api } from '../api/cliente';

export interface Tramo {
  /** Hora en punto, "08:00". */
  inicio: string;
  fin: string;
}

export interface DiaHorario {
  /** 1 = lunes … 5 = viernes. */
  dia: number;
  nombre: string;
  tramos: Tramo[];
}

export interface Horario {
  dias: DiaHorario[];
}

export interface HorarioGuardado {
  horario: Horario;
  /** Citas pendientes o confirmadas que no caben en el horario nuevo (no se mueven). */
  citasFueraDelHorario: number;
}

export interface Festivo {
  /** AAAA-MM-DD. */
  fecha: string;
  motivo: string;
  /** Ya pasó: se ve, pero no se cambia. */
  pasado: boolean;
}

export interface CitaAfectada {
  codigo: string;
  /** Hora de Colombia, "10:00". */
  hora: string;
  estado: 'PENDIENTE' | 'CONFIRMADA';
}

export interface FestivoCreado {
  fecha: string;
  motivo: string;
  citasAfectadas: CitaAfectada[];
}

export const horarioFestivosApi = {
  horario: () => api.obtener<Horario>('/horario-laboral'),
  guardarHorario: (horario: Horario) => api.reemplazar<HorarioGuardado>('/horario-laboral', {
    dias: horario.dias.map((d) => ({ dia: d.dia, tramos: d.tramos })),
  }),
  festivos: () => api.obtener<Festivo[]>('/dias-no-habiles'),
  agregarFestivo: (fecha: string, motivo: string) => api.crear<FestivoCreado>('/dias-no-habiles', { fecha, motivo }),
  quitarFestivo: (fecha: string) => api.eliminar<void>(`/dias-no-habiles/${fecha}`),
};

const DIAS = ['dom', 'lun', 'mar', 'mié', 'jue', 'vie', 'sáb'];
const MESES = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

/** "2026-12-08" → "mié 8 dic 2026". Se lee como fecha del calendario: no depende de la zona del navegador. */
export function fechaConDia(fechaIso: string): string {
  const [anio = 0, mes = 1, dia = 1] = fechaIso.split('-').map(Number);
  const diaSemana = new Date(Date.UTC(anio, mes - 1, dia)).getUTCDay();
  return `${DIAS[diaSemana]} ${dia} ${MESES[mes - 1]} ${anio}`;
}

/** Las horas que se pueden elegir: de 00:00 a 23:00, en punto. */
export const HORAS = Array.from({ length: 24 }, (_, h) => `${String(h).padStart(2, '0')}:00`);

/** El tramo que se agrega a un día: una hora a continuación del último (o de 8:00 a 12:00 si no tiene ninguno). */
export function tramoNuevo(tramos: Tramo[]): Tramo {
  const ultimoTramo = tramos.at(-1);
  if (!ultimoTramo) return { inicio: '08:00', fin: '12:00' };
  const inicio = Math.min(Number(ultimoTramo.fin.slice(0, 2)), 22);
  return { inicio: HORAS[inicio] ?? '22:00', fin: HORAS[inicio + 1] ?? '23:00' };
}
