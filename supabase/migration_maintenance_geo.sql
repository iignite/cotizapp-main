-- Migración: Agregar columnas de geolocalización a maintenance_logs
-- Ejecutar en Supabase SQL Editor

-- Agregar columna lat (latitud) si no existe
DO $$ BEGIN
    ALTER TABLE public.maintenance_logs ADD COLUMN lat double precision;
EXCEPTION WHEN duplicate_column THEN
    RAISE NOTICE 'Columna lat ya existe, omitiendo.';
END $$;

-- Agregar columna lng (longitud) si no existe
DO $$ BEGIN
    ALTER TABLE public.maintenance_logs ADD COLUMN lng double precision;
EXCEPTION WHEN duplicate_column THEN
    RAISE NOTICE 'Columna lng ya existe, omitiendo.';
END $$;

-- Comentarios de columnas
COMMENT ON COLUMN public.maintenance_logs.lat IS 'Latitud GPS del registro de bitácora';
COMMENT ON COLUMN public.maintenance_logs.lng IS 'Longitud GPS del registro de bitácora';
