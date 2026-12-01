package co.coretech.portal;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ActiveProfiles;

import co.coretech.portal.agenda.service.FestivosColombia;
import co.coretech.portal.agenda.service.ServicioConfiguracionAgenda;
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

    @Autowired
    ServicioConfiguracionAgenda configuracion;

    /** El cálculo y los festivos que cargó la migración V18 dicen lo mismo, año por año, fecha por fecha y motivo por motivo. */
    @ParameterizedTest
    @CsvSource({ "2026", "2027", "2028", "2029", "2030" })
    void elCalculoCoincideConLoQueCargoLaMigracion(int ano) {
        Map<LocalDate, String> enLaBase = new TreeMap<>();
        jdbc.query("SELECT fecha, motivo FROM dias_no_habiles WHERE extract(year FROM fecha) = ? AND origen = 'FESTIVO' AND motivo LIKE 'Festivo · %'",
                rs -> {
                    enLaBase.put(rs.getObject(1, LocalDate.class), rs.getString(2));
                }, ano);

        assertThat(FestivosColombia.deAnio(ano)).isEqualTo(enLaBase);
    }

    @Test
    void elCalculoConoceLasReglasDeColombia() {
        // Ley Emiliani: al lunes siguiente, salvo los fijos y Semana Santa; Chiquinquirá desde 2026 (Ley 2578)
        assertThat(FestivosColombia.deAnio(2027)).containsEntry(LocalDate.of(2027, 7, 12), "Festivo · Virgen de Chiquinquirá")
                .containsEntry(LocalDate.of(2027, 3, 25), "Festivo · Jueves Santo")
                .containsEntry(LocalDate.of(2027, 8, 7), "Festivo · Batalla de Boyacá");
        // Cuando dos festivos caen el mismo lunes, queda uno solo con los dos nombres
        assertThat(FestivosColombia.deAnio(2030)).containsEntry(LocalDate.of(2030, 7, 1), "Festivo · San Pedro y San Pablo y Sagrado Corazón");
        assertThat(FestivosColombia.deAnio(2031)).hasSize(19).containsKey(LocalDate.of(2031, 12, 25));
        assertThat(FestivosColombia.deAnio(2025 + 1)).isNotEmpty();
    }

    @Test
    void antesDeLasReglasVigentesNoSeCalcula() {
        org.assertj.core.api.Assertions.assertThatThrownBy(() -> FestivosColombia.deAnio(2025)).isInstanceOf(IllegalArgumentException.class);
    }

    @Test
    void completarCargaLosAniosQueFaltanUnaSolaVez() {
        try {
            int primera = configuracion.completarFestivosOficiales(2040, 2041);
            assertThat(primera).isEqualTo(FestivosColombia.deAnio(2040).size() + FestivosColombia.deAnio(2041).size());
            assertThat(jdbc.queryForObject("SELECT count(*) FROM dias_no_habiles WHERE extract(year FROM fecha) IN (2040, 2041) AND origen = 'FESTIVO'",
                    Integer.class)).isEqualTo(primera);
            assertThat(calendario.esDiaHabil(LocalDate.of(2040, 12, 25))).isFalse();
            // Lo que ya está no se repite ni se pisa
            assertThat(configuracion.completarFestivosOficiales(2040, 2041)).isZero();
        } finally {
            jdbc.update("DELETE FROM dias_no_habiles WHERE extract(year FROM fecha) IN (2040, 2041)");
        }
    }

    @Test
    void completarRespetaUnDiaSinAtencionQueLaEmpresaPusoEnUnaFechaDeFestivo() {
        try {
            jdbc.update("INSERT INTO dias_no_habiles (fecha, motivo, origen) VALUES ('2042-12-25', 'Cierre de la empresa', 'EMPRESA')");

            configuracion.completarFestivosOficiales(2042, 2042);

            assertThat(jdbc.queryForObject("SELECT origen || ' ' || motivo FROM dias_no_habiles WHERE fecha = '2042-12-25'", String.class))
                    .isEqualTo("EMPRESA Cierre de la empresa");
        } finally {
            jdbc.update("DELETE FROM dias_no_habiles WHERE extract(year FROM fecha) = 2042");
        }
    }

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
