package cl.ferreteria.avance;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.server.ResponseStatusException;
import cl.ferreteria.avance.CategoriasService.Datos;
import cl.ferreteria.avance.ProductosRepository.Categoria;
import cl.ferreteria.avance.UsuariosRepository.Usuario;

class CategoriasServiceTest {
    private CategoriasRepository repositorio;
    private UsuariosService usuarios;
    private CategoriasService servicio;
    private Jwt jwt;

    @BeforeEach
    void preparar() {
        repositorio = mock(CategoriasRepository.class);
        usuarios = mock(UsuariosService.class);
        servicio = new CategoriasService(repositorio, usuarios);
        jwt = Jwt.withTokenValue("ficticio").header("alg", "none").subject("1").build();
        when(usuarios.usuarioActual(jwt)).thenReturn(
            new Usuario(1, "Admin", "Prueba", "admin@example.com", "ADMINISTRADOR", true));
    }

    @Test
    void permiteCrearConDatosValidos() {
        when(repositorio.crear("Pinturas", "Pinturas y accesorios")).thenReturn(9L);
        when(repositorio.buscar(9L)).thenReturn(Optional.of(new Categoria(9L, "Pinturas", "Pinturas y accesorios")));
        Categoria resultado = servicio.crear(jwt, new Datos(" Pinturas ", " Pinturas y accesorios "));
        assertEquals(9L, resultado.id());
        verify(repositorio).crear("Pinturas", "Pinturas y accesorios");
    }

    @Test
    void rechazaNombreVacio() {
        ResponseStatusException e = assertThrows(ResponseStatusException.class,
            () -> servicio.crear(jwt, new Datos("  ", "")));
        assertEquals(HttpStatus.BAD_REQUEST, e.getStatusCode());
        verify(repositorio, never()).crear(anyString(), any());
    }

    @Test
    void rechazaCategoriaDuplicada() {
        when(repositorio.nombreRegistrado("Pinturas", null)).thenReturn(true);
        ResponseStatusException e = assertThrows(ResponseStatusException.class,
            () -> servicio.crear(jwt, new Datos("Pinturas", "")));
        assertEquals(HttpStatus.CONFLICT, e.getStatusCode());
    }

    @Test
    void evitaEliminarConProductos() {
        when(repositorio.buscar(3L)).thenReturn(Optional.of(new Categoria(3L, "Herramientas", null)));
        when(repositorio.contieneProductos(3L)).thenReturn(true);
        ResponseStatusException e = assertThrows(ResponseStatusException.class,
            () -> servicio.eliminar(jwt, 3L));
        assertEquals(HttpStatus.CONFLICT, e.getStatusCode());
        verify(repositorio, never()).eliminar(3L);
    }

    @Test
    void impideCambiosAlVendedor() {
        when(usuarios.usuarioActual(jwt)).thenReturn(
            new Usuario(2, "Vendedor", "Prueba", "vendedor@example.com", "VENDEDOR", true));
        ResponseStatusException e = assertThrows(ResponseStatusException.class,
            () -> servicio.crear(jwt, new Datos("Pinturas", "")));
        assertEquals(HttpStatus.FORBIDDEN, e.getStatusCode());
        verifyNoInteractions(repositorio);
    }
}
