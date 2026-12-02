package co.coretech.portal.agenda.service;

import java.time.Clock;
import java.time.DayOfWeek;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.format.DateTimeParseException;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import co.coretech.portal.agenda.domain.CitaDelDia;
import co.coretech.portal.agenda.domain.Festivo;
import co.coretech.portal.agenda.domain.FilaHorario;
import co.coretech.portal.agenda.repository.ConfiguracionAgendaJdbc;
import co.coretech.portal.compartido.domain.CambioDeValor;
import co.coretech.portal.compartido.domain.CategoriaAuditoria;
import co.coretech.portal.compartido.exception.ConflictoException;
import co.coretech.portal.compartido.exception.NoEncontradoException;
import co.coretech.portal.compartido.exception.ValidacionException.Acumulador;
import co.coretech.portal.compartido.service.RegistroAuditoria;
import co.coretech.portal.compartido.service.SesionActual;
import co.coretech.portal.compartido.service.Textos;

/**
 * Horario de atención y días sin atención del agendamiento, editables por la administración (RN-01, RNF-06). Lo que cambia
 * aquí lo leen enseguida {@link ServicioDisponibilidad} y {@code CalendarioHabil}: no hay caché.
 * <ul>
 *   <li>Horario: lunes a viernes, uno o varios tramos por día, en horas en punto (las franjas son de 1 hora y el
 *       agendamiento exige que empiecen en punto). No mueve las citas ya agendadas: solo dice cuántas quedan fuera.</li>
 *   <li>Festivos oficiales de Colombia: <b>nadie los administra</b>. Se calculan con la ley ({@link FestivosColombia}) y se
 *       completan solos en {@code dias_no_habiles} para el año de hoy y los siguientes.</li>
 *   <li>Días sin atención: un día que la empresa decide no atender (un cierre, una jornada interna…), además de los festivos.
 *       Solo de hoy en adelante: los plazos ya contados dependen de lo que había. No cancela citas: dice cuáles quedan ese día.</li>
 * </ul>
 */
@Service
public class ServicioConfiguracionAgenda {

    static final ZoneId COLOMBIA = ZoneId.of("America/Bogota");
    static final String CAMPO_HORARIO = "horario";
    static final int MAX_TRAMOS_POR_DIA = 4;
    static final int ANOS_ADELANTE = 5;
    static final int MOTIVO_MIN = 3;
    static final int MOTIVO_MAX = 80;
    static final int ANIOS_DE_FESTIVOS = 3;
    static final String DIA_YA_ESTA = "Ese día ya está como día sin atención";
    static final String FESTIVO_OFICIAL_YA_ESTA = "Ese día ya es festivo en Colombia";
    static final String FESTIVO_OFICIAL_NO_SE_CAMBIA = "Es un festivo oficial de Colombia y no se cambia desde aquí";
    static final String DIA_PASADO = "Ese día ya pasó y no se puede cambiar";
    static final String DIA_NO_EXISTE = "Ese día no está en la lista";
    public static final List<String> NOMBRES_DIAS = List.of("Lunes", "Martes", "Miércoles", "Jueves", "Viernes");

    /** Un tramo como llega de la pantalla: horas escritas "08:00". */
    public record DatosTramo(String inicio, String fin) {
    }

    public record DatosDia(Integer dia, List<DatosTramo> tramos) {
    }

    /** El horario guardado y cuántas citas pendientes o confirmadas quedaron fuera de él. */
    public record HorarioGuardado(List<FilaHorario> filas, int citasFueraDelHorario) {
    }

    /** Un día sin atención recién agregado y las citas que ya había ese día. */
    public record FestivoAgregado(Festivo festivo, List<CitaDelDia> citasAfectadas) {
    }

    /** Un día sin atención de la lista; {@code pasado} = ya no se puede cambiar. */
    public record FestivoDeLista(Festivo festivo, boolean pasado) {
    }

    private final ConfiguracionAgendaJdbc datos;
    private final RegistroAuditoria auditoria;
    private final SesionActual sesion;
    private final Clock reloj;

    public ServicioConfiguracionAgenda(ConfiguracionAgendaJdbc datos, RegistroAuditoria auditoria, SesionActual sesion, Clock reloj) {
        this.datos = datos;
        this.auditoria = auditoria;
        this.sesion = sesion;
        this.reloj = reloj;
    }

    // ------------------------------------------------------------------------------------------- Horario

    @Transactional(readOnly = true)
    public List<FilaHorario> horario() {
        return datos.horario();
    }

    @Transactional
    public HorarioGuardado guardarHorario(List<DatosDia> dias) {
        List<FilaHorario> nuevas = validarHorario(dias);
        List<FilaHorario> antes = datos.horario();
        datos.reemplazarHorario(nuevas, sesion.usuario().id());

        Map<String, CambioDeValor> cambios = new LinkedHashMap<>();
        cambios.put("horario", CambioDeValor.de(resumen(antes), resumen(nuevas)));
        auditoria.registrar(CategoriaAuditoria.SITIO, "Cambió el horario de atención", "horario_laboral", null, cambios);
        return new HorarioGuardado(nuevas, citasFueraDelHorario(nuevas));
    }

