package co.coretech.portal.agenda.domain;

import java.time.LocalDate;

/** Un día que no cuenta como hábil, tal como está en {@code dias_no_habiles}. */
public record Festivo(LocalDate fecha, String motivo) {
}
