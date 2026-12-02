package co.coretech.portal.agenda.dto;

import java.time.Instant;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.UUID;

import co.coretech.portal.agenda.service.ServicioCitas.CitaConServicio;
import co.coretech.portal.agenda.service.ServicioGestionCitas;
import co.coretech.portal.agenda.domain.CuestionarioCita;
import co.coretech.portal.especialidad.EquipoConsultas;
import jakarta.validation.constraints.Size;
import co.coretech.portal.agenda.domain.Cita;
import co.coretech.portal.agenda.domain.EstadoCita;

/** Cuerpos de /api/v1/citas (flujo 1 de prototipo/docs/hito-1/04-api.md, HU-01 y HU-08). */
public final class DtoCitas {

    private static final ZoneId COLOMBIA = ZoneId.of("America/Bogota");

    private DtoCitas() {
    }

    /**
     * Lo que envía el cliente al confirmar la cita. {@code fechaHora} es el instante que devolvió la disponibilidad.
     * Los {@code @Size} son un tope holgado contra textos desmesurados: se rechazan antes de llegar al servicio. Los
     * campos obligatorios, los límites exactos (sin espacios sobrantes) y las reglas de negocio los valida el
     * servicio, que junta los errores de todos los campos.
     */
    public record SolicitudCita(
            UUID servicioId,
            @Size(max = 64, message = "Elige el día y la hora de la cita") String fechaHora,
            @Size(max = 20, message = "Elige si la reunión es presencial o virtual.") String modalidad,
            @Size(max = 1000, message = "Usa máximo 500 caracteres") String descripcionNecesidad,
            @Size(max = 60, message = "Elige el país donde vives") String pais,
            @Size(max = 60, message = "Elige una zona horaria de la lista") String zonaHoraria) {
    }

    /** Cuerpo opcional al cancelar. El límite exacto (15 a 300) lo valida el servicio. */
    public record SolicitudCancelar(
            @Size(max = 1000, message = "El motivo debe tener entre 15 y 300 caracteres") String motivo) {
    }

    /** 201 al agendar: la hora en la zona del cliente y en la de Colombia (RN-23). */
    public record CitaCreada(UUID citaId, String codigo, EstadoCita estado, String fechaHoraLocal, String fechaHoraColombia) {

        public static CitaCreada de(Cita c) {
            return new CitaCreada(c.getId(), c.getCodigo(), c.getEstado(), local(c), colombia(c.getFechaHora()));
        }
    }

    /** 200 al cancelar. */
    public record CitaCancelada(UUID citaId, EstadoCita estado, Instant canceladaAt) {

        public static CitaCancelada de(Cita c) {
            return new CitaCancelada(c.getId(), c.getEstado(), c.getCanceladaEn());
        }
    }

    /** Una fila de "Mis citas". {@code puedeCancelar}: solo PENDIENTE (RN-11). */
    public record CitaPropia(UUID citaId, String codigo, UUID servicioId, String servicio, EstadoCita estado, String modalidad,
            String fechaHoraLocal, String fechaHoraColombia, String pais, String zonaHoraria, String descripcionNecesidad,
            String enlaceReunion, String motivoCancelacion, boolean puedeCancelar) {

        public static CitaPropia de(CitaConServicio v) {
            Cita c = v.cita();
            return new CitaPropia(c.getId(), c.getCodigo(), c.getServicioId(), v.servicio(), c.getEstado(),
                    c.getModalidad().name(), local(c), colombia(c.getFechaHora()), c.getPais(), c.getZonaHoraria(),
                    c.getDescripcionNecesidad(), c.getEnlaceReunion(), c.getMotivoCancelacion(),
                    c.getEstado() == EstadoCita.PENDIENTE);
        }
    }

    // ------------------------------------------------------------------ administración y equipo (HU-09, HU-10)

    public record Persona(String nombre, String email) {
    }

    public record EquipoCita(UUID equipoId, String productOwner, String emailProductOwner, int integrantes, int proyectosActivos,
            int maxProyectos) {

        public static EquipoCita de(EquipoConsultas.Equipo e, String email) {
            return e == null ? null
                    : new EquipoCita(e.equipoId(), e.productOwner(), email, e.integrantes(), e.proyectosActivos(), e.maxProyectos());
        }
    }

