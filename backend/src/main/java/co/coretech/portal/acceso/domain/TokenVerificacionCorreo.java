package co.coretech.portal.acceso.domain;

import java.time.Duration;
import java.time.Instant;
import java.util.UUID;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/**
 * Enlace para verificar el correo de un cliente (V19): vale 48 horas y una sola vez. Como el de recuperación, solo
 * se guarda el hash SHA-256 del token: quien lea la base no puede usar los enlaces.
 */
@Entity
@Table(name = "tokens_verificacion_correo")
public class TokenVerificacionCorreo {

    public static final Duration VIGENCIA = Duration.ofHours(48);

    @Id
    private UUID id;

    @Column(name = "usuario_id")
    private UUID usuarioId;

    @Column(name = "token_hash")
    private String tokenHash;

    @Column(name = "expira_at")
    private Instant expiraEn;

    @Column(name = "usado_at")
    private Instant usadoEn;

    @Column(name = "created_at")
    private Instant creadoEn;

    protected TokenVerificacionCorreo() {
    }

    public static TokenVerificacionCorreo nuevo(UUID usuarioId, String tokenHash, Instant ahora) {
        TokenVerificacionCorreo t = new TokenVerificacionCorreo();
        t.id = UUID.randomUUID();
        t.usuarioId = usuarioId;
        t.tokenHash = tokenHash;
        t.expiraEn = ahora.plus(VIGENCIA);
        t.creadoEn = ahora;
        return t;
    }

    public boolean esValido(Instant ahora) {
        return usadoEn == null && expiraEn.isAfter(ahora);
    }

    public void usar(Instant ahora) {
        usadoEn = ahora;
    }

    public UUID getUsuarioId() {
        return usuarioId;
    }
}
