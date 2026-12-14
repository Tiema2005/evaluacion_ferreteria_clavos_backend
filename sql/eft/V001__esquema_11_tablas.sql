-- EFT Ferreteria Los Maestros - V001
-- Fuente: pg_dump --schema-only de ferreteria_catalogo_test (14-12-2026).
-- PostgreSQL de origen: servidor 18.3; pg_dump 18.7.
-- Replica el modelo original, SIN datos ni claves.
-- SOLO para una base aislada nueva llamada ferreteria_eft_sandbox.
-- Ejecutar en orden: V001, V002, V003, V004. No usar sobre la BD existente.
-- NO usar DROP SCHEMA, DROP TABLE, TRUNCATE ni borrar informacion.

BEGIN;

DO $seguridad$
BEGIN
    IF current_database() NOT IN ('ferreteria_eft_sandbox', 'ferreteria_catalogo_test') THEN
        RAISE EXCEPTION 'EFT: base no autorizada (%). Usa solo una base aislada.', current_database();
    END IF;
END;
$seguridad$;

DO $estructura$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM pg_catalog.pg_class c
        JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'public'
          AND c.relkind IN ('r', 'p', 'v', 'm', 'f')
          AND c.relname IN ('categoria', 'cliente', 'cuenta_corriente', 'despacho', 'detalle_pedido', 'movimiento_cuenta', 'movimiento_inventario', 'pedido', 'producto', 'rol', 'usuario')
    ) THEN
        RAISE EXCEPTION 'V001 solo sirve para una base aislada VACIA. No ejecutar sobre tablas existentes.';
    END IF;
END;
$estructura$;

CREATE SCHEMA IF NOT EXISTS public;

-- Tablas, tipos y restricciones CHECK extraidas del esquema real.

CREATE TABLE public.categoria (
    id_categoria bigint NOT NULL,
    nombre character varying(100) NOT NULL,
    descripcion character varying(250)
);

CREATE TABLE public.cliente (
    id_cliente bigint NOT NULL,
    id_usuario bigint NOT NULL,
    tipo_cliente character varying(20) NOT NULL,
    telefono character varying(25),
    direccion character varying(250),
    CONSTRAINT ck_cliente_tipo CHECK (((tipo_cliente)::text = ANY (ARRAY[('PARTICULAR'::character varying)::text, ('CONTRATISTA'::character varying)::text])))
);

CREATE TABLE public.cuenta_corriente (
    id_cuenta bigint NOT NULL,
    id_cliente bigint NOT NULL,
    fecha_apertura date DEFAULT CURRENT_DATE NOT NULL,
    estado character varying(20) NOT NULL,
    CONSTRAINT ck_cuenta_estado CHECK (((estado)::text = ANY (ARRAY[('ACTIVA'::character varying)::text, ('SUSPENDIDA'::character varying)::text, ('CERRADA'::character varying)::text])))
);

CREATE TABLE public.despacho (
    id_despacho bigint NOT NULL,
    id_pedido bigint NOT NULL,
    direccion_entrega character varying(250) NOT NULL,
    fecha_programada date,
    fecha_entregada timestamp without time zone,
    estado_despacho character varying(30) NOT NULL
);

CREATE TABLE public.detalle_pedido (
    id_detalle bigint NOT NULL,
    id_pedido bigint NOT NULL,
    id_producto bigint NOT NULL,
    cantidad bigint NOT NULL,
    precio_unitario numeric(12,2) NOT NULL,
    CONSTRAINT ck_det_cantidad CHECK ((cantidad > 0)),
    CONSTRAINT ck_det_precio CHECK ((precio_unitario >= (0)::numeric))
);

CREATE TABLE public.movimiento_cuenta (
    id_movimiento_cuenta bigint NOT NULL,
    id_cuenta bigint NOT NULL,
    id_pedido bigint,
    fecha_movimiento timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    tipo_movimiento character varying(20) NOT NULL,
    monto numeric(12,2) NOT NULL,
    descripcion character varying(250),
    CONSTRAINT ck_mov_cta_monto CHECK ((monto > (0)::numeric)),
    CONSTRAINT ck_mov_cta_tipo CHECK (((tipo_movimiento)::text = ANY (ARRAY[('CARGO'::character varying)::text, ('ABONO'::character varying)::text])))
);

