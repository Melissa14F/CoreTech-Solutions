package co.coretech.portal.acceso.service;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

/**
 * Unitarias de {@link ServicioAuditoria#celda(String)}: el CSV de la auditoría (HU-22) lleva texto que escriben otras
 * personas (por ejemplo, el nombre de un cliente) y no debe ejecutarse como fórmula en una hoja de cálculo
 * (OWASP «CSV Injection», CWE-1236).
 */
class CeldaCsvTest {

    @ParameterizedTest
    @ValueSource(strings = {"=1+1", "+1", "-1", "@SUMA(A1)"})
    void neutralizaLosSignosDeFormulaHabituales(String valor) {
        // Act
        String celda = ServicioAuditoria.celda(valor);

        // Assert
        assertThat(celda).isEqualTo("\"'" + valor + "\"");
    }

    @ParameterizedTest
    @ValueSource(strings = {"\t=1+1", "\r=1+1", "＝1+1", "＋1", "－1", "＠SUMA(A1)"})
    void neutralizaTabuladorRetornoDeCarroYSignosDeAnchoCompleto(String valor) {
        // Act
        String celda = ServicioAuditoria.celda(valor);

        // Assert
        assertThat(celda).startsWith("\"'");
    }

    @Test
    void duplicaLasComillas() {
        // Act
        String celda = ServicioAuditoria.celda("a\"b");

        // Assert
        assertThat(celda).isEqualTo("\"a\"\"b\"");
    }

    @Test
    void dejaElTextoNormalComoEsta() {
        // Act
        String celda = ServicioAuditoria.celda("Laura Gómez");

        // Assert
        assertThat(celda).isEqualTo("\"Laura Gómez\"");
    }

    @Test
    void unValorNuloQuedaVacio() {
        // Act
        String celda = ServicioAuditoria.celda(null);

        // Assert
        assertThat(celda).isEqualTo("\"\"");
    }
}
