package co.coretech.portal.agenda;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.hasItem;
import static org.hamcrest.Matchers.hasSize;
import static org.hamcrest.Matchers.not;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import co.coretech.portal.ContenedoresPrueba;
import com.jayway.jsonpath.JsonPath;
import jakarta.servlet.http.Cookie;

/**
 * Horario de atención y días sin atención desde el panel (RN-01, RNF-06): permiso, validaciones (422), estados (404 y 409), la
 * auditoría y los avisos de las citas que quedan afuera. Los festivos oficiales de Colombia no se administran: la API solo
 * muestra y cambia los días que puso la empresa. El horario y los días son de toda la base y otras pruebas dependen de
 * ellos: cada prueba los deja como estaban.
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
@Import(ContenedoresPrueba.class)
class ConfiguracionAgendaTest {

    static final String CLAVE = "Segura2026!";
    /** Un viernes y un miércoles de 2031: lejos de los años con festivos cargados y de las fechas de las demás pruebas. */
    static final LocalDate VIERNES = LocalDate.of(2031, 9, 12);
    static final LocalDate MIERCOLES = LocalDate.of(2031, 9, 10);

    @Autowired
    MockMvc mvc;
    @Autowired
    JdbcTemplate jdbc;
    @Autowired
    PasswordEncoder codificador;

    private List<Map<String, Object>> horarioOriginal;
    private final List<UUID> citasCreadas = new ArrayList<>();

    @BeforeEach
    void guardarHorario() {
        horarioOriginal = jdbc.queryForList("SELECT dia_semana, hora_inicio, hora_fin FROM horario_laboral");
    }

    @AfterEach
    void restaurar() {
        jdbc.update("DELETE FROM horario_laboral");
        for (Map<String, Object> fila : horarioOriginal) {
            jdbc.update("INSERT INTO horario_laboral (dia_semana, hora_inicio, hora_fin) VALUES (?, ?, ?)",
                    fila.get("dia_semana"), fila.get("hora_inicio"), fila.get("hora_fin"));
        }
        jdbc.update("DELETE FROM dias_no_habiles WHERE origen = 'EMPRESA'");
        citasCreadas.forEach(id -> jdbc.update("UPDATE citas SET estado = 'CANCELADA', cancelada_at = now(), cancelada_por = cliente_id WHERE id = ?", id));
    }

    // ---------------------------------------------------------------- Permisos

    @Test
    void sinSesionDa401YSinElPermisoDa403() throws Exception {
        mvc.perform(get("/api/v1/horario-laboral")).andExpect(status().isUnauthorized());
        mvc.perform(get("/api/v1/dias-no-habiles")).andExpect(status().isUnauthorized());

        for (String rol : List.of("CLIENTE", "PRODUCT_OWNER")) {
            Cookie sesion = sesionDe(crearUsuario(rol));
            mvc.perform(get("/api/v1/horario-laboral").cookie(sesion)).andExpect(status().isForbidden());
            mvc.perform(json(put("/api/v1/horario-laboral").cookie(sesion), horario(8, 12, 14, 18))).andExpect(status().isForbidden());
            mvc.perform(get("/api/v1/dias-no-habiles").cookie(sesion)).andExpect(status().isForbidden());
            mvc.perform(json(post("/api/v1/dias-no-habiles").cookie(sesion), "{\"fecha\":\"2031-09-10\",\"motivo\":\"Cierre de la empresa\"}"))
                    .andExpect(status().isForbidden());
            mvc.perform(delete("/api/v1/dias-no-habiles/2031-09-10").cookie(sesion)).andExpect(status().isForbidden());
        }
    }

    // ---------------------------------------------------------------- Horario

    @Test
    void lasCincoFilasDelHorarioVienenConSuNombreYSusTramos() throws Exception {
        mvc.perform(get("/api/v1/horario-laboral").cookie(admin()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.dias", hasSize(5)))
                .andExpect(jsonPath("$.dias[0].dia").value(1))
                .andExpect(jsonPath("$.dias[0].nombre").value("Lunes"))
                .andExpect(jsonPath("$.dias[0].tramos[0].inicio").value("08:00"))
                .andExpect(jsonPath("$.dias[0].tramos[0].fin").value("12:00"))
                .andExpect(jsonPath("$.dias[0].tramos[1].inicio").value("14:00"))
                .andExpect(jsonPath("$.dias[4].nombre").value("Viernes"));
    }

    @Test
    void guardarCambiaElHorarioSeAuditaYSeVeEnElAgendamiento() throws Exception {
        Cookie admin = admin();

        // El viernes solo en la mañana y el lunes con un tramo más corto
        mvc.perform(json(put("/api/v1/horario-laboral").cookie(admin), """
                        {"dias":[
                          {"dia":1,"tramos":[{"inicio":"09:00","fin":"12:00"},{"inicio":"14:00","fin":"18:00"}]},
                          {"dia":2,"tramos":[{"inicio":"08:00","fin":"12:00"},{"inicio":"14:00","fin":"18:00"}]},
                          {"dia":3,"tramos":[{"inicio":"08:00","fin":"12:00"},{"inicio":"14:00","fin":"18:00"}]},
                          {"dia":4,"tramos":[{"inicio":"08:00","fin":"12:00"},{"inicio":"14:00","fin":"18:00"}]},
                          {"dia":5,"tramos":[{"inicio":"08:00","fin":"12:00"}]}
                        ]}"""))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.horario.dias[4].tramos", hasSize(1)))
                .andExpect(jsonPath("$.horario.dias[0].tramos[0].inicio").value("09:00"))
                .andExpect(jsonPath("$.citasFueraDelHorario").isNumber());

        mvc.perform(get("/api/v1/horario-laboral").cookie(admin))
                .andExpect(jsonPath("$.dias[4].tramos", hasSize(1)))
                .andExpect(jsonPath("$.dias[0].tramos[0].inicio").value("09:00"));
        assertThat(jdbc.queryForObject("SELECT count(*) FROM horario_laboral", Integer.class)).isEqualTo(9);
        assertThat(jdbc.queryForObject("SELECT count(*) FROM horario_laboral WHERE actualizado_por IS NOT NULL", Integer.class)).isEqualTo(9);
        assertThat(jdbc.queryForObject("SELECT count(*) FROM auditoria WHERE accion = 'Cambió el horario de atención' AND entidad = 'horario_laboral'",
                Integer.class)).isGreaterThanOrEqualTo(1);
    }

    @Test
    void guardarDiceCuantasCitasPendientesOConfirmadasQuedanFueraDelHorarioNuevo() throws Exception {
        Cookie admin = admin();
        UUID dentro = cita(VIERNES, "10:00", "PENDIENTE");
        UUID fuera = cita(VIERNES, "15:00", "CONFIRMADA");
        String viernesCompleto = horario(8, 12, 14, 18);
        String viernesSoloManana = viernesCompleto.replace(
                "{\"dia\":5,\"tramos\":[{\"inicio\":\"08:00\",\"fin\":\"12:00\"},{\"inicio\":\"14:00\",\"fin\":\"18:00\"}]}",
                "{\"dia\":5,\"tramos\":[{\"inicio\":\"08:00\",\"fin\":\"12:00\"}]}");

        // La base es compartida y tiene citas de otras pruebas: se compara contra el horario completo, donde las dos caben
        int antes = JsonPath.read(mvc.perform(json(put("/api/v1/horario-laboral").cookie(admin), viernesCompleto)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(), "$.citasFueraDelHorario");

        // El viernes por la tarde ya no se atiende: la de las 15:00 queda afuera; la de las 10:00 sigue dentro
        int despues = JsonPath.read(mvc.perform(json(put("/api/v1/horario-laboral").cookie(admin), viernesSoloManana)).andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString(), "$.citasFueraDelHorario");

        assertThat(despues).isGreaterThanOrEqualTo(antes + 1);
        assertThat(dentro).isNotEqualTo(fuera);
        // Las citas no se tocan
        assertThat(jdbc.queryForObject("SELECT estado::text FROM citas WHERE id = ?", String.class, fuera)).isEqualTo("CONFIRMADA");
    }

    @Test
    void unHorarioInvalidoDa422ConSuMensajeYNoCambiaNada() throws Exception {
        Cookie admin = admin();
        List<String> antes = jdbc.queryForList("SELECT dia_semana || ' ' || hora_inicio || ' ' || hora_fin FROM horario_laboral ORDER BY 1", String.class);

        // Horas que no son en punto, fin antes del inicio, tramos que se cruzan, día repetido, día fuera de lunes a viernes y sin ningún horario
        List<String> malos = List.of(
                dia(1, "08:30", "12:00"),
                dia(1, "12:00", "12:00"),
                dia(1, "14:00", "12:00"),
                dia(1, "08:00", "12:00") + "," + dia(1, "11:00", "15:00"),
                "{\"dia\":6,\"tramos\":[{\"inicio\":\"08:00\",\"fin\":\"12:00\"}]}",
                "{\"dia\":1,\"tramos\":[{\"inicio\":\"ocho\",\"fin\":\"12:00\"}]}");
        for (String cuerpoDia : malos) {
            mvc.perform(json(put("/api/v1/horario-laboral").cookie(admin), "{\"dias\":[" + cuerpoDia + "]}"))
                    .andExpect(status().isUnprocessableEntity())
                    .andExpect(jsonPath("$.errores[0].campo").value("horario"));
        }
        mvc.perform(json(put("/api/v1/horario-laboral").cookie(admin), "{\"dias\":[{\"dia\":1,\"tramos\":[]},{\"dia\":2,\"tramos\":[]},{\"dia\":3,\"tramos\":[]},{\"dia\":4,\"tramos\":[]},{\"dia\":5,\"tramos\":[]}]}"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.errores[0].mensaje").value("Deja al menos un tramo de atención en la semana."));
        mvc.perform(json(put("/api/v1/horario-laboral").cookie(admin), "{}")).andExpect(status().isUnprocessableEntity());

        assertThat(jdbc.queryForList("SELECT dia_semana || ' ' || hora_inicio || ' ' || hora_fin FROM horario_laboral ORDER BY 1", String.class))
                .isEqualTo(antes);
    }

    // ---------------------------------------------------------------- Festivos

    @Test
    void laListaSoloTraeLosDiasSinAtencionDeLaEmpresaYNoLosFestivosOficiales() throws Exception {
        jdbc.update("INSERT INTO dias_no_habiles (fecha, motivo, origen) VALUES ('2026-01-05', 'Jornada interna', 'EMPRESA')");
        jdbc.update("INSERT INTO dias_no_habiles (fecha, motivo, origen) VALUES ('2031-09-10', 'Cierre de la empresa', 'EMPRESA')");

        mvc.perform(get("/api/v1/dias-no-habiles").cookie(admin()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[?(@.fecha == '2026-01-05')].pasado").value(true))
                .andExpect(jsonPath("$[?(@.fecha == '2031-09-10')].motivo").value("Cierre de la empresa"))
                .andExpect(jsonPath("$[?(@.fecha == '2031-09-10')].pasado").value(false))
                // El 25 de diciembre es festivo de Colombia: está en el calendario, pero no se administra aquí
                .andExpect(jsonPath("$[*].fecha", not(hasItem("2026-12-25"))));
    }

    @Test
    void agregarUnDiaSinAtencionLoGuardaLoAudita409SiYaEstaYDiceQueCitasQuedanEseDia() throws Exception {
        Cookie admin = admin();
        UUID cita = cita(MIERCOLES, "10:00", "PENDIENTE");
        String codigo = jdbc.queryForObject("SELECT codigo FROM citas WHERE id = ?", String.class, cita);

        int auditadosAntes = jdbc.queryForObject("SELECT count(*) FROM auditoria WHERE accion = 'Agregó un día sin atención' AND entidad_id = '2031-09-10'", Integer.class);
        mvc.perform(json(post("/api/v1/dias-no-habiles").cookie(admin), "{\"fecha\":\"2031-09-10\",\"motivo\":\"  Cierre de la empresa  \"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.fecha").value("2031-09-10"))
                .andExpect(jsonPath("$.motivo").value("Cierre de la empresa"))
                .andExpect(jsonPath("$.citasAfectadas", hasSize(1)))
                .andExpect(jsonPath("$.citasAfectadas[0].codigo").value(codigo));
        assertThat(jdbc.queryForObject("SELECT actualizado_por IS NOT NULL AND origen = 'EMPRESA' FROM dias_no_habiles WHERE fecha = '2031-09-10'", Boolean.class)).isTrue();
        assertThat(jdbc.queryForObject("SELECT count(*) FROM auditoria WHERE accion = 'Agregó un día sin atención' AND entidad_id = '2031-09-10'",
                Integer.class)).isEqualTo(auditadosAntes + 1);

        mvc.perform(get("/api/v1/dias-no-habiles").cookie(admin)).andExpect(jsonPath("$[*].fecha", hasItem("2031-09-10")));
        mvc.perform(json(post("/api/v1/dias-no-habiles").cookie(admin), "{\"fecha\":\"2031-09-10\",\"motivo\":\"Otra vez\"}"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.errores[0].campo").value("fecha"))
                .andExpect(jsonPath("$.errores[0].mensaje").value("Ese día ya está como día sin atención"));
        // Una fecha que ya es festivo de Colombia tampoco se agrega: ya no es hábil
        mvc.perform(json(post("/api/v1/dias-no-habiles").cookie(admin), "{\"fecha\":\"2026-12-25\",\"motivo\":\"Cierre\"}"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.errores[0].mensaje").value("Ese día ya es festivo en Colombia"));
    }

    @Test
    void unFestivoInvalidoDa422() throws Exception {
        Cookie admin = admin();
        String ayer = LocalDate.now().minusDays(1).toString();
        List<String[]> malos = List.of(
                new String[] { "{\"fecha\":\"\",\"motivo\":\"Cierre de la empresa\"}", "fecha" },
                new String[] { "{\"fecha\":\"no es fecha\",\"motivo\":\"Cierre de la empresa\"}", "fecha" },
                new String[] { "{\"fecha\":\"" + ayer + "\",\"motivo\":\"Cierre de la empresa\"}", "fecha" },
                new String[] { "{\"fecha\":\"2031-09-13\",\"motivo\":\"Cierre de la empresa\"}", "fecha" },
                new String[] { "{\"fecha\":\"2099-01-05\",\"motivo\":\"Cierre de la empresa\"}", "fecha" },
                new String[] { "{\"fecha\":\"2031-09-10\",\"motivo\":\"ab\"}", "motivo" },
                new String[] { "{\"fecha\":\"2031-09-10\",\"motivo\":\"" + "x".repeat(81) + "\"}", "motivo" });
        for (String[] malo : malos) {
            mvc.perform(json(post("/api/v1/dias-no-habiles").cookie(admin), malo[0]))
                    .andExpect(status().isUnprocessableEntity())
                    .andExpect(jsonPath("$.errores[0].campo").value(malo[1]));
        }
        mvc.perform(get("/api/v1/dias-no-habiles").cookie(admin)).andExpect(jsonPath("$[*].fecha", not(hasItem("2031-09-13"))));
    }

    @Test
    void quitarUnDiaSinAtencionFuturoLoBorraYSeAudita() throws Exception {
        Cookie admin = admin();
        mvc.perform(json(post("/api/v1/dias-no-habiles").cookie(admin), "{\"fecha\":\"2031-09-10\",\"motivo\":\"Cierre de la empresa\"}"))
                .andExpect(status().isCreated());

        int quitadosAntes = jdbc.queryForObject("SELECT count(*) FROM auditoria WHERE accion = 'Quitó un día sin atención' AND entidad_id = '2031-09-10'", Integer.class);
        mvc.perform(delete("/api/v1/dias-no-habiles/2031-09-10").cookie(admin)).andExpect(status().isNoContent());

        assertThat(jdbc.queryForObject("SELECT count(*) FROM dias_no_habiles WHERE fecha = '2031-09-10'", Integer.class)).isZero();
        assertThat(jdbc.queryForObject("SELECT count(*) FROM auditoria WHERE accion = 'Quitó un día sin atención' AND entidad_id = '2031-09-10'",
                Integer.class)).isEqualTo(quitadosAntes + 1);
        mvc.perform(delete("/api/v1/dias-no-habiles/2031-09-10").cookie(admin)).andExpect(status().isNotFound());
    }

    @Test
    void unDiaQueYaPasoNoSeQuitaYUnFestivoOficialNoSeQuitaNunca() throws Exception {
        Cookie admin = admin();
        jdbc.update("INSERT INTO dias_no_habiles (fecha, motivo, origen) VALUES ('2026-01-05', 'Jornada interna', 'EMPRESA')");

        // Los plazos que ya se contaron dependen de él: se ve, pero no se cambia
        mvc.perform(delete("/api/v1/dias-no-habiles/2026-01-05").cookie(admin))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.errores[0].mensaje").value("Ese día ya pasó y no se puede cambiar"));
        // El festivo de Colombia lo da la ley: nadie lo quita desde el panel, ni futuro ni pasado
        mvc.perform(delete("/api/v1/dias-no-habiles/2026-12-25").cookie(admin))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.errores[0].mensaje").value("Es un festivo oficial de Colombia y no se cambia desde aquí"));
        mvc.perform(delete("/api/v1/dias-no-habiles/2026-01-01").cookie(admin)).andExpect(status().isConflict());
        assertThat(jdbc.queryForObject("SELECT count(*) FROM dias_no_habiles WHERE fecha IN ('2026-01-05', '2026-12-25', '2026-01-01')", Integer.class)).isEqualTo(3);

        mvc.perform(delete("/api/v1/dias-no-habiles/no-es-fecha").cookie(admin)).andExpect(status().isNotFound());
        mvc.perform(delete("/api/v1/dias-no-habiles/2031-09-11").cookie(admin)).andExpect(status().isNotFound());
    }

    // ---------------------------------------------------------------- Ayudas

    private Cookie admin() throws Exception {
        return sesionDe(crearUsuario("ADMINISTRADOR"));
    }

    private String crearUsuario(String rol) {
        String email = "cfg-" + UUID.randomUUID().toString().substring(0, 12) + (rol.equals("CLIENTE") ? "@correo.com" : "@coretechsolutions.co");
        jdbc.update("""
                INSERT INTO usuarios (id, rol_id, nombre, email, celular, password_hash, activo, acepta_datos_at, email_verificado_at)
                SELECT gen_random_uuid(), id, 'Usuario de Prueba', ?, '3001234567', ?, true, now(), now() FROM roles WHERE codigo = ?
                """, email, codificador.encode(CLAVE), rol);
        return email;
    }

    private Cookie sesionDe(String email) throws Exception {
        return mvc.perform(json(post("/api/v1/auth/login"),
                        "{\"email\":\"%s\",\"password\":\"%s\",\"recordarme\":false}".formatted(email, CLAVE)))
                .andExpect(status().isOk()).andReturn().getResponse().getCookie("sesion");
    }

    /** Una cita de prueba en una fecha lejana (hora de Colombia); queda cancelada al terminar para no ocupar la franja. */
    private UUID cita(LocalDate fecha, String hora, String estado) {
        UUID cliente = UUID.fromString(jdbc.queryForObject("""
                INSERT INTO usuarios (id, rol_id, nombre, email, celular, password_hash, activo, acepta_datos_at)
                SELECT gen_random_uuid(), id, 'Cliente de Prueba', ?, '3001234567', 'x', true, now() FROM roles WHERE codigo = 'CLIENTE' RETURNING id::text
                """, String.class, "cfgc-" + UUID.randomUUID().toString().substring(0, 12) + "@correo.com"));
        UUID id = UUID.randomUUID();
        jdbc.update("""
                INSERT INTO citas (id, codigo, cliente_id, servicio_id, fecha_hora, modalidad, descripcion_necesidad, estado, enlace_reunion, confirmada_at)
                VALUES (?, fn_siguiente_codigo_cita(), ?, (SELECT id FROM servicios ORDER BY orden LIMIT 1), ?::timestamptz, ?::modalidad,
                        'Necesito una tienda en línea para vender mis productos.', ?::estado_cita, ?, ?)
                """, id, cliente, fecha + "T" + hora + ":00-05:00", estado.equals("CONFIRMADA") ? "VIRTUAL" : "PRESENCIAL", estado,
                estado.equals("CONFIRMADA") ? "https://meet.google.com/abc-defg-hij" : null,
                estado.equals("CONFIRMADA") ? java.sql.Timestamp.from(java.time.Instant.parse("2031-03-01T15:00:00Z")) : null);
        citasCreadas.add(id);
        return id;
    }

    private static String dia(int dia, String inicio, String fin) {
        return "{\"dia\":%d,\"tramos\":[{\"inicio\":\"%s\",\"fin\":\"%s\"}]}".formatted(dia, inicio, fin);
    }

    /** Los cinco días con los mismos dos tramos (inicio1-fin1 y inicio2-fin2, en horas). */
    private static String horario(int ini1, int fin1, int ini2, int fin2) {
        StringBuilder dias = new StringBuilder();
        for (int d = 1; d <= 5; d++) {
            dias.append(d > 1 ? "," : "").append("{\"dia\":%d,\"tramos\":[{\"inicio\":\"%02d:00\",\"fin\":\"%02d:00\"},{\"inicio\":\"%02d:00\",\"fin\":\"%02d:00\"}]}"
                    .formatted(d, ini1, fin1, ini2, fin2));
        }
        return "{\"dias\":[" + dias + "]}";
    }

    private static MockHttpServletRequestBuilder json(MockHttpServletRequestBuilder peticion, String cuerpo) {
        return peticion.contentType(MediaType.APPLICATION_JSON).content(cuerpo);
    }
}
