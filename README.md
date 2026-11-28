# Ferretería Los Maestros — Backend · Evaluación Parcial 3

**Asignatura:** DSY1104 · Desarrollo Fullstack II · 2026
**Caso:** Ferretería Los Maestros
**Tecnología:** Java (compilación 17 según `pom.xml`), Spring Boot 3.5.8, Spring Security, JDBC, PostgreSQL RDS y Swagger/OpenAPI.
**Estado de fuente:** `main` integrado en GitHub, revisión de entrega 28/11/2026.

## Repositorios

- [Backend](https://github.com/Tiema2005/evaluacion_ferreteria_clavos_backend)
- [Frontend](https://github.com/Tiema2005/evaluacion_ferreteria_clavos_frontend)

> Las URLs públicas de EC2 pueden cambiar al reiniciar la instancia. Para mostrar el trabajo al docente se debe comprobar la IPv4 pública actual. El equipo verificó el despliegue final en `main`, servicio principal 8080, Nginx y Swagger; la IP puede cambiar al reiniciar EC2.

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

En EC2, Nginx publica la compilación de React. La instancia usada para verificar catálogo/pedidos tiene servicio principal en `8080` y servicio aislado de pruebas en `127.0.0.1:8081`, con configuración propia para `ferreteria_catalogo_test`.

## Modelo y persistencia

El esquema PostgreSQL comprende 11 tablas: `rol`, `usuario`, `categoria`, `producto`, `cliente`, `pedido`, `detalle_pedido`, `movimiento_inventario`, `despacho`, `cuenta_corriente` y `movimiento_cuenta`.

- `usuario.id_rol` → `rol.id_rol`; contraseñas almacenadas con BCrypt.
- `producto.id_categoria` → `categoria.id_categoria`; código único, stock y estado activo.
- `pedido.id_cliente` → `cliente.id_cliente`; líneas en `detalle_pedido`.
- `movimiento_inventario` audita salidas, entradas y ajustes.
- `cuenta_corriente` y `movimiento_cuenta` calculan saldo por cargos menos abonos (módulo adicional probado en ambiente aislado).

## Diagramas y decisiones técnicas (Guía 19)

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

### Decisiones justificadas

- **JDBC y servicios transaccionales:** consultas SQL explícitas, bloqueo `FOR UPDATE` para no vender por encima de stock y reversión automática del pedido ante `409`.
- **JWT + comprobación en RDS:** un token firmado permite verificar la sesión, pero el rol y el estado activo se consultan nuevamente en PostgreSQL para bloquear cuentas desactivadas.
- **Servicio Spring Boot único:** organiza controladores y servicios por responsabilidad y es válido para las tecnologías admitidas por la pauta de esta EP3; no se requiere microservicios/Docker en lo mostrado.
- **Ambientes separados:** `ferreteria_db` para el servicio principal y `ferreteria_catalogo_test` para pruebas sobre el puerto 8081.

## API `/api/v1`

| Recurso | Métodos | Seguridad |
| --- | --- | --- |
| `/auth/registro`, `/auth/login` | POST | Público; registro crea rol CLIENTE |
| `/auth/me` | GET | JWT válido, usuario activo |
| `/usuarios`, `/usuarios/{id}` | GET, POST, PUT, DELETE | CRUD restringido por rol y titularidad |
| `/categorias` | GET | Público |
| `/productos`, `/productos/{id}` | GET, POST, PUT, DELETE | GET público, cambios Admin |
| `/productos/gestion` | GET | Admin/Vendedor |
| `/productos/{id}/stock` | PUT | Admin/Vendedor |
| `/pedidos`, `/pedidos/{id}` | GET, POST, DELETE | Clientes ven lo propio; gestor ve todos |
| `/pedidos/{id}/estado` | PUT | Admin/Vendedor |
| `/cuenta-corriente/mi-cuenta` | GET | Contratista |
| `/cuenta-corriente/admin` y rutas de habilitación/abono | GET, POST | Admin; adicional |

Swagger UI: `/swagger-ui/index.html` — OpenAPI JSON: `/v3/api-docs`. Comprobar IP/puerto reales antes de incluir enlaces públicos.

## Reglas de negocio y seguridad

- Tokens JWT HS256 con emisor `ferreteria-los-maestros` y **vigencia de una hora** (`TokenUsuarios.java`).
- `UsuariosService.usuarioActual` reconsulta el rol y estado del usuario en PostgreSQL. No basta con ocultar botones en React.
- Sin token válido: HTTP **401**; autenticado sin permisos: **403**; faltan recursos: **404**.
- Pedido con stock insuficiente: **409**, con transacción que revierte pedido y descuento; stock bloqueado mediante `SELECT ... FOR UPDATE`.
- Clientes y contratistas solo consultan sus pedidos; vendedores y administradores gestionan estados.
- Cancelación de pedido devuelve unidades y registra movimiento de entrada si está permitida.
- La clave `JWT_SECRET` debe ser hexadecimal de 64 caracteres y estar fuera del repositorio.

## Evidencia comprobada en la base aislada (27/11 y 28/11)

| Caso | Resultado |
| --- | --- |
| Registro/login y sesiones | HTTP 201/200; `/auth/me` revalida usuarios activos |
| Catálogo | Pruebas: 87 totales, 86 activos; producción: 89 activos y 9 categorías |
| Compra #4 | Martillo `TEST-001`, 1 unidad, stock 20→19 |
| Compra #5 | Cemento `MC001`, 1 unidad, stock 80→79; estado `ENTREGADO` |
| Stock excesivo | HTTP 409, stock 79→79, sin nuevo pedido |
| Permisos de contratista | 403 al consultar pedido ajeno, gestionar estados o inventario |
| Frontend | Compilación Vite y 46/46 pruebas Vitest reportadas |
| Cuenta corriente | Prueba aislada React/RDS: ACTIVA, cargo $5.990, abono $2.000, saldo $3.990 |

**No hay tests JUnit en el ZIP revisado** (no aparece `src/test`). Las verificaciones de API descritas fueron manuales/integración, no tests automatizados de backend.

## Compilar y ejecutar

```bash
mvn clean package -DskipTests
# Variables requeridas en el entorno (sin publicar valores):
# DB_URL, DB_USER, DB_PASSWORD, JWT_SECRET y opcional CORS_ORIGINS
java -jar target/ferreteria-los-maestros-backend-0.1.0-SNAPSHOT.jar --server.port=8081 --server.address=127.0.0.1
```

**Atención:** arrancar solo con variables de una base aislada. No sobreescribir `ferreteria.service`, el JAR principal ni `.env` de producción mientras se prueba.

## Documentos de EP3

- [ERS actualizada](docs/ERS_Actualizada_EP3.docx)
- [Documento de integración](docs/Documento_Integracion_EP3.docx)

## Verificaciones finales de entrega (28/11)

1. **Merge confirmado:** backend `24fbc60`, frontend `c13b3ab` (PR #4 de documentación), además de PR #3 funcional.
2. **Publicación reportada y comprobada por el equipo:** Spring Boot en `:8080`, React por Nginx, Swagger y `/api/v1/productos`; catálogo productivo con **89 productos activos y 9 categorías**.
3. **Pruebas funcionales de cuenta corriente aislada:** habilitación, cargo $5.990, abono ficticio $2.000 y saldo $3.990.
4. **Antes de presentar:** reconfirmar la IP de EC2, Swagger, login y roles; no incluir secretos ni archivos compilados en los ZIP.
5. **Límite de pruebas:** no se incluyen pruebas automatizadas JUnit en este ZIP; se reportan pruebas manuales de API y 46 Vitest del frontend.

---

## Reconocimiento de contribuciones del equipo

> **Aclaracion de autoria para la Evaluacion Parcial 3:** Ferreteria Los Maestros fue desarrollado colaborativamente por **Emanuel Toledo** y **Felipe Escobar**. La siguiente tabla identifica los responsables de las actividades indicadas, segun lo declarado por el equipo.

El autor o usuario registrado historicamente en GitHub puede ser diferente del responsable de una actividad. Esto se debe a la configuracion de Git y al proceso de integracion colaborativa.

Los commits de fusion (merge) se atribuyen aqui al responsable de su integracion y coordinacion. Esta declaracion no modifica ni reemplaza el historial original de Git.

| Commit | Actividad | Responsable |
| --- | --- | --- |
| `2847e53` | Actualizar README, diagramas y documentos EP3 | **Emanuel Toledo** |
| `8b3f6de` | Merge pull request #3: integracion del catalogo | **Emanuel Toledo** |