CREATE TABLE public.movimiento_inventario (
    id_movimiento_inv bigint NOT NULL,
    id_producto bigint NOT NULL,
    id_pedido bigint,
    fecha_movimiento timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    tipo_movimiento character varying(20) NOT NULL,
    cantidad bigint NOT NULL,
    motivo character varying(250),
    CONSTRAINT ck_mov_inv_cantidad CHECK ((cantidad > 0)),
    CONSTRAINT ck_mov_inv_tipo CHECK (((tipo_movimiento)::text = ANY (ARRAY[('ENTRADA'::character varying)::text, ('SALIDA'::character varying)::text, ('AJUSTE'::character varying)::text])))
);

CREATE TABLE public.pedido (
    id_pedido bigint NOT NULL,
    id_cliente bigint NOT NULL,
    fecha_pedido timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    estado character varying(30) NOT NULL,
    tipo_entrega character varying(20) NOT NULL,
    metodo_pago character varying(30) NOT NULL,
    CONSTRAINT ck_pedido_entrega CHECK (((tipo_entrega)::text = ANY (ARRAY[('RETIRO'::character varying)::text, ('DESPACHO'::character varying)::text]))),
    CONSTRAINT ck_pedido_pago CHECK (((metodo_pago)::text = ANY (ARRAY[('EFECTIVO'::character varying)::text, ('TARJETA'::character varying)::text, ('CUENTA_CORRIENTE'::character varying)::text])))
);

CREATE TABLE public.producto (
    id_producto bigint NOT NULL,
    id_categoria bigint NOT NULL,
    codigo character varying(40) NOT NULL,
    nombre character varying(150) NOT NULL,
    descripcion character varying(500),
    precio numeric(12,2) NOT NULL,
    stock_actual bigint DEFAULT 0 NOT NULL,
    stock_minimo bigint DEFAULT 0 NOT NULL,
    activo smallint DEFAULT 1 NOT NULL,
    CONSTRAINT ck_producto_activo CHECK ((activo = ANY (ARRAY[0, 1]))),
    CONSTRAINT ck_producto_precio CHECK ((precio >= (0)::numeric)),
    CONSTRAINT ck_producto_stock CHECK (((stock_actual >= 0) AND (stock_minimo >= 0)))
);

CREATE TABLE public.rol (
    id_rol bigint NOT NULL,
    nombre character varying(40) NOT NULL,
    descripcion character varying(200)
);

CREATE TABLE public.usuario (
    id_usuario bigint NOT NULL,
    id_rol bigint NOT NULL,
    nombre character varying(100) NOT NULL,
    apellido character varying(100) NOT NULL,
    correo character varying(150) NOT NULL,
    password_hash character varying(255) NOT NULL,
    activo smallint DEFAULT 1 NOT NULL,
    fecha_registro timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_usuario_activo CHECK ((activo = ANY (ARRAY[0, 1])))
);

-- Identidades y secuencias del modelo original.

ALTER TABLE public.categoria ALTER COLUMN id_categoria ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.categoria_id_categoria_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public.cliente ALTER COLUMN id_cliente ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.cliente_id_cliente_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public.cuenta_corriente ALTER COLUMN id_cuenta ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.cuenta_corriente_id_cuenta_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public.despacho ALTER COLUMN id_despacho ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.despacho_id_despacho_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public.detalle_pedido ALTER COLUMN id_detalle ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.detalle_pedido_id_detalle_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public.movimiento_cuenta ALTER COLUMN id_movimiento_cuenta ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.movimiento_cuenta_id_movimiento_cuenta_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public.movimiento_inventario ALTER COLUMN id_movimiento_inv ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.movimiento_inventario_id_movimiento_inv_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public.pedido ALTER COLUMN id_pedido ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.pedido_id_pedido_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public.producto ALTER COLUMN id_producto ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.producto_id_producto_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public.rol ALTER COLUMN id_rol ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.rol_id_rol_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public.usuario ALTER COLUMN id_usuario ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.usuario_id_usuario_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- Claves primarias, unicas y foraneas originales.

ALTER TABLE ONLY public.categoria
    ADD CONSTRAINT pk_categoria PRIMARY KEY (id_categoria);

ALTER TABLE ONLY public.cliente
    ADD CONSTRAINT pk_cliente PRIMARY KEY (id_cliente);

ALTER TABLE ONLY public.cuenta_corriente
    ADD CONSTRAINT pk_cuenta_corriente PRIMARY KEY (id_cuenta);

ALTER TABLE ONLY public.despacho
    ADD CONSTRAINT pk_despacho PRIMARY KEY (id_despacho);