    /** Todo el horario o nada: un solo mensaje con el primer problema, como el formulario lo muestra. */
    private List<FilaHorario> validarHorario(List<DatosDia> dias) {
        Acumulador errores = new Acumulador();
        List<FilaHorario> filas = new ArrayList<>();
        Set<Integer> vistos = new HashSet<>();
        if (dias == null || dias.isEmpty()) {
            errores.agregar(CAMPO_HORARIO, "Envía el horario de los cinco días, de lunes a viernes.");
        } else {
            for (DatosDia d : dias) {
                if (d == null || d.dia() == null || d.dia() < 1 || d.dia() > 5) {
                    errores.agregar(CAMPO_HORARIO, "El horario es de lunes a viernes.");
                    continue;
                }
                String nombre = NOMBRES_DIAS.get(d.dia() - 1);
                if (!vistos.add(d.dia())) {
                    errores.agregar(CAMPO_HORARIO, nombre + ": el día viene repetido.");
                    continue;
                }
                List<DatosTramo> tramos = d.tramos() == null ? List.of() : d.tramos();
                if (tramos.size() > MAX_TRAMOS_POR_DIA) {
                    errores.agregar(CAMPO_HORARIO, nombre + ": máximo " + MAX_TRAMOS_POR_DIA + " tramos por día.");
                }
                List<FilaHorario> delDia = new ArrayList<>();
                for (DatosTramo t : tramos) {
                    LocalTime inicio = horaEnPunto(t == null ? null : t.inicio());
                    LocalTime fin = horaEnPunto(t == null ? null : t.fin());
                    if (inicio == null || fin == null) {
                        errores.agregar(CAMPO_HORARIO, nombre + ": escribe las horas en punto, por ejemplo 08:00 o 14:00.");
                    } else if (!fin.isAfter(inicio)) {
                        errores.agregar(CAMPO_HORARIO, nombre + ": el tramo " + hora(inicio) + " a " + hora(fin) + " termina antes de empezar.");
                    } else {
                        delDia.add(new FilaHorario(d.dia(), inicio, fin));
                    }
                }
                delDia.sort(Comparator.comparing(FilaHorario::inicio));
                for (int i = 1; i < delDia.size(); i++) {
                    if (delDia.get(i).inicio().isBefore(delDia.get(i - 1).fin())) {
                        errores.agregar(CAMPO_HORARIO, nombre + ": los tramos " + hora(delDia.get(i - 1).inicio()) + " a " + hora(delDia.get(i - 1).fin())
                                + " y " + hora(delDia.get(i).inicio()) + " a " + hora(delDia.get(i).fin()) + " se cruzan.");
                    }
                }
                filas.addAll(delDia);
            }
            if (vistos.size() < 5 && !errores.tiene(CAMPO_HORARIO)) {
                errores.agregar(CAMPO_HORARIO, "Envía el horario de los cinco días, de lunes a viernes.");
            }
            if (filas.isEmpty() && !errores.tiene(CAMPO_HORARIO)) {
                errores.agregar(CAMPO_HORARIO, "Deja al menos un tramo de atención en la semana.");
            }
        }
        errores.lanzarSiHay();
        filas.sort(Comparator.comparingInt(FilaHorario::dia).thenComparing(FilaHorario::inicio));
        return filas;
    }

    /** "08:00" → 8:00; null si no es una hora en punto del mismo día (de 00:00 a 23:00). */
    private static LocalTime horaEnPunto(String texto) {
        if (texto == null) {
            return null;
        }
        try {
            LocalTime hora = LocalTime.parse(texto.trim());
            return hora.getMinute() == 0 && hora.getSecond() == 0 && hora.getNano() == 0 ? hora : null;
        } catch (DateTimeParseException e) {
            return null;
        }
    }

    private static String hora(LocalTime hora) {
        return hora.toString();
    }

    private static String resumen(List<FilaHorario> filas) {
        Map<Integer, List<String>> porDia = new LinkedHashMap<>();
        for (FilaHorario f : filas) {
            porDia.computeIfAbsent(f.dia(), d -> new ArrayList<>()).add(f.inicio() + "-" + f.fin());
        }
        List<String> partes = new ArrayList<>();
        porDia.forEach((dia, tramos) -> partes.add(NOMBRES_DIAS.get(dia - 1).substring(0, 3) + " " + String.join(", ", tramos)));
        return partes.isEmpty() ? "sin horario" : String.join("; ", partes);
    }

    /** Cuántas citas pendientes o confirmadas que aún no ocurren no caben en el horario nuevo (una franja dura 1 hora). */
    private int citasFueraDelHorario(List<FilaHorario> horario) {
        int fuera = 0;
        for (CitaDelDia c : datos.citasPorVenir(Instant.now(reloj))) {
            var local = c.fechaHora().atZone(COLOMBIA);
            DayOfWeek dia = local.getDayOfWeek();
            LocalTime inicio = local.toLocalTime();
            boolean dentro = dia.getValue() <= 5 && horario.stream().anyMatch(f -> f.dia() == dia.getValue()
                    && !inicio.isBefore(f.inicio()) && !inicio.plusHours(1).isAfter(f.fin()) && inicio.plusHours(1).isAfter(inicio));
            if (!dentro) {
                fuera++;
            }
        }
        return fuera;
    }

