import { useCallback, useEffect, useState, type FormEvent } from 'react';

import {
  HORAS, fechaConDia, horarioFestivosApi, tramoNuevo,
  type CitaAfectada, type DiaHorario, type Festivo, type Horario,
} from '../../administracion/horarioFestivos';
import { ErrorApi } from '../../api/cliente';
import { Alerta } from '../../componentes/Alerta';
import { Boton } from '../../componentes/Boton';
import { Campo } from '../../componentes/Campo';
import { Cargando } from '../../componentes/Cargando';
import { Dialogo } from '../../componentes/Dialogo';
import { EstadoVacio } from '../../componentes/EstadoVacio';
import { useNotificar } from '../../componentes/Notificaciones';
import { Tabla, type ColumnaTabla } from '../../componentes/Tabla';
import { useTituloDocumento } from '../../componentes/useTituloDocumento';
import { separarErrores } from '../acceso/erroresFormulario';

const MAX_TRAMOS = 4;

/**
 * Horario de atención y festivos del agendamiento (RN-01, RNF-06). Pantalla nueva sin prototipo: usa las tarjetas y las
 * tablas del panel. El horario se cambia completo y de una vez; no mueve las citas ya agendadas. Los festivos solo se
 * agregan o quitan de hoy en adelante: los que ya pasaron se ven, pero los plazos ya contados dependen de ellos.
 */
export function PaginaHorarioFestivos() {
  useTituloDocumento('Horario y festivos');
  return (
    <>
      <div className="encabezado-vista">
        <div>
          <h1 className="encabezado-vista__titulo">Horario y festivos</h1>
          <p className="encabezado-vista__texto">
            Las horas en las que los clientes pueden agendar una cita y los días que no cuentan como hábiles. Todo en hora de
            Colombia. El texto «Horario de atención» de la página principal se cambia aparte, en «Contenido del sitio».
          </p>
        </div>
      </div>
      <div className="horario-agenda">
        <SeccionHorario />
        <SeccionFestivos />
      </div>
    </>
  );
}

// ------------------------------------------------------------------------------------------------ Horario

