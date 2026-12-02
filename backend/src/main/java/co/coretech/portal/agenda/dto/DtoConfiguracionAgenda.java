package co.coretech.portal.agenda.dto;

import java.time.LocalTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;

import co.coretech.portal.agenda.domain.CitaDelDia;
import co.coretech.portal.agenda.domain.Festivo;
import co.coretech.portal.agenda.domain.FilaHorario;
import co.coretech.portal.agenda.service.ServicioConfiguracionAgenda;

/** Cuerpos de {@code /api/v1/horario-laboral} y {@code /api/v1/dias-no-habiles} (horario y festivos del agendamiento, RN-01). */
public final class DtoConfiguracionAgenda {

    private static final ZoneId COLOMBIA = ZoneId.of("America/Bogota");
    private static final DateTimeFormatter HORA = DateTimeFormatter.ofPattern("HH:mm");

    private DtoConfiguracionAgenda() {
    }

    /** Un tramo de atención con las horas escritas "08:00". */
    public record Tramo(String inicio, String fin) {
    }

    /** Un día de lunes a viernes con sus tramos (sin tramos = ese día no se atiende). */
    public record DiaHorario(Integer dia, String nombre, List<Tramo> tramos) {
    }

    public record Horario(List<DiaHorario> dias) {

        /** Siempre los cinco días, también los que no tienen ningún tramo. */
        public static Horario de(List<FilaHorario> filas) {
            List<DiaHorario> dias = new ArrayList<>();
            for (int d = 1; d <= 5; d++) {
                int dia = d;
                List<Tramo> tramos = filas.stream().filter(f -> f.dia() == dia)
                        .map(f -> new Tramo(f.inicio().format(HORA), f.fin().format(HORA))).toList();
                dias.add(new DiaHorario(dia, ServicioConfiguracionAgenda.NOMBRES_DIAS.get(dia - 1), tramos));
            }
            return new Horario(dias);
        }
    }

    /** Lo que envía la pantalla al guardar: los cinco días completos. */
    public record SolicitudHorario(List<DiaHorario> dias) {

        public List<ServicioConfiguracionAgenda.DatosDia> aDatos() {
            if (dias == null) {
                return List.of();
            }
            return dias.stream().map(d -> d == null ? null : new ServicioConfiguracionAgenda.DatosDia(d.dia(),
                    d.tramos() == null ? List.of() : d.tramos().stream()
                            .map(t -> t == null ? null : new ServicioConfiguracionAgenda.DatosTramo(t.inicio(), t.fin())).toList())).toList();
        }
    }

    /** 200 al guardar: el horario como quedó y cuántas citas pendientes o confirmadas quedaron fuera de él. */
    public record HorarioGuardado(Horario horario, int citasFueraDelHorario) {

        public static HorarioGuardado de(ServicioConfiguracionAgenda.HorarioGuardado g) {
            return new HorarioGuardado(Horario.de(g.filas()), g.citasFueraDelHorario());
        }
    }

    /** Un festivo de la lista; {@code pasado} = ya pasó y no se puede cambiar. */
    public record FestivoVista(String fecha, String motivo, boolean pasado) {

        public static FestivoVista de(ServicioConfiguracionAgenda.FestivoDeLista f) {
            return new FestivoVista(f.festivo().fecha().toString(), f.festivo().motivo(), f.pasado());
        }
    }

    public record SolicitudFestivo(String fecha, String motivo) {
    }

    /** Una cita que ya estaba ese día: se le avisa al administrador para que la reprograme o la cancele. */
    public record CitaAfectada(String codigo, String hora, String estado) {

        static CitaAfectada de(CitaDelDia c) {
            return new CitaAfectada(c.codigo(), LocalTime.from(c.fechaHora().atZone(COLOMBIA)).format(HORA), c.estado());
        }
    }

    /** 201 al agregar un festivo. */
    public record FestivoCreado(String fecha, String motivo, List<CitaAfectada> citasAfectadas) {

        public static FestivoCreado de(ServicioConfiguracionAgenda.FestivoAgregado a) {
            Festivo f = a.festivo();
            return new FestivoCreado(f.fecha().toString(), f.motivo(), a.citasAfectadas().stream().map(CitaAfectada::de).toList());
        }
    }
}
