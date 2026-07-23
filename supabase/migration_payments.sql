-- Migración: Tabla payments para registro de pagos contra documentos de facturación
-- Ejecutar en Supabase SQL Editor

CREATE TABLE IF NOT EXISTS public.payments (
    id                  uuid primary key default gen_random_uuid(),
    user_id             uuid not null references auth.users(id) on delete cascade,
    billing_document_id uuid not null references public.billing_documents(id) on delete cascade,
    quote_id            uuid references public.quotes(id) on delete set null,
    work_id             uuid references public.works(id) on delete set null,
    amount              numeric(12, 0) not null check (amount > 0),
    date                date not null default now(),
    method              text not null default 'Transferencia',
    reference           text,
    notes               text,
    created_at          timestamptz default now()
);

COMMENT ON TABLE public.payments IS 'Pagos registrados contra facturas y boletas electrónicas';
COMMENT ON COLUMN public.payments.amount IS 'Monto del pago en CLP';
COMMENT ON COLUMN public.payments.method IS 'Método: Transferencia, Efectivo, Débito, Crédito, Cheque, Depósito, Otro';

-- Índices
CREATE INDEX IF NOT EXISTS idx_payments_user ON public.payments(user_id);
CREATE INDEX IF NOT EXISTS idx_payments_document ON public.payments(billing_document_id);

-- RLS
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage their own payments"
    ON public.payments FOR ALL
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- Agregar columna work_id y work_name a billing_documents
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'billing_documents' AND column_name = 'work_id'
    ) THEN
        ALTER TABLE public.billing_documents ADD COLUMN work_id uuid REFERENCES public.works(id) ON DELETE SET NULL;
    END IF;
    
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'billing_documents' AND column_name = 'work_name'
    ) THEN
        ALTER TABLE public.billing_documents ADD COLUMN work_name text;
    END IF;
END $$;
