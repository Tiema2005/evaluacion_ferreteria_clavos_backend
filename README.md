# Ferretería Los Maestros — Backend · Entrega EFT

**Asignatura:** DSY1104 · Desarrollo Fullstack II · 2026  
**Sección:** 006D  
**Equipo:** N.º 4  
**Caso:** Ferretería Los Maestros  
**Integrantes:** Emanuel Toledo y Felipe Escobar  
**Tecnología:** Java 17, Spring Boot 3.5.8, Spring Security, JDBC, PostgreSQL RDS y Swagger/OpenAPI.  
**Rama de entrega:** `feature/eft-desarrollo`

## Repositorios

- [Backend](https://github.com/Tiema2005/evaluacion_ferreteria_clavos_backend)
- [Frontend](https://github.com/Tiema2005/evaluacion_ferreteria_clavos_frontend)

> Las direcciones públicas de EC2 pueden cambiar al reiniciar la instancia. Antes de realizar una demostración, se debe comprobar la IPv4 pública actual. El equipo reportó la verificación del despliegue con el servicio principal en el puerto 8080, Nginx y Swagger.

## Arquitectura

```text
React / Vite (navegador)
     | Axios /api/v1, JWT Bearer
     v
Spring Boot REST + Spring Security (Ubuntu EC2)
     | Servicios + JdbcTemplate + transacciones
     v
PostgreSQL AWS RDS
```

En EC2, Nginx publica la compilación de React. La instancia utilizada para verificar catálogo y pedidos tiene un servicio principal en `8080` y un servicio aislado de pruebas en `127.0.0.1:8081`, con configuración propia para `ferreteria_catalogo_test`.

## Modelo y persistencia

El esquema PostgreSQL comprende 11 tablas: `rol`, `usuario`, `categoria`, `producto`, `cliente`, `pedido`, `detalle_pedido`, `movimiento_inventario`, `despacho`, `cuenta_corriente` y `movimiento_cuenta`.

- `usuario.id_rol` → `rol.id_rol`; contraseñas almacenadas con BCrypt.
- `producto.id_categoria` → `categoria.id_categoria`; código único, stock y estado activo.
- `pedido.id_cliente` → `cliente.id_cliente`; líneas en `detalle_pedido`.
- `movimiento_inventario` audita salidas, entradas y ajustes.
- `cuenta_corriente` y `movimiento_cuenta` calculan saldo por cargos menos abonos. Este módulo adicional fue probado en ambiente aislado.

## Diagramas y decisiones técnicas

### Diagrama entidad-relación del dominio

```mermaid
erDiagram
    ROL ||--o{ USUARIO : tiene
    USUARIO ||--o| CLIENTE : representa
    CATEGORIA ||--o{ PRODUCTO : agrupa
    CLIENTE ||--o{ PEDIDO : realiza
    PEDIDO ||--|{ DETALLE_PEDIDO : incluye
    PRODUCTO ||--o{ DETALLE_PEDIDO : vendido_en
    PRODUCTO ||--o{ MOVIMIENTO_INVENTARIO : registra
    PEDIDO ||--o{ MOVIMIENTO_INVENTARIO : origina
    PEDIDO ||--o| DESPACHO : contempla
    CLIENTE ||--o| CUENTA_CORRIENTE : posee
    CUENTA_CORRIENTE ||--o{ MOVIMIENTO_CUENTA : registra
    PEDIDO ||--o{ MOVIMIENTO_CUENTA : puede_originar
    ROL {
        bigint id_rol PK
        varchar nombre
    }
    USUARIO {
        bigint id_usuario PK
        bigint id_rol FK
        varchar correo UK
        varchar password_hash
        integer activo
    }
    CLIENTE {
        bigint id_cliente PK
        bigint id_usuario FK
        varchar tipo_cliente
    }
    CATEGORIA {
        bigint id_categoria PK
        varchar nombre
    }
    PRODUCTO {
        bigint id_producto PK
        bigint id_categoria FK
        varchar codigo UK
        numeric precio
        bigint stock_actual
    }
    PEDIDO {
        bigint id_pedido PK
        bigint id_cliente FK
        varchar estado
        varchar metodo_pago
    }
    DETALLE_PEDIDO {
        bigint id_detalle PK
        bigint id_pedido FK
        bigint id_producto FK
        bigint cantidad
    }
    MOVIMIENTO_INVENTARIO {
        bigint id_movimiento_inv PK
        bigint id_producto FK
        bigint id_pedido FK
        varchar tipo_movimiento
    }
    DESPACHO {
        bigint id_despacho PK
        bigint id_pedido FK
        varchar estado_despacho
    }
    CUENTA_CORRIENTE {
        bigint id_cuenta PK
        bigint id_cliente FK
        varchar estado
    }
    MOVIMIENTO_CUENTA {
        bigint id_movimiento_cuenta PK
        bigint id_cuenta FK
        bigint id_pedido FK
        varchar tipo_movimiento
        numeric monto
    }
```

### Diagrama de secuencia: crear pedido y controlar stock

```mermaid
sequenceDiagram
    actor Usuario
    participant React
    participant API as Spring Boot REST
    participant Auth as Spring Security/JWT
    participant DB as PostgreSQL RDS
    Usuario->>React: Confirmar carrito
    React->>API: POST /api/v1/pedidos + Bearer
    API->>Auth: Validar firma y expiración
    Auth-->>API: JWT válido
    API->>DB: Consultar usuario activo y rol
    API->>DB: BEGIN + insertar pedido
    API->>DB: SELECT stock_actual FOR UPDATE
    alt Stock insuficiente
        API->>DB: ROLLBACK
        API-->>React: HTTP 409 Conflicto
        React-->>Usuario: Mostrar stock insuficiente
    else Stock suficiente
        API->>DB: Insertar detalle, descontar stock, movimiento SALIDA
        API->>DB: COMMIT
        API-->>React: HTTP 201 + id_pedido
        React-->>Usuario: Comprobante e historial
    end
```

### Decisiones técnicas justificadas

- **JDBC y servicios transaccionales:** consultas SQL explícitas, bloqueo `FOR UPDATE` para evitar vender por encima del stock y reversión automática del pedido ante un error `409`.
- **JWT y comprobación en PostgreSQL:** el token firmado permite verificar la sesión, pero el rol y el estado activo se consultan nuevamente en PostgreSQL para bloquear cuentas desactivadas.
- **Servicio Spring Boot único:** organiza controladores y servicios por responsabilidad. No se requiere una arquitectura de microservicios para lo desarrollado.
- **Ambientes separados:** `ferreteria_db` para el servicio principal y `ferreteria_catalogo_test` para pruebas sobre el puerto 8081.

## API REST `/api/v1`

| Recurso | Métodos | Seguridad |
|---|---|---|
| `/auth/registro`, `/auth/login` | POST | Público; registro crea rol CLIENTE |
| `/auth/me` | GET | JWT válido y usuario activo |
| `/usuarios`, `/usuarios/{id}` | GET, POST, PUT, DELETE | CRUD restringido por rol y titularidad |
| `/categorias` | GET | Público |
| `/productos`, `/productos/{id}` | GET, POST, PUT, DELETE | GET público; modificaciones de administrador |
| `/productos/gestion` | GET | Administrador/Vendedor |
| `/productos/{id}/stock` | PUT | Administrador/Vendedor |
| `/pedidos`, `/pedidos/{id}` | GET, POST, DELETE | Clientes ven sus pedidos; gestores pueden consultar todos |
| `/pedidos/{id}/estado` | PUT | Administrador/Vendedor |
| `/cuenta-corriente/mi-cuenta` | GET | Contratista |
| `/cuenta-corriente/admin` y rutas de habilitación/abono | GET, POST | Administrador; módulo adicional |

**Swagger UI:** `/swagger-ui/index.html`  
**OpenAPI JSON:** `/v3/api-docs`

Comprobar la IP y el puerto reales antes de utilizar enlaces públicos.

## Reglas de negocio y seguridad

- Tokens JWT HS256 con emisor `ferreteria-los-maestros` y vigencia de una hora (`TokenUsuarios.java`).
- `UsuariosService.usuarioActual` vuelve a consultar el rol y el estado del usuario en PostgreSQL. La seguridad no depende solamente de ocultar botones en React.
- Sin token válido: HTTP **401**.
- Usuario autenticado sin permisos: HTTP **403**.
- Recurso inexistente: HTTP **404**.
- Pedido con stock insuficiente: HTTP **409**, con transacción que revierte el pedido y el descuento.
- El stock se bloquea mediante `SELECT ... FOR UPDATE`.
- Clientes y contratistas solo consultan sus propios pedidos; vendedores y administradores pueden gestionar estados.
- La cancelación de un pedido devuelve unidades y registra un movimiento de entrada cuando está permitida.
- La clave `JWT_SECRET` debe mantenerse fuera del repositorio.

## Evidencia de pruebas e integración

| Caso | Resultado documentado |
|---|---|
| Registro/login y sesiones | HTTP 201/200; `/auth/me` revalida usuarios activos |
| Catálogo | Ambiente de pruebas: 87 productos totales, 86 activos |
| Catálogo de producción | 89 productos activos y 9 categorías, según verificación documentada |
| Compra #4 | Martillo `TEST-001`, 1 unidad, stock 20 → 19 |
| Compra #5 | Cemento `MC001`, 1 unidad, stock 80 → 79; estado `ENTREGADO` |
| Stock excesivo | HTTP 409, stock 79 → 79, sin nuevo pedido |
| Permisos de contratista | HTTP 403 al consultar pedido ajeno, gestionar estados o inventario |
| Frontend | Compilación Vite y 46/46 pruebas Vitest reportadas |
| Cuenta corriente | Prueba aislada: ACTIVA, cargo $5.990, abono $2.000 y saldo $3.990 |

**Alcance de las pruebas automatizadas:** en el ZIP de backend revisado no se identificó una carpeta `src/test` con pruebas JUnit. Por lo tanto, las verificaciones de API descritas corresponden a pruebas manuales y de integración, mientras que las 46 pruebas Vitest corresponden al frontend.

## Compilar y ejecutar

```bash
mvn clean package -DskipTests

# Variables requeridas en el entorno:
# DB_URL
# DB_USER
# DB_PASSWORD
# JWT_SECRET
# CORS_ORIGINS (opcional)

java -jar target/ferreteria-los-maestros-backend-0.1.0-SNAPSHOT.jar \
  --server.port=8081 \
  --server.address=127.0.0.1
```

**Atención:** iniciar el servicio únicamente con variables de una base de datos aislada. No sobreescribir `ferreteria.service`, el JAR principal ni las variables de producción durante las pruebas.

## Documentos del proyecto

- [ERS actualizada](docs/ERS_Actualizada_EP3.docx)
- [Documento de integración](docs/Documento_Integracion_EP3.docx)

## Documentación y presentación EFT

Los enlaces de entrega se incorporarán cuando el equipo termine de preparar y publicar los archivos correspondientes.

- **Documentación del proyecto:** [PENDIENTE: agregar enlace a carpeta de Google Drive]
- **Video de presentación EFT:** [PENDIENTE: agregar enlace directo al archivo MP4]

Los enlaces deberán permitir acceso de lectura a cualquier persona que disponga del enlace. Esta sección es complementaria; la pauta solicita expresamente ambos enlaces en el README del frontend.

## Verificaciones y antecedentes de integración

1. **Antecedentes de integración EP3:** backend `24fbc60`, frontend `c13b3ab` (PR #4 de documentación), además de PR #3 funcional. Estos identificadores corresponden al historial de integración documentado para EP3.
2. **Despliegue reportado por el equipo:** Spring Boot en el puerto 8080, React por Nginx, Swagger y `/api/v1/productos`.
3. **Cuenta corriente en ambiente aislado:** se documentó la habilitación, un cargo de $5.990, un abono ficticio de $2.000 y un saldo de $3.990.
4. **Antes de presentar:** reconfirmar la IP de EC2, Swagger, login y roles. No incluir secretos ni archivos compilados en los ZIP.
5. **Límite de pruebas:** no se identificaron pruebas automatizadas JUnit en el ZIP de backend revisado. Se documentan pruebas manuales de API y 46 pruebas Vitest del frontend.

---

## Reconocimiento de contribuciones del equipo

Ferretería Los Maestros fue desarrollado colaborativamente por **Emanuel Toledo** y **Felipe Escobar**, estudiantes de la sección **006D**, equipo N.º **4**.

La siguiente tabla identifica los responsables de las actividades indicadas según los antecedentes de contribución del equipo.

El autor o usuario registrado históricamente en GitHub puede ser diferente del responsable de una actividad, debido a la configuración de Git y al proceso de integración colaborativa.

Los commits de fusión (merge) se atribuyen aquí al responsable de su integración y coordinación. Esta declaración no modifica ni reemplaza el historial original de Git.

| Commit | Actividad | Responsable |
|---|---|---|
| `2847e53` | Actualizar README, diagramas y documentos EP3 | **Emanuel Toledo** |
| `8b3f6de` | Merge pull request #3: integración del catálogo | **Emanuel Toledo** |