    // ------------------------------------------------------------------------------------------- Días sin atención

    @Transactional(readOnly = true)
    public List<FestivoDeLista> diasSinAtencion() {
        LocalDate hoy = LocalDate.now(reloj);
        return datos.diasSinAtencion().stream().map(f -> new FestivoDeLista(f, f.fecha().isBefore(hoy))).toList();
    }

    @Transactional
    public FestivoAgregado agregarDiaSinAtencion(String fechaTexto, String motivoTexto) {
        LocalDate hoy = LocalDate.now(reloj);
        Acumulador errores = new Acumulador();
        LocalDate fecha = fecha(fechaTexto);
        if (fecha == null) {
            errores.agregar("fecha", "Elige la fecha.");
        } else if (fecha.isBefore(hoy)) {
            errores.agregar("fecha", DIA_PASADO);
        } else if (fecha.isAfter(hoy.plusYears(ANOS_ADELANTE))) {
            errores.agregar("fecha", "Elige una fecha de los próximos " + ANOS_ADELANTE + " años.");
        } else if (fecha.getDayOfWeek() == DayOfWeek.SATURDAY || fecha.getDayOfWeek() == DayOfWeek.SUNDAY) {
            errores.agregar("fecha", "Ese día cae en fin de semana: ya no cuenta como hábil.");
        }
        String motivo = Textos.limpio(motivoTexto);
        if (motivo.length() < MOTIVO_MIN) {
            errores.agregar("motivo", "Escribe el motivo (al menos " + MOTIVO_MIN + " caracteres).");
        } else if (motivo.length() > MOTIVO_MAX) {
            errores.agregar("motivo", "Escribe máximo " + MOTIVO_MAX + " caracteres.");
        }
        errores.lanzarSiHay();
        Festivo existente = datos.festivo(fecha);
        if (existente != null) {
            throw new ConflictoException("fecha", existente.oficial() ? FESTIVO_OFICIAL_YA_ESTA : DIA_YA_ESTA);
        }

        datos.insertarDiaSinAtencion(fecha, motivo, sesion.usuario().id());
        Map<String, CambioDeValor> cambios = new LinkedHashMap<>();
        cambios.put("fecha", CambioDeValor.nuevo(fecha.toString()));
        cambios.put("motivo", CambioDeValor.nuevo(motivo));
        auditoria.registrar(CategoriaAuditoria.SITIO, "Agregó un día sin atención", "dia_no_habil", fecha.toString(), cambios);
        return new FestivoAgregado(new Festivo(fecha, motivo, false), datos.citasDelDia(fecha));
    }

    @Transactional
    public void quitarDiaSinAtencion(String fechaTexto) {
        LocalDate fecha = fecha(fechaTexto);
        Festivo dia = fecha == null ? null : datos.festivo(fecha);
        if (dia == null) {
            throw new NoEncontradoException(DIA_NO_EXISTE);
        }
        if (dia.oficial()) {
            throw new ConflictoException(FESTIVO_OFICIAL_NO_SE_CAMBIA);
        }
        if (fecha.isBefore(LocalDate.now(reloj))) {
            throw new ConflictoException(DIA_PASADO);
        }
        datos.borrarFestivo(fecha);
        Map<String, CambioDeValor> cambios = new LinkedHashMap<>();
        cambios.put("fecha", CambioDeValor.de(fecha.toString(), null));
        cambios.put("motivo", CambioDeValor.de(dia.motivo(), null));
        auditoria.registrar(CategoriaAuditoria.SITIO, "Quitó un día sin atención", "dia_no_habil", fecha.toString(), cambios);
    }

    // ------------------------------------------------------------------------------------------- Festivos oficiales

    /** Agrega los festivos de Colombia de {@code desdeAnio} a {@code hastaAnio} que todavía no están; no repite ni pisa. */
    @Transactional
    public int completarFestivosOficiales(int desdeAnio, int hastaAnio) {
        int agregados = 0;
        for (int anio = Math.max(desdeAnio, FestivosColombia.PRIMER_ANIO); anio <= hastaAnio; anio++) {
            agregados += datos.insertarFestivosOficiales(FestivosColombia.deAnio(anio));
        }
        return agregados;
    }

    /** Del año de hoy a {@value #ANIOS_DE_FESTIVOS} años adelante: así el calendario nunca se queda sin festivos. */
    @Transactional
    public int completarFestivosOficiales() {
        int anio = LocalDate.now(reloj).getYear();
        return completarFestivosOficiales(anio, anio + ANIOS_DE_FESTIVOS);
    }

    private static LocalDate fecha(String texto) {
        if (texto == null || texto.isBlank()) {
            return null;
        }
        try {
            return LocalDate.parse(texto.trim());
        } catch (DateTimeParseException e) {
            return null;
        }
    }
}
