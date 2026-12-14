-- EFT V004 - Indices secundarios propuestos segun consultas REST.
-- Son adicionales a los indices implicitos de PRIMARY KEY y UNIQUE de V001.
-- No se extraen del dump original: son una optimizacion nueva.
-- Ejecutar primero en un ambiente aislado; evaluar planes y costos luego.
BEGIN;
DO $seguridad$
BEGIN
    IF current_database() NOT IN ('ferreteria_eft_sandbox', 'ferreteria_catalogo_test') THEN
        RAISE EXCEPTION 'EFT: base no autorizada (%). Usa solo una base aislada.', current_database();
    END IF;
END;
$seguridad$;

-- Login y verificacion del correo usan lower(correo).
CREATE INDEX IF NOT EXISTS idx_eft_usuario_correo_lower
    ON public.usuario (lower(correo));

-- Catalogo y filtros por categoria/estado.
CREATE INDEX IF NOT EXISTS idx_eft_producto_categoria_activo
    ON public.producto (id_categoria, activo);

-- Historial de pedidos por cliente y fecha.
CREATE INDEX IF NOT EXISTS idx_eft_pedido_cliente_fecha
    ON public.pedido (id_cliente, fecha_pedido DESC);

-- Busqueda de lineas por producto (la UNIQUE original cubre id_pedido).
CREATE INDEX IF NOT EXISTS idx_eft_detalle_pedido_producto
    ON public.detalle_pedido (id_producto);

-- Seguimiento de movimientos de stock.
CREATE INDEX IF NOT EXISTS idx_eft_mov_inv_producto_fecha
    ON public.movimiento_inventario (id_producto, fecha_movimiento DESC);
CREATE INDEX IF NOT EXISTS idx_eft_mov_inv_pedido
    ON public.movimiento_inventario (id_pedido);

-- Movimientos de cuenta corriente por cuenta y pedido.
CREATE INDEX IF NOT EXISTS idx_eft_mov_cta_cuenta_fecha
    ON public.movimiento_cuenta (id_cuenta, fecha_movimiento DESC);
CREATE INDEX IF NOT EXISTS idx_eft_mov_cta_pedido
    ON public.movimiento_cuenta (id_pedido);

COMMIT;
