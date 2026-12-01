package co.coretech.portal.agenda.service;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.Map;
import java.util.TreeMap;

/**
 * Los festivos nacionales de Colombia de un año, calculados con las reglas de la ley (RN-01): nadie los escribe a mano.
 * <ul>
 *   <li>Fijos (Ley 51 de 1983): 1 de enero, 1 de mayo, 20 de julio, 7 de agosto, 8 de diciembre y 25 de diciembre.</li>
 *   <li>Trasladables al lunes siguiente (ley Emiliani, si no caen en lunes): Reyes Magos (6 de enero), San José (19 de marzo),
 *       San Pedro y San Pablo (29 de junio), Virgen de Chiquinquirá (9 de julio, Ley 2578 de 2026), Asunción (15 de agosto),
 *       Día de la Raza (12 de octubre), Todos los Santos (1 de noviembre) e Independencia de Cartagena (11 de noviembre).</li>
 *   <li>Según el Domingo de Pascua: Jueves y Viernes Santo (los días mismos), y al lunes Ascensión (+43 días), Corpus Christi
 *       (+64) y Sagrado Corazón (+71).</li>
 * </ul>
 * Si dos festivos caen el mismo día queda una sola fecha con los dos nombres. Vale desde 2026, cuando entró el de la
 * Virgen de Chiquinquirá: antes de esa fecha el cálculo daría un festivo que no existía.
 */
public final class FestivosColombia {

    /** Primer año con las reglas de hoy (Ley 2578 de 2026). */
    public static final int PRIMER_ANIO = 2026;
    private static final String PREFIJO = "Festivo · ";

    private FestivosColombia() {
    }

    /** Fecha → «Festivo · Nombre», ordenado por fecha. */
    public static Map<LocalDate, String> deAnio(int anio) {
        if (anio < PRIMER_ANIO) {
            throw new IllegalArgumentException("Los festivos se calculan desde " + PRIMER_ANIO + ": " + anio);
        }
        Map<LocalDate, String> festivos = new TreeMap<>();
        agregar(festivos, LocalDate.of(anio, 1, 1), "Año Nuevo");
        agregar(festivos, LocalDate.of(anio, 5, 1), "Día del Trabajo");
        agregar(festivos, LocalDate.of(anio, 7, 20), "Día de la Independencia");
        agregar(festivos, LocalDate.of(anio, 8, 7), "Batalla de Boyacá");
        agregar(festivos, LocalDate.of(anio, 12, 8), "Inmaculada Concepción");
        agregar(festivos, LocalDate.of(anio, 12, 25), "Navidad");

        agregar(festivos, alLunes(LocalDate.of(anio, 1, 6)), "Reyes Magos");
        agregar(festivos, alLunes(LocalDate.of(anio, 3, 19)), "San José");
        agregar(festivos, alLunes(LocalDate.of(anio, 6, 29)), "San Pedro y San Pablo");
        agregar(festivos, alLunes(LocalDate.of(anio, 7, 9)), "Virgen de Chiquinquirá");
        agregar(festivos, alLunes(LocalDate.of(anio, 8, 15)), "Asunción de la Virgen");
        agregar(festivos, alLunes(LocalDate.of(anio, 10, 12)), "Día de la Raza");
        agregar(festivos, alLunes(LocalDate.of(anio, 11, 1)), "Todos los Santos");
        agregar(festivos, alLunes(LocalDate.of(anio, 11, 11)), "Independencia de Cartagena");

        LocalDate pascua = pascua(anio);
        agregar(festivos, pascua.minusDays(3), "Jueves Santo");
        agregar(festivos, pascua.minusDays(2), "Viernes Santo");
        agregar(festivos, pascua.plusDays(43), "Ascensión del Señor");
        agregar(festivos, pascua.plusDays(64), "Corpus Christi");
        agregar(festivos, pascua.plusDays(71), "Sagrado Corazón");
        return festivos;
    }

    private static void agregar(Map<LocalDate, String> festivos, LocalDate fecha, String nombre) {
        festivos.merge(fecha, PREFIJO + nombre, (antes, ahora) -> antes + " y " + nombre);
    }

    /** El mismo día si es lunes; si no, el lunes siguiente. */
    private static LocalDate alLunes(LocalDate fecha) {
        int faltan = (DayOfWeek.MONDAY.getValue() - fecha.getDayOfWeek().getValue() + 7) % 7;
        return fecha.plusDays(faltan);
    }

    /** Domingo de Pascua (calendario gregoriano; algoritmo de Meeus, Jones y Butcher). */
    static LocalDate pascua(int anio) {
        int a = anio % 19;
        int b = anio / 100;
        int c = anio % 100;
        int d = b / 4;
        int e = b % 4;
        int f = (b + 8) / 25;
        int g = (b - f + 1) / 3;
        int h = (19 * a + b - d - g + 15) % 30;
        int i = c / 4;
        int k = c % 4;
        int l = (32 + 2 * e + 2 * i - h - k) % 7;
        int m = (a + 11 * h + 22 * l) / 451;
        int mes = (h + l - 7 * m + 114) / 31;
        int dia = (h + l - 7 * m + 114) % 31 + 1;
        return LocalDate.of(anio, mes, dia);
    }
}
