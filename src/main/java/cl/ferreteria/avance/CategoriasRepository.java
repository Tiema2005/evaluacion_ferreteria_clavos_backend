package cl.ferreteria.avance;

import java.util.List;
import java.util.Optional;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;
import cl.ferreteria.avance.ProductosRepository.Categoria;

@Repository
class CategoriasRepository {
    private static final RowMapper<Categoria> CATEGORIA = (rs, fila) -> new Categoria(
        rs.getLong("id_categoria"), rs.getString("nombre"), rs.getString("descripcion"));

    private final JdbcTemplate jdbc;

    CategoriasRepository(JdbcTemplate jdbc) { this.jdbc = jdbc; }

    List<Categoria> listar() {
        return jdbc.query("SELECT id_categoria, nombre, descripcion FROM public.categoria ORDER BY nombre", CATEGORIA);
    }

    Optional<Categoria> buscar(long id) {
        return jdbc.query("SELECT id_categoria, nombre, descripcion FROM public.categoria WHERE id_categoria = ?",
            CATEGORIA, id).stream().findFirst();
    }

    boolean nombreRegistrado(String nombre, Long excluirId) {
        String sql = "SELECT EXISTS (SELECT 1 FROM public.categoria WHERE lower(btrim(nombre)) = lower(btrim(?))";
        if (excluirId != null) {
            sql += " AND id_categoria <> ?)";
            return Boolean.TRUE.equals(jdbc.queryForObject(sql, Boolean.class, nombre, excluirId));
        }
        sql += ")";
        return Boolean.TRUE.equals(jdbc.queryForObject(sql, Boolean.class, nombre));
    }

    long crear(String nombre, String descripcion) {
        return jdbc.queryForObject("INSERT INTO public.categoria (nombre, descripcion) VALUES (?, ?) RETURNING id_categoria",
            Long.class, nombre, descripcion);
    }

    boolean actualizar(long id, String nombre, String descripcion) {
        return jdbc.update("UPDATE public.categoria SET nombre = ?, descripcion = ? WHERE id_categoria = ?",
            nombre, descripcion, id) == 1;
    }

    boolean contieneProductos(long id) {
        return Boolean.TRUE.equals(jdbc.queryForObject(
            "SELECT EXISTS (SELECT 1 FROM public.producto WHERE id_categoria = ?)", Boolean.class, id));
    }

    boolean eliminar(long id) {
        return jdbc.update("DELETE FROM public.categoria WHERE id_categoria = ?", id) == 1;
    }
}