function SeccionHorario() {
  const [borrador, setBorrador] = useState<Horario | null>(null);
  const [errorCarga, setErrorCarga] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [resultado, setResultado] = useState<{ citasFuera: number } | null>(null);
  const [guardando, setGuardando] = useState(false);

  useEffect(() => {
    horarioFestivosApi.horario()
      .then((h) => {
        setBorrador(h);
      })
      .catch((e) => setErrorCarga(e instanceof ErrorApi ? e.message : 'No pudimos cargar el horario.'));
  }, []);

  const cambiarDia = (dia: number, cambio: (d: DiaHorario) => DiaHorario) => {
    setResultado(null);
    setBorrador((actual) => actual && { dias: actual.dias.map((d) => (d.dia === dia ? cambio(d) : d)) });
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

  return (
    <section className="tarjeta" aria-labelledby="titulo-horario">
      <div className="horario-agenda__cabecera">
        <h2 className="tarjeta__titulo" id="titulo-horario">Horario de atención</h2>
        <span className="horario-agenda__nota">Franjas de 1 hora, de lunes a viernes</span>
      </div>
      <p className="horario-agenda__texto">
        Elige las horas en punto. Cambiar el horario no mueve las citas que ya están agendadas: solo cambia lo que los
        clientes pueden elegir de ahora en adelante.
      </p>

      {errorCarga && <Alerta tipo="error" titulo={errorCarga} />}
      {!borrador && !errorCarga && <Cargando texto="Cargando el horario…" />}

      {borrador && (
        <>
          <div className="horario-agenda__dias">
            {borrador.dias.map((d) => <FilaDia key={d.dia} dia={d} alCambiar={(cambio) => cambiarDia(d.dia, cambio)} />)}
          </div>
          <div className="horario-agenda__acciones">
            <Boton cargando={guardando} onClick={() => void guardar()}>Guardar horario</Boton>
          </div>
        </>
      )}

      {error && <Alerta tipo="error" titulo={error} />}
      {resultado && (
        <Alerta tipo="exito" titulo="Guardamos el horario nuevo" />
      )}
      {resultado && resultado.citasFuera > 0 && (
        <Alerta tipo="advertencia" titulo={`${resultado.citasFuera} ${resultado.citasFuera === 1 ? 'cita pendiente o confirmada quedó' : 'citas pendientes o confirmadas quedaron'} fuera del horario nuevo`}>
          No las movimos ni las cancelamos. Revísalas en «Citas» y reasígnalas o cancélalas si hace falta.
        </Alerta>
      )}
    </section>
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
              <span className="solo-lector">{`${dia.nombre}, tramo ${i + 1}, desde`}</span>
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

// ------------------------------------------------------------------------------------------------ Festivos

function SeccionFestivos() {
  const notificar = useNotificar();
  const [festivos, setFestivos] = useState<Festivo[] | null>(null);
  const [errorCarga, setErrorCarga] = useState<string | null>(null);
  const [fecha, setFecha] = useState('');
  const [motivo, setMotivo] = useState('');
  const [errores, setErrores] = useState<Record<string, string>>({});
  const [errorGeneral, setErrorGeneral] = useState<string | null>(null);
  const [agregando, setAgregando] = useState(false);
  const [afectadas, setAfectadas] = useState<{ fecha: string; citas: CitaAfectada[] } | null>(null);
  const [porQuitar, setPorQuitar] = useState<Festivo | null>(null);

  const cargar = useCallback(async () => {
    try {
      setFestivos(await horarioFestivosApi.festivos());
      setErrorCarga(null);
    } catch (e) {
      setErrorCarga(e instanceof ErrorApi ? e.message : 'No pudimos cargar los festivos.');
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
    setAfectadas(null);
    try {
      const creado = await horarioFestivosApi.agregarFestivo(fecha, motivo);
      notificar(`Agregamos el festivo del ${fechaConDia(creado.fecha)}`);
      setAfectadas({ fecha: creado.fecha, citas: creado.citasAfectadas });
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
    const festivo = porQuitar;
    setPorQuitar(null);
    try {
      await horarioFestivosApi.quitarFestivo(festivo.fecha);
      notificar(`Quitamos el festivo del ${fechaConDia(festivo.fecha)}`);
    } catch (e) {
      notificar(e instanceof ErrorApi ? e.message : 'No pudimos quitar el festivo.', 'error');
    }
    await cargar();
  };

  const proximos = (festivos ?? []).filter((f) => !f.pasado);
  const pasados = (festivos ?? []).filter((f) => f.pasado).reverse();

  const columnas = (conAccion: boolean): ColumnaTabla<Festivo>[] => [
    { clave: 'fecha', titulo: 'Fecha', celda: (f) => <strong>{fechaConDia(f.fecha)}</strong> },
    { clave: 'motivo', titulo: 'Motivo', celda: (f) => f.motivo },
    ...(conAccion ? [{
      clave: 'acciones', titulo: 'Acciones', tituloOculto: true,
      celda: (f: Festivo) => (
        <Boton variante="fantasma" tamano="pequeno" aria-label={`Quitar el festivo del ${fechaConDia(f.fecha)}`} onClick={() => setPorQuitar(f)}>
          Quitar
        </Boton>
      ),
    }] : []),
  ];

  return (
    <section className="tarjeta" aria-labelledby="titulo-festivos">
      <div className="horario-agenda__cabecera">
        <h2 className="tarjeta__titulo" id="titulo-festivos">Festivos</h2>
        <span className="horario-agenda__nota">Los próximos primero</span>
      </div>
      <p className="horario-agenda__texto">
        Un festivo no se puede agendar y no cuenta en los plazos de días hábiles. Solo se agregan o se quitan días de hoy en
        adelante: los que ya pasaron se ven, pero no se cambian porque los plazos ya contados dependen de ellos.
      </p>

      <form className="horario-agenda__formulario" onSubmit={(e) => void agregar(e)} noValidate>
        <Campo etiqueta="Fecha del festivo" error={errores.fecha}>
          <input type="date" value={fecha} onChange={(e) => setFecha(e.target.value)} />
        </Campo>
        <Campo etiqueta="Motivo" error={errores.motivo}>
          <input type="text" value={motivo} onChange={(e) => setMotivo(e.target.value)} maxLength={80} placeholder="Festivo · Día de la Raza" />
        </Campo>
        <Boton type="submit" cargando={agregando} icono="calendarioMas">Agregar festivo</Boton>
      </form>
      {errorGeneral && <Alerta tipo="error" titulo={errorGeneral} />}
      {afectadas && afectadas.citas.length > 0 && (
        <Alerta tipo="advertencia" titulo={`Ese día hay ${afectadas.citas.length} ${afectadas.citas.length === 1 ? 'cita' : 'citas'} agendadas`}>
          {`${afectadas.citas.map((c) => `${c.codigo} (${c.hora})`).join(', ')}. No las movimos ni las cancelamos: reasígnalas o cancélalas en «Citas».`}
        </Alerta>
      )}

      {errorCarga && <Alerta tipo="error" titulo={errorCarga} />}
      {!festivos && !errorCarga && <Cargando texto="Cargando los festivos…" />}

      {festivos && (
        <>
          <Tabla
            titulo="Festivos que vienen"
            columnas={columnas(true)}
            filas={proximos}
            claveFila={(f) => f.fecha}
            vacio={<EstadoVacio titulo="No hay festivos próximos" texto="Agrega el siguiente con el formulario de arriba." icono="calendario" />}
          />
          {pasados.length > 0 && (
            <details className="horario-agenda__pasados">
              <summary>{`Festivos que ya pasaron (${pasados.length})`}</summary>
              <Tabla titulo="Festivos que ya pasaron" columnas={columnas(false)} filas={pasados} claveFila={(f) => f.fecha} />
            </details>
          )}
        </>
      )}

      <Dialogo
        abierto={porQuitar !== null}
        alCerrar={() => setPorQuitar(null)}
        tono="peligro"
        icono="calendario"
        titulo="¿Quitar este festivo?"
        texto={porQuitar && `El ${fechaConDia(porQuitar.fecha)} (${porQuitar.motivo}) vuelve a contar como día hábil: se podrán agendar citas y contarán los plazos.`}
        acciones={
          <>
            <Boton variante="contorno" onClick={() => setPorQuitar(null)}>Cancelar</Boton>
            <Boton variante="peligro" onClick={() => void quitar()}>Quitar festivo</Boton>
          </>
        }
      />
    </section>
  );
}
