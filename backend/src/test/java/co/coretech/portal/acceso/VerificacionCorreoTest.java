package co.coretech.portal.acceso;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.timeout;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.UUID;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import co.coretech.portal.ContenedoresPrueba;
import co.coretech.portal.compartido.service.CorreoSaliente;
import jakarta.servlet.http.Cookie;

/**
 * Verificación del correo de quien se registra con contraseña (V19): el enlace del correo es lo único que demuestra
 * que la dirección es de esa persona. Sin ella, el ingreso con Google o Microsoft no puede fiarse de la cuenta.
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
@Import(ContenedoresPrueba.class)
class VerificacionCorreoTest {

    static final String CLAVE = "Segura2026!";

    @Autowired
    MockMvc mvc;

    @Autowired
    JdbcTemplate jdbc;

    @MockitoBean
    CorreoSaliente correo;

    @Test
    void quienSeRegistraQuedaSinVerificarYRecibeElEnlace() throws Exception {
        String email = correoNuevo();
        Cookie sesion = registrar(email);

        mvc.perform(get("/api/v1/auth/yo").cookie(sesion))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.emailVerificado").value(false));
        assertThat(jdbc.queryForObject("SELECT email_verificado_at IS NULL FROM usuarios WHERE email = ?", Boolean.class, email)).isTrue();

        String token = tokenEnviadoA(email);
        // En la base solo queda el hash: quien lea la tabla no puede usar los enlaces
        assertThat(jdbc.queryForObject("""
                SELECT count(*) FROM tokens_verificacion_correo t JOIN usuarios u ON u.id = t.usuario_id
                 WHERE u.email = ? AND t.token_hash = ?
                """, Integer.class, email, "falso")).isZero();
        assertThat(jdbc.queryForObject("""
                SELECT count(*) FROM tokens_verificacion_correo t JOIN usuarios u ON u.id = t.usuario_id
                 WHERE u.email = ? AND t.token_hash <> ? AND t.usado_at IS NULL
                """, Integer.class, email, token)).isEqualTo(1);
    }

    @Test
    void abrirElEnlaceVerificaElCorreoAunSinSesionYSoloUnaVez() throws Exception {
        String email = correoNuevo();
        Cookie sesion = registrar(email);
        String token = tokenEnviadoA(email);

        // El enlace se puede abrir en otro dispositivo, sin sesión
        mvc.perform(json(post("/api/v1/auth/verificar-correo"), "{\"token\":\"" + token + "\"}"))
                .andExpect(status().isOk());

        mvc.perform(get("/api/v1/auth/yo").cookie(sesion)).andExpect(jsonPath("$.emailVerificado").value(true));
        assertThat(jdbc.queryForObject("SELECT email_verificado_at IS NOT NULL FROM usuarios WHERE email = ?", Boolean.class, email)).isTrue();
        assertThat(jdbc.queryForObject("SELECT count(*) FROM auditoria WHERE accion = 'Verificó su correo' AND entidad_id = ?",
                Integer.class, idDe(email))).isEqualTo(1);

        mvc.perform(json(post("/api/v1/auth/verificar-correo"), "{\"token\":\"" + token + "\"}"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.errores[0].campo").value("token"))
                .andExpect(jsonPath("$.errores[0].mensaje").value("Este enlace ya no es válido, pide uno nuevo"));
    }

    @Test
    void unEnlaceInventadoOVencidoDa422() throws Exception {
        mvc.perform(json(post("/api/v1/auth/verificar-correo"), "{\"token\":\"inventado\"}"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.errores[0].campo").value("token"));
        mvc.perform(json(post("/api/v1/auth/verificar-correo"), "{\"token\":\"\"}"))
                .andExpect(status().isUnprocessableEntity());

        String email = correoNuevo();
        registrar(email);
        String token = tokenEnviadoA(email);
        jdbc.update("UPDATE tokens_verificacion_correo SET expira_at = now() - interval '1 second' WHERE usuario_id = ?::uuid", idDe(email));
        mvc.perform(json(post("/api/v1/auth/verificar-correo"), "{\"token\":\"" + token + "\"}"))
                .andExpect(status().isUnprocessableEntity());
        assertThat(jdbc.queryForObject("SELECT email_verificado_at IS NULL FROM usuarios WHERE email = ?", Boolean.class, email)).isTrue();
    }

    @Test
    void reenviarMandaUnEnlaceNuevoYElAnteriorDejaDeValer() throws Exception {
        String email = correoNuevo();
        Cookie sesion = registrar(email);
        String primero = tokenEnviadoA(email);

        mvc.perform(post("/api/v1/auth/reenviar-verificacion").cookie(sesion)).andExpect(status().isAccepted());

        ArgumentCaptor<String> texto = ArgumentCaptor.forClass(String.class);
        verify(correo, timeout(2000).times(2)).enviar(eq(email), anyString(), texto.capture());
        String segundo = token(texto.getAllValues().get(1));
        assertThat(segundo).isNotEqualTo(primero);
        mvc.perform(json(post("/api/v1/auth/verificar-correo"), "{\"token\":\"" + primero + "\"}"))
                .andExpect(status().isUnprocessableEntity());
        mvc.perform(json(post("/api/v1/auth/verificar-correo"), "{\"token\":\"" + segundo + "\"}"))
                .andExpect(status().isOk());
    }

    @Test
    void reenviarPideSesionYUnCorreoYaVerificadoDa409() throws Exception {
        mvc.perform(post("/api/v1/auth/reenviar-verificacion")).andExpect(status().isUnauthorized());

        String email = correoNuevo();
        Cookie sesion = registrar(email);
        mvc.perform(json(post("/api/v1/auth/verificar-correo"), "{\"token\":\"" + tokenEnviadoA(email) + "\"}")).andExpect(status().isOk());

        mvc.perform(post("/api/v1/auth/reenviar-verificacion").cookie(sesion))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.errores[0].mensaje").value("Tu correo ya está verificado"));
    }

    // ---------------------------------------------------------------- Ayudas

    private Cookie registrar(String email) throws Exception {
        return mvc.perform(json(post("/api/v1/auth/registro"), """
                        {"nombre":"Laura Prueba","email":"%s","celular":"3142208815","empresa":"","password":"%s","confirmacion":"%s","aceptaDatos":true}
                        """.formatted(email, CLAVE, CLAVE)))
                .andExpect(status().isCreated()).andReturn().getResponse().getCookie("sesion");
    }

    private String tokenEnviadoA(String email) {
        ArgumentCaptor<String> texto = ArgumentCaptor.forClass(String.class);
        verify(correo, timeout(2000).atLeastOnce()).enviar(eq(email), anyString(), texto.capture());
        return token(texto.getValue());
    }

    private static String token(String cuerpoDelCorreo) {
        Matcher m = Pattern.compile("/verificar-correo\\?token=([A-Za-z0-9_-]+)").matcher(cuerpoDelCorreo);
        assertThat(m.find()).as("enlace de verificación en el correo").isTrue();
        return m.group(1);
    }

    private String idDe(String email) {
        return jdbc.queryForObject("SELECT id::text FROM usuarios WHERE email = ?", String.class, email);
    }

    private static String correoNuevo() {
        return "ver-" + UUID.randomUUID().toString().substring(0, 10) + "@empresa-cliente.com";
    }

    private static org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder json(
            org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder peticion, String cuerpo) {
        return peticion.contentType(MediaType.APPLICATION_JSON).content(cuerpo);
    }
}
