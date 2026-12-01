import { useCallback, useEffect, useState, type FormEvent } from 'react';

import {
  HORAS, fechaConDia, horarioFestivosApi, horarioIgualTodosLosDias, mismoHorarioTodosLosDias, tramoNuevo,
  type CitaAfectada, type DiaHorario, type Festivo, type Horario, type Tramo,
} from '../../administracion/horarioFestivos';
import { ErrorApi } from '../../api/cliente';
import { Alerta } from '../../componentes/Alerta';
import { Boton } from '../../componentes/Boton';
import { Campo } from '../../componentes/Campo';
import { Cargando } from '../../componentes/Cargando';
import { Dialogo } from '../../componentes/Dialogo';
import { useNotificar } from '../../componentes/Notificaciones';
import { useTituloDocumento } from '../../componentes/useTituloDocumento';
import { separarErrores } from '../acceso/erroresFormulario';

const MAX_TRAMOS = 4;

/**
 * Horario y cierres del agendamiento (RN-01, RNF-06). Pantalla nueva sin prototipo, corta a propósito:
 * <ul>
 *   <li>Horario: por defecto un solo horario de lunes a viernes (mañana y tarde). El detalle por día solo se abre si ya hay
 *       días distintos o si se pide. No mueve las citas ya agendadas.</li>
 *   <li>Días sin atención: un día que la empresa decide no atender. Los festivos de Colombia no se muestran ni se cambian:
 *       el sistema los calcula y los mantiene al día solo.</li>
 * </ul>
 */
export function PaginaHorarioFestivos() {
  useTituloDocumento('Horario y cierres');
  return (
    <>
      <div className="encabezado-vista">
        <div>
          <h1 className="encabezado-vista__titulo">Horario y cierres</h1>
          <p className="encabezado-vista__texto">
            Cuándo se pueden agendar citas, en hora de Colombia. Los festivos de Colombia ya están incluidos y se actualizan solos.
          </p>
        </div>
      </div>
      <div className="horario-agenda">
        <SeccionHorario />
        <SeccionDiasSinAtencion />
      </div>
    </>
  );
}

// ------------------------------------------------------------------------------------------------ Horario

function SeccionHorario() {
  const [borrador, setBorrador] = useState<Horario | null>(null);
  const [detallado, setDetallado] = useState(false);
  const [errorCarga, setErrorCarga] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [resultado, setResultado] = useState<{ citasFuera: number } | null>(null);
  const [guardando, setGuardando] = useState(false);

  useEffect(() => {
    horarioFestivosApi.horario()
      .then((h) => {
        setBorrador(h);
        // Con días distintos se muestra el detalle: el horario simple no podría representarlos
        setDetallado(horarioIgualTodosLosDias(h) === null);
      })
      .catch((e) => setErrorCarga(e instanceof ErrorApi ? e.message : 'No pudimos cargar el horario.'));
  }, []);

  const cambiarDia = (dia: number, cambio: (d: DiaHorario) => DiaHorario) => {
    setResultado(null);
    setBorrador((actual) => actual && { dias: actual.dias.map((d) => (d.dia === dia ? cambio(d) : d)) });
  };

  const cambiarParaTodos = (manana: Tramo, tarde: Tramo) => {
    setResultado(null);
    setBorrador(mismoHorarioTodosLosDias(manana, tarde));
  };

  const guardar = async () => {
    if (!borrador) return;
    setGuardando(true);
    setError(null);
    setResultado(null);
    try {
      const respuesta = await horarioFestivosApi.guardarHorario(borrador);
      setBorrador(respuesta.horario);
      setResultado({ citasFuera: respuesta.citasFueraDelHorario });
    } catch (e) {
      const { porCampo, general } = separarErrores(e);
      setError(porCampo.horario ?? general ?? 'No pudimos guardar el horario.');
    } finally {
      setGuardando(false);
    }
  };

  const igual = borrador ? horarioIgualTodosLosDias(borrador) : null;

  return (
    <section className="tarjeta" aria-labelledby="titulo-horario">
      <div className="horario-agenda__cabecera">
        <h2 className="tarjeta__titulo" id="titulo-horario">Horario de atención</h2>
        <span className="horario-agenda__nota">Lunes a viernes · franjas de 1 hora</span>
      </div>

      {errorCarga && <Alerta tipo="error" titulo={errorCarga} />}
      {!borrador && !errorCarga && <Cargando texto="Cargando el horario…" />}

      {borrador && !detallado && igual && (
        <div className="horario-agenda__simple">
          <RangoHoras nombre="Mañana" tramo={igual.manana} alCambiar={(t) => cambiarParaTodos(t, igual.tarde)} />
          <RangoHoras nombre="Tarde" tramo={igual.tarde} alCambiar={(t) => cambiarParaTodos(igual.manana, t)} />
        </div>
      )}
      {borrador && detallado && (
        <div className="horario-agenda__dias">
          {borrador.dias.map((d) => <FilaDia key={d.dia} dia={d} alCambiar={(cambio) => cambiarDia(d.dia, cambio)} />)}
        </div>
      )}

      {borrador && (
        <div className="horario-agenda__acciones">
          <Boton cargando={guardando} onClick={() => void guardar()}>Guardar horario</Boton>
          {!detallado && <Boton variante="fantasma" onClick={() => setDetallado(true)}>Cambiar un día</Boton>}
        </div>
      )}

      {error && <Alerta tipo="error" titulo={error} />}
      {resultado && <Alerta tipo="exito" titulo="Horario guardado" />}
      {resultado && resultado.citasFuera > 0 && (
        <Alerta tipo="advertencia" titulo={`${resultado.citasFuera} ${resultado.citasFuera === 1 ? 'cita pendiente o confirmada quedó' : 'citas pendientes o confirmadas quedaron'} fuera del horario nuevo`}>
          No las movimos ni las cancelamos: revísalas en «Citas».
        </Alerta>
      )}
    </section>
  );
}

