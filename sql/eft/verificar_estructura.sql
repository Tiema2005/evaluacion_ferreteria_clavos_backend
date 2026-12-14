-- EFT: comprobaciones de SOLO LECTURA. Ejecutar con psql -X -v ON_ERROR_STOP=1 -f ...
-- No valida el contenido ni modifica datos; consulta informacion de catalogo.

SELECT current_database() AS base_datos,
       current_setting('server_version') AS version_postgresql;

WITH esperadas(nombre) AS (
  VALUES
    ('categoria'), ('cliente'), ('cuenta_corriente'), ('despacho'),
    ('detalle_pedido'), ('movimiento_cuenta'), ('movimiento_inventario'),
    ('pedido'), ('producto'), ('rol'), ('usuario')
)
SELECT e.nombre AS tabla,
       CASE WHEN c.oid IS NOT NULL THEN 'OK' ELSE 'FALTA' END AS estado
FROM esperadas e
LEFT JOIN pg_catalog.pg_namespace n ON n.nspname = 'public'
LEFT JOIN pg_catalog.pg_class c ON c.relnamespace = n.oid
  AND c.relname = e.nombre AND c.relkind IN ('r','p')
ORDER BY e.nombre;

SELECT con.contype AS tipo,
       CASE con.contype
           WHEN 'p' THEN 'PK'
           WHEN 'f' THEN 'FK'
           WHEN 'u' THEN 'UNIQUE'
           WHEN 'c' THEN 'CHECK'
           ELSE 'OTRA'
       END AS descripcion,
       COUNT(*) AS total
FROM pg_catalog.pg_constraint con
JOIN pg_catalog.pg_namespace n ON n.oid = con.connamespace
WHERE n.nspname = 'public'
GROUP BY con.contype
ORDER BY con.contype;

SELECT table_name, column_name, data_type, character_maximum_length
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'categoria'
  AND column_name = 'descripcion';

SELECT indexname, tablename
FROM pg_catalog.pg_indexes
WHERE schemaname = 'public'
  AND indexname LIKE 'idx_eft_%'
ORDER BY tablename, indexname;

SELECT nombre, descripcion FROM public.rol ORDER BY nombre;
