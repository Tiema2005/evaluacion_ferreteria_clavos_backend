-- EFT V003 - Alinear limites de categoria con el backend.
-- En el esquema exportado: categoria.descripcion VARCHAR(250).
-- En CategoriasService.java: se aceptan hasta 500 caracteres.
-- Migracion ampliativa: no destruye datos y es repetible.
BEGIN;
DO $seguridad$
BEGIN
    IF current_database() NOT IN ('ferreteria_eft_sandbox', 'ferreteria_catalogo_test') THEN
        RAISE EXCEPTION 'EFT: base no autorizada (%). Usa solo una base aislada.', current_database();
    END IF;
END;
$seguridad$;

ALTER TABLE public.categoria
    ALTER COLUMN descripcion TYPE character varying(500);

COMMIT;
