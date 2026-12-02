package co.coretech.portal.compartido;

import org.springframework.context.annotation.Configuration;

import io.swagger.v3.oas.annotations.OpenAPIDefinition;
import io.swagger.v3.oas.annotations.info.Info;

/**
 * Título del contrato de la API que genera springdoc (se exporta a docs/hito-1/openapi.yaml). Solo se publica en
 * desarrollo: en producción springdoc está apagado.
 */
@Configuration
@OpenAPIDefinition(info = @Info(title = "API del portal CoreTech Solutions", version = "1.0",
        description = "Contrato de la API REST (/api/v1). La sesión viaja en la cookie HttpOnly \"sesion\". "
                + "Las reglas, los códigos de error y los mensajes están en docs/hito-1/04-api.md."))
class ConfiguracionOpenApi {
}
