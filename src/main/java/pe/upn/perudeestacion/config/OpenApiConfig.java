package pe.upn.perudeestacion.config;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import io.swagger.v3.oas.models.Components;
import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Contact;
import io.swagger.v3.oas.models.info.Info;
import io.swagger.v3.oas.models.info.License;
import io.swagger.v3.oas.models.security.SecurityRequirement;
import io.swagger.v3.oas.models.security.SecurityScheme;

/**
 * Documentacion OpenAPI 3 de la API. Swagger UI queda en /swagger-ui.html y el JSON en /v3/api-docs.
 * El boton "Authorize" recibe el token de POST /api/v1/auth/login para probar las operaciones de ADMIN.
 */
@Configuration
public class OpenApiConfig {

    @Bean
    public OpenAPI peruDeEstacionOpenApi() {
        return new OpenAPI()
                .info(new Info()
                        .title("Peru de Estacion API")
                        .version("1.0.0")
                        .description("Alimentos de temporada por departamento y mes, precios de referencia, modulo piloto "
                                + "El Nino (Tumbes, Piura, Lambayeque y Lima), simulador de racion minima y programas de apoyo. "
                                + "Las consultas GET son publicas; las escrituras requieren un token JWT de ADMIN.")
                        .contact(new Contact().name("Palma Tito Lizetty Rebeca").url("https://github.com/LiPalTi/perudeestacion"))
                        .license(new License().name("Uso academico - UPN")))
                .components(new Components().addSecuritySchemes("bearerAuth",
                        new SecurityScheme().type(SecurityScheme.Type.HTTP).scheme("bearer").bearerFormat("JWT")))
                .addSecurityItem(new SecurityRequirement().addList("bearerAuth"));
    }
}
