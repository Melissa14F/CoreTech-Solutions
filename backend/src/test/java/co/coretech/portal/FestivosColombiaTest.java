package co.coretech.portal;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalDate;
import java.util.List;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ActiveProfiles;

import co.coretech.portal.compartido.service.CalendarioHabil;

/**
 * Una base nueva (como la de producción, sin datos de demostración) ya conoce los festivos de Colombia: sin ellos se
 * agendan citas en festivo y los plazos en días hábiles salen mal (RN-01).
 */
@SpringBootTest
@ActiveProfiles("test")
@Import(ContenedoresPrueba.class)
class FestivosColombiaTest {

    @Autowired
    JdbcTemplate jdbc;

    @Autowired
    CalendarioHabil calendario;

    /** En 2030, San Pedro y San Pablo y el Sagrado Corazón caen el mismo lunes: una sola fila. */
    @ParameterizedTest
    @CsvSource({ "2026, 19", "2027, 19", "2028, 19", "2029, 19", "2030, 18" })
    void cadaAnoTraeSusFestivos(int ano, int dias) {
        assertThat(jdbc.queryForObject("""
                SELECT count(*) FROM dias_no_habiles
                 WHERE extract(year FROM fecha) = ? AND motivo LIKE 'Festivo · %'
                """, Integer.class, ano)).isEqualTo(dias);
    }

    @Test
    void ningunFestivoTrasladableCaeFueraDeLunes() {
        // Fijos y Jueves y Viernes Santo caen en su día; los demás se pasan al lunes (Ley 51 de 1983)
        List<String> fueraDeLunes = jdbc.queryForList("""
                SELECT fecha::text FROM dias_no_habiles
                 WHERE motivo LIKE 'Festivo · %' AND extract(isodow FROM fecha) <> 1
                   AND motivo NOT SIMILAR TO '%(Año Nuevo|Trabajo|Independencia|Boyacá|Inmaculada|Navidad|Santo)%'
                """, String.class);
        assertThat(fueraDeLunes).isEmpty();
    }

    @ParameterizedTest
    @CsvSource({
            "2026-12-08", // Inmaculada Concepción
            "2026-12-25", // Navidad
            "2027-03-25", // Jueves Santo
            "2027-07-12", // Virgen de Chiquinquirá (Ley 2578 de 2026), trasladado al lunes
            "2028-01-10", // Reyes Magos, trasladado al lunes
    })
    void unFestivoNoEsDiaHabil(LocalDate fecha) {
        assertThat(calendario.esDiaHabil(fecha)).isFalse();
    }
}
