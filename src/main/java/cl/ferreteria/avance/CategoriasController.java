package cl.ferreteria.avance;

import java.util.List;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import cl.ferreteria.avance.ProductosRepository.Categoria;
import cl.ferreteria.avance.CategoriasService.Datos;

@RestController
@RequestMapping("/api/v1/categorias")
class CategoriasController {
    private final CategoriasService servicio;

    CategoriasController(CategoriasService servicio) { this.servicio = servicio; }

    @Operation(summary = "Consultar categorías del catálogo público")
    @GetMapping
    List<Categoria> listar() { return servicio.listar(); }

    @Operation(summary = "Crear categoría (solo administrador)",
               security = @SecurityRequirement(name = "bearerAuth"))
    @PostMapping
    ResponseEntity<Categoria> crear(@AuthenticationPrincipal Jwt jwt, @RequestBody Datos datos) {
        return ResponseEntity.status(HttpStatus.CREATED).body(servicio.crear(jwt, datos));
    }

    @Operation(summary = "Actualizar categoría (solo administrador)",
               security = @SecurityRequirement(name = "bearerAuth"))
    @PutMapping("/{id}")
    Categoria modificar(@AuthenticationPrincipal Jwt jwt, @PathVariable long id, @RequestBody Datos datos) {
        return servicio.modificar(jwt, id, datos);
    }

    @Operation(summary = "Eliminar categoría sin productos asociados (solo administrador)",
               security = @SecurityRequirement(name = "bearerAuth"))
    @DeleteMapping("/{id}")
    ResponseEntity<Void> eliminar(@AuthenticationPrincipal Jwt jwt, @PathVariable long id) {
        servicio.eliminar(jwt, id);
        return ResponseEntity.noContent().build();
    }
}
