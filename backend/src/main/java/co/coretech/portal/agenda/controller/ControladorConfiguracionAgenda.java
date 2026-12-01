package co.coretech.portal.agenda.controller;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import co.coretech.portal.agenda.dto.DtoConfiguracionAgenda.FestivoCreado;
import co.coretech.portal.agenda.dto.DtoConfiguracionAgenda.FestivoVista;
import co.coretech.portal.agenda.dto.DtoConfiguracionAgenda.Horario;
import co.coretech.portal.agenda.dto.DtoConfiguracionAgenda.HorarioGuardado;
import co.coretech.portal.agenda.dto.DtoConfiguracionAgenda.SolicitudFestivo;
import co.coretech.portal.agenda.dto.DtoConfiguracionAgenda.SolicitudHorario;
import co.coretech.portal.agenda.service.ServicioConfiguracionAgenda;

/**
 * Horario de atención y festivos del agendamiento (RN-01, RNF-06), solo para quien tenga {@code agenda.configurar}
 * (la administración). Las reglas están en {@link ServicioConfiguracionAgenda}.
 */
@RestController
@RequestMapping("/api/v1")
class ControladorConfiguracionAgenda {

    private static final String PERMISO = "@permisos.tiene('agenda.configurar')";

    private final ServicioConfiguracionAgenda configuracion;

    ControladorConfiguracionAgenda(ServicioConfiguracionAgenda configuracion) {
        this.configuracion = configuracion;
    }

    @GetMapping("/horario-laboral")
    @PreAuthorize(PERMISO)
    Horario horario() {
        return Horario.de(configuracion.horario());
    }

    /** Cambia los cinco días de una vez. 422 con el primer problema; no mueve las citas ya agendadas. */
    @PutMapping("/horario-laboral")
    @PreAuthorize(PERMISO)
    HorarioGuardado guardarHorario(@RequestBody SolicitudHorario solicitud) {
        return HorarioGuardado.de(configuracion.guardarHorario(solicitud.aDatos()));
    }

    @GetMapping("/dias-no-habiles")
    @PreAuthorize(PERMISO)
    List<FestivoVista> festivos() {
        return configuracion.diasSinAtencion().stream().map(FestivoVista::de).toList();
    }

    @PostMapping("/dias-no-habiles")
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize(PERMISO)
    FestivoCreado agregarFestivo(@RequestBody SolicitudFestivo solicitud) {
        return FestivoCreado.de(configuracion.agregarDiaSinAtencion(solicitud.fecha(), solicitud.motivo()));
    }

    @DeleteMapping("/dias-no-habiles/{fecha}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    @PreAuthorize(PERMISO)
    void quitarFestivo(@PathVariable String fecha) {
        configuracion.quitarDiaSinAtencion(fecha);
    }
}
