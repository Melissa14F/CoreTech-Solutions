package co.coretech.portal.acceso.service;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;
import java.util.Map;

import org.springframework.context.ApplicationEventPublisher;
import org.springframework.context.event.EventListener;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import co.coretech.portal.acceso.ClienteRegistrado;
import co.coretech.portal.acceso.domain.TokenVerificacionCorreo;
import co.coretech.portal.acceso.domain.Usuario;
import co.coretech.portal.acceso.repository.TokenVerificacionCorreoRepositorio;
import co.coretech.portal.acceso.repository.UsuarioRepositorio;
import co.coretech.portal.compartido.PropiedadesCoretech;
import co.coretech.portal.compartido.domain.CambioDeValor;
import co.coretech.portal.compartido.domain.CategoriaAuditoria;
import co.coretech.portal.compartido.exception.ConflictoException;
import co.coretech.portal.compartido.exception.NoAutenticadoException;
import co.coretech.portal.compartido.exception.ReglaNegocioException;
import co.coretech.portal.compartido.service.RegistroAuditoria;
import co.coretech.portal.compartido.service.SesionActual;

/**
 * Verificación del correo de los clientes que se registran con contraseña (V19). El registro no comprueba que la
 * dirección sea de quien la escribió: el enlace que llega a ese buzón es lo único que lo demuestra. Sin verificar, la
 * cuenta funciona igual, pero el ingreso con Google o Microsoft no puede darle por buena su contraseña
 * ({@link ServicioIngresoExterno}). El enlace vale 48 horas y se usa una sola vez; en la base solo queda su hash.
 */
@Service
public class ServicioVerificacionCorreo {

    static final String ENLACE_INVALIDO = "Este enlace ya no es válido, pide uno nuevo";
    static final String YA_VERIFICADO = "Tu correo ya está verificado";

    private final UsuarioRepositorio usuarios;
    private final TokenVerificacionCorreoRepositorio tokens;
    private final RegistroAuditoria auditoria;
    private final ApplicationEventPublisher eventos;
    private final PropiedadesCoretech propiedades;
    private final SesionActual sesion;
    private final Clock reloj;
    private final SecureRandom aleatorio = new SecureRandom();

    public ServicioVerificacionCorreo(UsuarioRepositorio usuarios, TokenVerificacionCorreoRepositorio tokens,
            RegistroAuditoria auditoria, ApplicationEventPublisher eventos, PropiedadesCoretech propiedades,
            SesionActual sesion, Clock reloj) {
        this.usuarios = usuarios;
        this.tokens = tokens;
        this.auditoria = auditoria;
        this.eventos = eventos;
        this.propiedades = propiedades;
        this.sesion = sesion;
        this.reloj = reloj;
    }

    /**
     * Al crearse una cuenta de cliente con contraseña se le manda el enlace. Una cuenta que ya nace verificada (la que
     * se crea con Google o Microsoft) no lo necesita. Corre dentro de la transacción del registro: si se revierte, no sale.
     */
    @EventListener
    void alRegistrarse(ClienteRegistrado evento) {
        usuarios.findById(evento.usuarioId()).filter(u -> !u.isEmailVerificado()).ifPresent(this::emitir);
    }

    /** El enlace del correo, abierto con o sin sesión (puede abrirse en otro dispositivo). */
    @Transactional
    public void verificar(String token) {
        Instant ahora = Instant.now(reloj);
        TokenVerificacionCorreo registro = tokens.findByTokenHash(hash(token == null ? "" : token))
                .filter(t -> t.esValido(ahora))
                .orElseThrow(() -> new ReglaNegocioException("token", ENLACE_INVALIDO));
        Usuario usuario = usuarios.findById(registro.getUsuarioId())
                .orElseThrow(() -> new ReglaNegocioException("token", ENLACE_INVALIDO));
        registro.usar(ahora);
        if (!usuario.isEmailVerificado()) {
            usuario.verificarEmail(ahora);
            auditoria.registrarComo(usuario.getId(), CategoriaAuditoria.SEGURIDAD, "Verificó su correo", "usuario",
                    usuario.getId().toString(), Map.of("emailVerificado", CambioDeValor.de(false, true)));
        }
    }

    /** "Reenviar el enlace": para quien tiene sesión y todavía no verificó. Al emitir uno nuevo, los anteriores dejan de valer. */
    @Transactional
    public void reenviar() {
        Usuario usuario = usuarios.findById(sesion.usuario().id())
                .orElseThrow(() -> new NoAutenticadoException("Tu sesión venció, ingresa de nuevo"));
        if (usuario.isEmailVerificado()) {
            throw new ConflictoException(YA_VERIFICADO);
        }
        emitir(usuario);
    }

    /** Todos los días a las 3:05 a. m. de Colombia: borra los enlaces usados o vencidos (conservación de datos, RNF-09). */
    @Scheduled(cron = "0 5 3 * * *", zone = "America/Bogota")
    public int borrarEnlacesVencidos() {
        return tokens.borrarUsadosOVencidos(Instant.now(reloj));
    }

    /** El estado de la cuenta con sesión: lo que la pantalla usa para mostrar el aviso. */
    @Transactional(readOnly = true)
    public boolean correoVerificado(java.util.UUID usuarioId) {
        return usuarios.findById(usuarioId).map(Usuario::isEmailVerificado).orElse(false);
    }

    private void emitir(Usuario usuario) {
        Instant ahora = Instant.now(reloj);
        byte[] bytes = new byte[32];
        aleatorio.nextBytes(bytes);
        String token = Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
        tokens.borrarPendientes(usuario.getId());
        tokens.save(TokenVerificacionCorreo.nuevo(usuario.getId(), hash(token), ahora));
        String enlace = propiedades.urlPortal().replaceAll("/+$", "") + "/verificar-correo?token=" + token;
        eventos.publishEvent(new VerificacionCorreoEmitida(usuario.getEmail(), usuario.getNombre(), enlace));
    }

    static String hash(String token) {
        try {
            byte[] resumen = MessageDigest.getInstance("SHA-256").digest(token.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(resumen);
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException("SHA-256 no está disponible", e);
        }
    }
}
