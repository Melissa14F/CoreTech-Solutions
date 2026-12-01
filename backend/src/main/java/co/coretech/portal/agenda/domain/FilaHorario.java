package co.coretech.portal.agenda.domain;

import java.time.LocalTime;

/** Un tramo de atención de un día de la semana, tal como está en {@code horario_laboral} (1 = lunes … 5 = viernes). */
public record FilaHorario(int dia, LocalTime inicio, LocalTime fin) {
}
