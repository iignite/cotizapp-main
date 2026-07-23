-- Migración: Agregar columna payment_days a billing_documents
-- Ejecutar en Supabase SQL Editor

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'billing_documents' AND column_name = 'payment_days'
    ) THEN
        ALTER TABLE public.billing_documents ADD COLUMN payment_days integer NOT NULL DEFAULT 0;
    END IF;
END $$;

COMMENT ON COLUMN public.billing_documents.payment_days IS 'Días para vencimiento: 0=contado, 15, 30, 45, 60';
