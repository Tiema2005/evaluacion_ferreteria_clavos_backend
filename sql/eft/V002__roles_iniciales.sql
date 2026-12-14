-- EFT V002 - Catalogo minimo de roles.
-- No crea usuarios ni contrasenas.
-- Idempotente sobre una base EFT aislada que ya tenga public.rol.
BEGIN;
DO $seguridad$
BEGIN
    IF current_database() NOT IN ('ferreteria_eft_sandbox', 'ferreteria_catalogo_test') THEN
        RAISE EXCEPTION 'EFT: base no autorizada (%). Usa solo una base aislada.', current_database();
    END IF;
END;
$seguridad$;

INSERT INTO public.rol (nombre, descripcion) VALUES
    ('ADMINISTRADOR', 'Gestiona usuarios, permisos, catalogo y pedidos'),
    ('VENDEDOR', 'Gestiona ventas y pedidos'),
    ('CONTRATISTA', 'Cliente con perfil de contratista'),
    ('CLIENTE', 'Cliente registrado')
ON CONFLICT (nombre) DO NOTHING;

COMMIT;