/** «Mañana: desde 08:00 hasta 12:00». */
function RangoHoras({ nombre, tramo, alCambiar }: { nombre: string; tramo: Tramo; alCambiar: (t: Tramo) => void }) {
  return (
    <div className="horario-tramo">
      <strong className="horario-tramo__nombre">{nombre}</strong>
      <label className="horario-tramo__campo">
        <span aria-hidden="true">Desde</span>
        <select className="campo__control" aria-label={`${nombre}, desde`} value={tramo.inicio}
                onChange={(e) => alCambiar({ ...tramo, inicio: e.target.value })}>
          {HORAS.map((h) => <option key={h} value={h}>{h}</option>)}
        </select>
      </label>
      <label className="horario-tramo__campo">
        <span aria-hidden="true">Hasta</span>
        <select className="campo__control" aria-label={`${nombre}, hasta`} value={tramo.fin}
                onChange={(e) => alCambiar({ ...tramo, fin: e.target.value })}>
          {HORAS.map((h) => <option key={h} value={h}>{h}</option>)}
        </select>
      </label>
    </div>
  );
}

function FilaDia({ dia, alCambiar }: { dia: DiaHorario; alCambiar: (cambio: (d: DiaHorario) => DiaHorario) => void }) {
  const nombre = dia.nombre.toLowerCase();
  const cambiarTramo = (i: number, campo: 'inicio' | 'fin', valor: string) =>
    alCambiar((d) => ({ ...d, tramos: d.tramos.map((t, j) => (j === i ? { ...t, [campo]: valor } : t)) }));

  return (
    <fieldset className="horario-dia">
      <legend className="horario-dia__nombre">{dia.nombre}</legend>
      <div className="horario-dia__tramos">
        {dia.tramos.length === 0 && <p className="horario-dia__vacio">{dia.nombre}: no se atiende</p>}
        {dia.tramos.map((t, i) => (
          <div className="horario-tramo" key={i}>
            <label className="horario-tramo__campo">
              <span aria-hidden="true">Desde</span>
              <select className="campo__control" aria-label={`${dia.nombre}, tramo ${i + 1}, desde`} value={t.inicio}
                      onChange={(e) => cambiarTramo(i, 'inicio', e.target.value)}>
                {HORAS.map((h) => <option key={h} value={h}>{h}</option>)}
              </select>
            </label>
            <label className="horario-tramo__campo">
              <span aria-hidden="true">Hasta</span>
              <select className="campo__control" aria-label={`${dia.nombre}, tramo ${i + 1}, hasta`} value={t.fin}
                      onChange={(e) => cambiarTramo(i, 'fin', e.target.value)}>
                {HORAS.map((h) => <option key={h} value={h}>{h}</option>)}
              </select>
            </label>
            <Boton variante="fantasma" tamano="pequeno" aria-label={`Quitar el tramo ${i + 1} del ${nombre}`}
                   onClick={() => alCambiar((d) => ({ ...d, tramos: d.tramos.filter((_, j) => j !== i) }))}>
              Quitar
            </Boton>
          </div>
        ))}
      </div>
      {dia.tramos.length < MAX_TRAMOS && (
        <Boton variante="contorno" tamano="pequeno" aria-label={`Agregar tramo el ${nombre}`}
               onClick={() => alCambiar((d) => ({ ...d, tramos: [...d.tramos, tramoNuevo(d.tramos)] }))}>
          Agregar tramo
        </Boton>
      )}
    </fieldset>
  );
}

// ------------------------------------------------------------------------------------------------ Días sin atención

