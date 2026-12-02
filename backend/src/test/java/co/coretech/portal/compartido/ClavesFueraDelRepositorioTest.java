package co.coretech.portal.compartido;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.util.ArrayList;
import java.util.List;
import java.util.regex.Pattern;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.boot.env.YamlPropertySourceLoader;
import org.springframework.core.env.EnumerablePropertySource;
import org.springframework.core.env.PropertySource;
import org.springframework.core.io.ClassPathResource;

/**
 * Ninguna clave ni contraseña va escrita en {@code application.yml}, en ningún perfil (OWASP: exposición de secretos).
 * El valor solo puede llegar por una variable de entorno o generarse al azar al arrancar.
 */
class ClavesFueraDelRepositorioTest {

    private static final Pattern PROPIEDAD_SECRETA = Pattern.compile(".*[.-](secreto|clave|password)$");

    /** {@code ${VARIABLE}}, {@code ${VARIABLE:}}, {@code ${VARIABLE:${random.uuid}}} o {@code ${random.uuid}}. */
    private static final Pattern SIN_VALOR_ESCRITO =
            Pattern.compile("\\$\\{random\\.uuid}|\\$\\{[A-Z_]+(:(\\$\\{random\\.uuid})?)?}");

    @Test
    @DisplayName("application.yml no trae ninguna clave escrita")
    void ningunaClaveVaEscritaEnApplicationYml() throws IOException {
        // Arrange
        List<PropertySource<?>> perfiles =
                new YamlPropertySourceLoader().load("application", new ClassPathResource("application.yml"));
        List<String> secretas = new ArrayList<>();
        List<String> escritas = new ArrayList<>();

        // Act
        for (PropertySource<?> perfil : perfiles) {
            EnumerablePropertySource<?> propiedades = (EnumerablePropertySource<?>) perfil;
            for (String nombre : propiedades.getPropertyNames()) {
                if (PROPIEDAD_SECRETA.matcher(nombre).matches()) {
                    secretas.add(nombre);
                    if (!SIN_VALOR_ESCRITO.matcher(String.valueOf(propiedades.getProperty(nombre))).matches()) {
                        escritas.add(perfil.getName() + " → " + nombre);
                    }
                }
            }
        }

        // Assert
        assertThat(secretas).contains("coretech.sesion.secreto", "coretech.cifrado.clave", "spring.datasource.password");
        assertThat(escritas).isEmpty();
    }
}
