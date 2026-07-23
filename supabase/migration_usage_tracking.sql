-- Migración: Trigger para incrementar contador de cotizaciones al crear una nueva
-- Ejecutar en Supabase SQL Editor

-- Función para incrementar el contador de cotizaciones del mes
CREATE OR REPLACE FUNCTION public.increment_quote_counter(p_user_id uuid)
RETURNS void AS $$
BEGIN
    UPDATE public.profiles
    SET quotes_used_this_month = quotes_used_this_month + 1
    WHERE user_id = p_user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger que llama a la función después de insertar una cotización
CREATE OR REPLACE FUNCTION public.trg_increment_quote_counter_fn()
RETURNS TRIGGER AS $$
BEGIN
    PERFORM public.increment_quote_counter(NEW.user_id);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Eliminar trigger si ya existe
DROP TRIGGER IF EXISTS trg_increment_quote_counter ON public.quotes;

-- Crear trigger que se ejecuta después de cada INSERT en quotes
CREATE TRIGGER trg_increment_quote_counter
    AFTER INSERT ON public.quotes
    FOR EACH ROW
    EXECUTE FUNCTION public.trg_increment_quote_counter_fn();

-- Agregar columna maintenance_logs_limit si no existe
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'profiles' AND column_name = 'maintenance_logs_limit'
    ) THEN
        ALTER TABLE public.profiles ADD COLUMN maintenance_logs_limit integer DEFAULT 10;
    END IF;
END $$;

-- Actualizar valores por defecto para plan free
UPDATE public.profiles
SET quotes_limit = 10,
    clients_limit = 20,
    products_limit = 30,
    works_limit = 0,
    maintenance_logs_limit = 0
WHERE plan = 'free';
