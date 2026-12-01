package co.coretech.portal.agenda.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * Mantiene al día los festivos oficiales de Colombia en {@code dias_no_habiles} (RN-01): al arrancar y todos los días a las
 * 3:20 a. m. completa los del año de hoy y los siguientes, así nadie tiene que acordarse de cargarlos.
 */
@Component
class TareaFestivosOficiales {

    private static final Logger LOG = LoggerFactory.getLogger(TareaFestivosOficiales.class);

    private final ServicioConfiguracionAgenda configuracion;

    TareaFestivosOficiales(ServicioConfiguracionAgenda configuracion) {
        this.configuracion = configuracion;
    }

    @EventListener(ApplicationReadyEvent.class)
    @Scheduled(cron = "0 20 3 * * *", zone = "America/Bogota")
    void completar() {
        try {
            int agregados = configuracion.completarFestivosOficiales();
            if (agregados > 0) {
                LOG.info("Se agregaron {} festivos oficiales de Colombia al calendario", agregados);
            }
        } catch (RuntimeException e) {
            LOG.error("No se pudieron completar los festivos oficiales; se vuelve a intentar mañana", e);
        }
    }
}