ALTER TABLE ONLY public.detalle_pedido
    ADD CONSTRAINT pk_detalle_pedido PRIMARY KEY (id_detalle);

ALTER TABLE ONLY public.movimiento_cuenta
    ADD CONSTRAINT pk_movimiento_cuenta PRIMARY KEY (id_movimiento_cuenta);

ALTER TABLE ONLY public.movimiento_inventario
    ADD CONSTRAINT pk_movimiento_inventario PRIMARY KEY (id_movimiento_inv);

ALTER TABLE ONLY public.pedido
    ADD CONSTRAINT pk_pedido PRIMARY KEY (id_pedido);

ALTER TABLE ONLY public.producto
    ADD CONSTRAINT pk_producto PRIMARY KEY (id_producto);

ALTER TABLE ONLY public.rol
    ADD CONSTRAINT pk_rol PRIMARY KEY (id_rol);

ALTER TABLE ONLY public.usuario
    ADD CONSTRAINT pk_usuario PRIMARY KEY (id_usuario);

ALTER TABLE ONLY public.categoria
    ADD CONSTRAINT uq_categoria_nombre UNIQUE (nombre);

ALTER TABLE ONLY public.cliente
    ADD CONSTRAINT uq_cliente_usuario UNIQUE (id_usuario);

ALTER TABLE ONLY public.cuenta_corriente
    ADD CONSTRAINT uq_cuenta_cliente UNIQUE (id_cliente);

ALTER TABLE ONLY public.despacho
    ADD CONSTRAINT uq_despacho_pedido UNIQUE (id_pedido);

ALTER TABLE ONLY public.detalle_pedido
    ADD CONSTRAINT uq_det_ped_prod UNIQUE (id_pedido, id_producto);

ALTER TABLE ONLY public.producto
    ADD CONSTRAINT uq_producto_codigo UNIQUE (codigo);

ALTER TABLE ONLY public.rol
    ADD CONSTRAINT uq_rol_nombre UNIQUE (nombre);

ALTER TABLE ONLY public.usuario
    ADD CONSTRAINT uq_usuario_correo UNIQUE (correo);

ALTER TABLE ONLY public.cliente
    ADD CONSTRAINT fk_cliente_usuario FOREIGN KEY (id_usuario) REFERENCES public.usuario(id_usuario);

ALTER TABLE ONLY public.cuenta_corriente
    ADD CONSTRAINT fk_cuenta_cliente FOREIGN KEY (id_cliente) REFERENCES public.cliente(id_cliente);

ALTER TABLE ONLY public.despacho
    ADD CONSTRAINT fk_despacho_pedido FOREIGN KEY (id_pedido) REFERENCES public.pedido(id_pedido);

ALTER TABLE ONLY public.detalle_pedido
    ADD CONSTRAINT fk_detalle_pedido FOREIGN KEY (id_pedido) REFERENCES public.pedido(id_pedido);

ALTER TABLE ONLY public.detalle_pedido
    ADD CONSTRAINT fk_detalle_producto FOREIGN KEY (id_producto) REFERENCES public.producto(id_producto);

ALTER TABLE ONLY public.movimiento_cuenta
    ADD CONSTRAINT fk_mov_cta_cuenta FOREIGN KEY (id_cuenta) REFERENCES public.cuenta_corriente(id_cuenta);

ALTER TABLE ONLY public.movimiento_cuenta
    ADD CONSTRAINT fk_mov_cta_pedido FOREIGN KEY (id_pedido) REFERENCES public.pedido(id_pedido);

ALTER TABLE ONLY public.movimiento_inventario
    ADD CONSTRAINT fk_mov_inv_pedido FOREIGN KEY (id_pedido) REFERENCES public.pedido(id_pedido);

ALTER TABLE ONLY public.movimiento_inventario
    ADD CONSTRAINT fk_mov_inv_producto FOREIGN KEY (id_producto) REFERENCES public.producto(id_producto);

ALTER TABLE ONLY public.pedido
    ADD CONSTRAINT fk_pedido_cliente FOREIGN KEY (id_cliente) REFERENCES public.cliente(id_cliente);

ALTER TABLE ONLY public.producto
    ADD CONSTRAINT fk_producto_categoria FOREIGN KEY (id_categoria) REFERENCES public.categoria(id_categoria);

ALTER TABLE ONLY public.usuario
    ADD CONSTRAINT fk_usuario_rol FOREIGN KEY (id_rol) REFERENCES public.rol(id_rol);

COMMIT;