    /** Una cita para el administrador o para el Product Owner: ambas horas (RN-23), el cliente, el equipo y las notas. */
    public record CitaGestion(UUID citaId, String codigo, UUID servicioId, String servicio, EstadoCita estado, String modalidad,
            String fechaHoraLocal, String fechaHoraColombia, String pais, String zonaHoraria, String descripcionNecesidad,
            String enlaceReunion, String notaCliente, String notaAsignacion, String motivoCancelacion, Persona cliente,
            EquipoCita equipo, boolean tieneCuestionario, Instant confirmadaAt, Instant atendidaAt, Instant canceladaAt,
            String canceladaPor) {

        public static CitaGestion de(ServicioGestionCitas.VistaCita v) {
            Cita c = v.cita();
            return new CitaGestion(c.getId(), c.getCodigo(), c.getServicioId(), v.servicio(), c.getEstado(), c.getModalidad().name(),
                    local(c), colombia(c.getFechaHora()), c.getPais(), c.getZonaHoraria(), c.getDescripcionNecesidad(),
                    c.getEnlaceReunion(), c.getNotaCliente(), c.getNotaAsignacion(), c.getMotivoCancelacion(),
                    new Persona(v.clienteNombre(), v.clienteEmail()), EquipoCita.de(v.equipo(), v.emailProductOwner()),
                    v.tieneCuestionario(), c.getConfirmadaEn(), c.getAtendidaEn(), c.getCanceladaEn(), quienCancelo(c));
        }
    }

    /** Lista del administrador con los números de los filtros. */
    public record ListaCitas(java.util.List<CitaGestion> citas, java.util.Map<EstadoCita, Integer> porEstado, int sinEquipo, int total,
            int pagina, int tamano, int totalFiltradas, int totalPaginas) {

        public static ListaCitas de(ServicioGestionCitas.Listado l) {
            return new ListaCitas(l.citas().stream().map(CitaGestion::de).toList(), l.porEstado(), l.sinEquipo(), l.total(),
                    l.pagina(), l.tamano(), l.totalFiltradas(), l.totalPaginas());
        }
    }

    /** Un equipo para elegir al asignar. */
    public record EquipoParaAsignar(UUID equipoId, String productOwner, int integrantes, int proyectosActivos, int maxProyectos,
            int citasProximas) {

        public static EquipoParaAsignar de(ServicioGestionCitas.EquipoConCarga e) {
            return new EquipoParaAsignar(e.equipo().equipoId(), e.equipo().productOwner(), e.equipo().integrantes(),
                    e.equipo().proyectosActivos(), e.equipo().maxProyectos(), e.citasProximas());
        }
    }

    public record SolicitudAsignar(UUID equipoId, String nota) {
    }

    public record SolicitudCancelarAdmin(String motivo) {
    }

    public record SolicitudConfirmar(String enlaceReunion, String nota) {
    }

    public record SolicitudCuestionario(String resumen, String descripcionCliente, String presupuesto, String fechaDeseada,
            String idioma, String urgencia) {
    }

    public record CuestionarioCreado(UUID cuestionarioId, EstadoCita citaEstado) {
    }

    public record ConfirmacionCita(UUID citaId, EstadoCita estado, Instant confirmadaAt) {
    }

    public record CuestionarioVista(UUID cuestionarioId, UUID citaId, String resumen, String descripcionCliente, String presupuesto,
            String fechaDeseada, String idioma, String urgencia, Instant registradoAt) {

        public static CuestionarioVista de(CuestionarioCita q) {
            return new CuestionarioVista(q.id(), q.citaId(), q.resumen(), q.descripcionCliente(), q.presupuesto(),
                    q.fechaDeseada(), q.idioma(), q.urgencia(), q.creadoEn());
        }
    }

    /** CLIENTE si la canceló el propio cliente, ADMINISTRACION si la canceló la administración; nulo si no está cancelada. */
    public static String quienCancelo(Cita c) {
        if (c.getEstado() != EstadoCita.CANCELADA || c.getCanceladaPor() == null) {
            return null;
        }
        return c.getCanceladaPor().equals(c.getClienteId()) ? "CLIENTE" : "ADMINISTRACION";
    }

    private static String local(Cita c) {
        return c.getFechaHora().atZone(ZoneId.of(c.getZonaHoraria())).format(DateTimeFormatter.ISO_OFFSET_DATE_TIME);
    }

    private static String colombia(Instant instante) {
        return instante.atZone(COLOMBIA).format(DateTimeFormatter.ISO_OFFSET_DATE_TIME);
    }
}
