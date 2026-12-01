package co.coretech.portal.agenda.repository;

import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import co.coretech.portal.agenda.domain.CitaDelDia;
import co.coretech.portal.agenda.domain.FilaHorario;
import co.coretech.portal.agenda.domain.Festivo;

/**
 * Escribe {@code horario_laboral} y {@code dias_no_habiles} (RN-01, RNF-06). Las lecturas del agendamiento siguen en
 * {@link HorarioLaboral} y en el repositorio de festivos de {@code compartido}; aquí solo está lo que cambia el administrador.
 */
@Repository
public class ConfiguracionAgendaJdbc {

    private static final ZoneId COLOMBIA = ZoneId.of("America/Bogota");

    private final JdbcTemplate jdbc;

    ConfiguracionAgendaJdbc(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public List<FilaHorario> horario() {
        return jdbc.query("SELECT dia_semana, hora_inicio, hora_fin FROM horario_laboral ORDER BY dia_semana, hora_inicio",
                (r, n) -> new FilaHorario(r.getShort(1), r.getObject(2, LocalTime.class), r.getObject(3, LocalTime.class)));
    }

    /** Cambia todo el horario de una vez: lo viejo se borra y lo nuevo se inserta dentro de la misma transacción. */
    public void reemplazarHorario(List<FilaHorario> filas, UUID usuarioId) {
        jdbc.update("DELETE FROM horario_laboral");
        for (FilaHorario f : filas) {
            jdbc.update("INSERT INTO horario_laboral (dia_semana, hora_inicio, hora_fin, actualizado_por) VALUES (?, ?, ?, ?)",
                    f.dia(), f.inicio(), f.fin(), usuarioId);
        }
    }

    /** Solo los días sin atención que puso la empresa: los festivos oficiales no se administran. */
    public List<Festivo> diasSinAtencion() {
        return jdbc.query("SELECT fecha, motivo FROM dias_no_habiles WHERE origen = 'EMPRESA' ORDER BY fecha",
                (r, n) -> new Festivo(r.getObject(1, LocalDate.class), r.getString(2), false));
    }

    public boolean existeFestivo(LocalDate fecha) {
        return Boolean.TRUE.equals(jdbc.queryForObject("SELECT EXISTS (SELECT 1 FROM dias_no_habiles WHERE fecha = ?)", Boolean.class, fecha));
    }

    public Festivo festivo(LocalDate fecha) {
        return jdbc.query("SELECT fecha, motivo, origen FROM dias_no_habiles WHERE fecha = ?",
                (r, n) -> new Festivo(r.getObject(1, LocalDate.class), r.getString(2), "FESTIVO".equals(r.getString(3))), fecha)
                .stream().findFirst().orElse(null);
    }

    public void insertarDiaSinAtencion(LocalDate fecha, String motivo, UUID usuarioId) {
        jdbc.update("INSERT INTO dias_no_habiles (fecha, motivo, origen, actualizado_por) VALUES (?, ?, 'EMPRESA', ?)", fecha, motivo, usuarioId);
    }

    /** Agrega los festivos oficiales que todavía no están; no pisa ninguna fecha. Devuelve cuántos agregó. */
    public int insertarFestivosOficiales(Map<LocalDate, String> festivos) {
        int agregados = 0;
        for (Map.Entry<LocalDate, String> f : festivos.entrySet()) {
            agregados += jdbc.update("INSERT INTO dias_no_habiles (fecha, motivo, origen) VALUES (?, ?, 'FESTIVO') ON CONFLICT (fecha) DO NOTHING",
                    f.getKey(), f.getValue());
        }
        return agregados;
    }

    public int borrarFestivo(LocalDate fecha) {
        return jdbc.update("DELETE FROM dias_no_habiles WHERE fecha = ?", fecha);
    }

    /** Las citas pendientes o confirmadas que todavía no ocurren (desde {@code ahora}). */
    public List<CitaDelDia> citasPorVenir(Instant ahora) {
        return jdbc.query("""
                SELECT codigo, fecha_hora, estado::text FROM citas
                 WHERE estado IN ('PENDIENTE', 'CONFIRMADA') AND fecha_hora > ? ORDER BY fecha_hora
                """, (r, n) -> new CitaDelDia(r.getString(1), r.getTimestamp(2).toInstant(), r.getString(3)), java.sql.Timestamp.from(ahora));
    }

    /** Las citas pendientes o confirmadas de un día de Colombia. */
    public List<CitaDelDia> citasDelDia(LocalDate dia) {
        Instant desde = dia.atStartOfDay(COLOMBIA).toInstant();
        Instant hasta = dia.plusDays(1).atStartOfDay(COLOMBIA).toInstant();
        return jdbc.query("""
                SELECT codigo, fecha_hora, estado::text FROM citas
                 WHERE estado IN ('PENDIENTE', 'CONFIRMADA') AND fecha_hora >= ? AND fecha_hora < ? ORDER BY fecha_hora
                """, (r, n) -> new CitaDelDia(r.getString(1), r.getTimestamp(2).toInstant(), r.getString(3)),
                java.sql.Timestamp.from(desde), java.sql.Timestamp.from(hasta));
    }
}
