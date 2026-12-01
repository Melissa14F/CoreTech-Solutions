package co.coretech.portal.agenda.domain;

import java.time.LocalDate;

/**
 * Un día que no cuenta como hábil, tal como está en {@code dias_no_habiles}. {@code oficial}: festivo de Colombia (se completa
 * solo y no se cambia desde el panel); si no, un día sin atención que puso la empresa.
 */
public record Festivo(LocalDate fecha, String motivo, boolean oficial) {
}