function SeccionDiasSinAtencion() {
  const notificar = useNotificar();
  const [dias, setDias] = useState<Festivo[] | null>(null);
  const [errorCarga, setErrorCarga] = useState<string | null>(null);
  const [fecha, setFecha] = useState('');
  const [motivo, setMotivo] = useState('');
  const [errores, setErrores] = useState<Record<string, string>>({});
  const [errorGeneral, setErrorGeneral] = useState<string | null>(null);
  const [agregando, setAgregando] = useState(false);
  const [afectadas, setAfectadas] = useState<CitaAfectada[]>([]);
  const [porQuitar, setPorQuitar] = useState<Festivo | null>(null);

  const cargar = useCallback(async () => {
    try {
      setDias(await horarioFestivosApi.diasSinAtencion());
      setErrorCarga(null);
    } catch (e) {
      setErrorCarga(e instanceof ErrorApi ? e.message : 'No pudimos cargar los días sin atención.');
    }
  }, []);

  useEffect(() => {
    void cargar();
  }, [cargar]);

  const agregar = async (evento: FormEvent) => {
    evento.preventDefault();
    setAgregando(true);
    setErrores({});
    setErrorGeneral(null);
    setAfectadas([]);
    try {
      const creado = await horarioFestivosApi.agregarDiaSinAtencion(fecha, motivo);
      notificar(`Agregamos el día sin atención del ${fechaConDia(creado.fecha)}`);
      setAfectadas(creado.citasAfectadas);
      setFecha('');
      setMotivo('');
      await cargar();
    } catch (e) {
      const { porCampo, general } = separarErrores(e);
      setErrores(porCampo);
      setErrorGeneral(general);
    } finally {
      setAgregando(false);
    }
  };

  const quitar = async () => {
    if (!porQuitar) return;
    const dia = porQuitar;
    setPorQuitar(null);
    try {
      await horarioFestivosApi.quitarDiaSinAtencion(dia.fecha);
      notificar(`Quitamos el día sin atención del ${fechaConDia(dia.fecha)}`);
    } catch (e) {
      notificar(e instanceof ErrorApi ? e.message : 'No pudimos quitar el día.', 'error');
    }
    await cargar();
  };

  // Los que ya pasaron no se cambian y no interesan: la lista es solo lo que viene
  const proximos = (dias ?? []).filter((d) => !d.pasado);

  return (
    <section className="tarjeta" aria-labelledby="titulo-dias">
      <div className="horario-agenda__cabecera">
        <h2 className="tarjeta__titulo" id="titulo-dias">Días sin atención</h2>
        <span className="horario-agenda__nota">Aparte de los festivos</span>
      </div>

      <form className="horario-agenda__formulario" onSubmit={(e) => void agregar(e)} noValidate>
        <Campo etiqueta="Fecha" error={errores.fecha}>
          <input type="date" value={fecha} onChange={(e) => setFecha(e.target.value)} />
        </Campo>
        <Campo etiqueta="Motivo" error={errores.motivo}>
          <input type="text" value={motivo} onChange={(e) => setMotivo(e.target.value)} maxLength={80} placeholder="Jornada interna" />
        </Campo>
        <Boton type="submit" cargando={agregando} icono="calendarioMas">Agregar día</Boton>
      </form>
      {errorGeneral && <Alerta tipo="error" titulo={errorGeneral} />}
      {afectadas.length > 0 && (
        <Alerta tipo="advertencia" titulo={`Ese día hay ${afectadas.length} ${afectadas.length === 1 ? 'cita agendada' : 'citas agendadas'}`}>
          {`${afectadas.map((c) => `${c.codigo} (${c.hora})`).join(', ')}. No las movimos: reasígnalas o cancélalas en «Citas».`}
        </Alerta>
      )}

      {errorCarga && <Alerta tipo="error" titulo={errorCarga} />}
      {!dias && !errorCarga && <Cargando texto="Cargando…" />}
      {dias && proximos.length === 0 && <p className="horario-agenda__vacio">No hay días sin atención programados.</p>}
      {proximos.length > 0 && (
        <ul className="horario-agenda__lista" aria-label="Días sin atención">
          {proximos.map((d) => (
            <li key={d.fecha}>
              <strong>{fechaConDia(d.fecha)}</strong>
              <span>{d.motivo}</span>
              <Boton variante="fantasma" tamano="pequeno" aria-label={`Quitar el día sin atención del ${fechaConDia(d.fecha)}`} onClick={() => setPorQuitar(d)}>
                Quitar
              </Boton>
            </li>
          ))}
        </ul>
      )}

      <Dialogo
        abierto={porQuitar !== null}
        alCerrar={() => setPorQuitar(null)}
        tono="peligro"
        icono="calendario"
        titulo="¿Quitar este día sin atención?"
        texto={porQuitar && `El ${fechaConDia(porQuitar.fecha)} (${porQuitar.motivo}) vuelve a contar como día hábil: se podrán agendar citas y contarán los plazos.`}
        acciones={
          <>
            <Boton variante="contorno" onClick={() => setPorQuitar(null)}>Cancelar</Boton>
            <Boton variante="peligro" onClick={() => void quitar()}>Quitar día</Boton>
          </>
        }
      />
    </section>
  );
}
