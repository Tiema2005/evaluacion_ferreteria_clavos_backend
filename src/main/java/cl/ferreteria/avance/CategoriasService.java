package cl.ferreteria.avance;

import java.util.List;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import cl.ferreteria.avance.ProductosRepository.Categoria;

@Service
class CategoriasService {
    record Datos(String nombre, String descripcion) {}

    private final CategoriasRepository categorias;
    private final UsuariosService usuarios;

    CategoriasService(CategoriasRepository categorias, UsuariosService usuarios) {
        this.categorias = categorias;
        this.usuarios = usuarios;
    }

    List<Categoria> listar() { return categorias.listar(); }

    @Transactional
    Categoria crear(Jwt jwt, Datos datos) {
        exigirAdministrador(jwt);
        Datos validos = validar(datos);
        if (categorias.nombreRegistrado(validos.nombre(), null))
            throw error(HttpStatus.CONFLICT, "Ya existe una categoría con ese nombre.");
        try {
            long id = categorias.crear(validos.nombre(), validos.descripcion());
            return categorias.buscar(id).orElseThrow();
        } catch (DataIntegrityViolationException e) {
            throw error(HttpStatus.CONFLICT, "No se pudo registrar la categoría (nombre duplicado o restricción de datos).");
        }
    }

    @Transactional
    Categoria modificar(Jwt jwt, long id, Datos datos) {
        exigirAdministrador(jwt);
        if (id < 1) throw error(HttpStatus.BAD_REQUEST, "ID de categoría inválido.");
        Datos validos = validar(datos);
        if (categorias.buscar(id).isEmpty()) throw error(HttpStatus.NOT_FOUND, "Categoría no encontrada.");
        if (categorias.nombreRegistrado(validos.nombre(), id))
            throw error(HttpStatus.CONFLICT, "Ya existe una categoría con ese nombre.");
        try {
            if (!categorias.actualizar(id, validos.nombre(), validos.descripcion()))
                throw error(HttpStatus.NOT_FOUND, "Categoría no encontrada.");
            return categorias.buscar(id).orElseThrow();
        } catch (DataIntegrityViolationException e) {
            throw error(HttpStatus.CONFLICT, "No se pudo actualizar la categoría (nombre duplicado o restricción de datos).");
        }
    }

    @Transactional
    void eliminar(Jwt jwt, long id) {
        exigirAdministrador(jwt);
        if (id < 1) throw error(HttpStatus.BAD_REQUEST, "ID de categoría inválido.");
        if (categorias.buscar(id).isEmpty()) throw error(HttpStatus.NOT_FOUND, "Categoría no encontrada.");
        if (categorias.contieneProductos(id))
            throw error(HttpStatus.CONFLICT, "La categoría tiene productos asociados. Reasígnalos antes de eliminar.");
        try {
            if (!categorias.eliminar(id)) throw error(HttpStatus.NOT_FOUND, "Categoría no encontrada.");
        } catch (DataIntegrityViolationException e) {
            throw error(HttpStatus.CONFLICT, "La categoría está siendo utilizada por otros registros.");
        }
    }

    private void exigirAdministrador(Jwt jwt) {
        if (!"ADMINISTRADOR".equals(usuarios.usuarioActual(jwt).rol()))
            throw error(HttpStatus.FORBIDDEN, "Solo el administrador puede gestionar categorías.");
    }

    private static Datos validar(Datos datos) {
        if (datos == null) throw error(HttpStatus.BAD_REQUEST, "Envía los datos de la categoría.");
        String nombre = datos.nombre() == null ? "" : datos.nombre().strip();
        String descripcion = datos.descripcion() == null ? "" : datos.descripcion().strip();
        if (nombre.isEmpty() || nombre.length() > 100 || nombre.indexOf('\0') >= 0)
            throw error(HttpStatus.BAD_REQUEST, "El nombre debe tener entre 1 y 100 caracteres válidos.");
        if (descripcion.length() > 500 || descripcion.indexOf('\0') >= 0)
            throw error(HttpStatus.BAD_REQUEST, "La descripción debe tener como máximo 500 caracteres.");
        return new Datos(nombre, descripcion.isEmpty() ? null : descripcion);
    }

    private static ResponseStatusException error(HttpStatus status, String mensaje) {
        return new ResponseStatusException(status, mensaje);
    }
}
