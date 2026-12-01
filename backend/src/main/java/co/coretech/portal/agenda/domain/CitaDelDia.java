package co.coretech.portal.agenda.domain;

import java.time.Instant;

/** Una cita pendiente o confirmada, para avisar cuáles quedan afectadas por un cambio del horario o de los festivos. */
public record CitaDelDia(String codigo, Instant fechaHora, String estado) {
}
