-- ============================================================================
-- MIGRACIÓN: Módulo de Facturación v2
-- ============================================================================
-- Ejecutar este script en la consola SQL de Supabase si ya tienes el schema
-- base aplicado. Es idempotente: puede correrse varias veces sin errores.
-- ============================================================================

-- 1. Tipo enum para estado de documentos de facturación
DO $$ BEGIN
    CREATE TYPE billing_status AS ENUM ('active', 'cancelled');
EXCEPTION WHEN duplicate_object THEN
    RAISE NOTICE 'billing_status ya existe, omitiendo.';
END $$;

-- 2. Agregar columnas nuevas a billing_documents (si no existen)
DO $$ BEGIN
    ALTER TABLE public.billing_documents ADD COLUMN status billing_status NOT NULL DEFAULT 'active';
EXCEPTION WHEN duplicate_column THEN
    RAISE NOTICE 'Columna status ya existe, omitiendo.';
END $$;

DO $$ BEGIN
    ALTER TABLE public.billing_documents ADD COLUMN cancelled_at timestamptz;
EXCEPTION WHEN duplicate_column THEN
    RAISE NOTICE 'Columna cancelled_at ya existe, omitiendo.';
END $$;

DO $$ BEGIN
    ALTER TABLE public.billing_documents ADD COLUMN cancel_reason text;
EXCEPTION WHEN duplicate_column THEN
    RAISE NOTICE 'Columna cancel_reason ya existe, omitiendo.';
END $$;

DO $$ BEGIN
    ALTER TABLE public.billing_documents ADD COLUMN credit_note_id uuid;
EXCEPTION WHEN duplicate_column THEN
    RAISE NOTICE 'Columna credit_note_id ya existe, omitiendo.';
END $$;

-- Comentarios de columnas nuevas
COMMENT ON COLUMN public.billing_documents.status IS 'active = vigente, cancelled = anulada (solo con nota de crédito)';
COMMENT ON COLUMN public.billing_documents.cancel_reason IS 'Motivo de anulación requerido por normativa SII';

-- 3. Crear tabla credit_notes (si no existe)
CREATE TABLE IF NOT EXISTS public.credit_notes (
    id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id         uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    folio           integer NOT NULL,
    original_document_id uuid NOT NULL REFERENCES public.billing_documents(id) ON DELETE RESTRICT,
    date            date NOT NULL DEFAULT current_date,
    emitter_data    jsonb NOT NULL,
    receiver_data   jsonb NOT NULL,
    items           jsonb NOT NULL,
    net_amount      numeric(12,2) NOT NULL,
    iva_amount      numeric(12,2) NOT NULL,
    total_amount    numeric(12,2) NOT NULL,
    cancel_reason   text NOT NULL,
    ted_xml         text,
    created_at      timestamptz DEFAULT now(),
    CONSTRAINT unique_user_credit_note_folio UNIQUE (user_id, folio)
);

COMMENT ON TABLE public.credit_notes IS 'Notas de crédito que anulan o corrigen facturas/boletas';
COMMENT ON COLUMN public.credit_notes.cancel_reason IS 'Motivo de la nota de crédito (ej: anulación por error)';

-- 4. FK: billing_documents → credit_notes (un documento puede tener una nota de crédito)
DO $$ BEGIN
    ALTER TABLE public.billing_documents
        ADD CONSTRAINT fk_billing_credit_note
        FOREIGN KEY (credit_note_id) REFERENCES public.credit_notes(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object THEN
    RAISE NOTICE 'FK fk_billing_credit_note ya existe, omitiendo.';
END $$;

-- 5. Índices nuevos
DO $$ BEGIN
    CREATE INDEX idx_billing_status ON public.billing_documents(user_id, status, date DESC);
EXCEPTION WHEN duplicate_table THEN
    RAISE NOTICE 'Índice idx_billing_status ya existe, omitiendo.';
END $$;

DO $$ BEGIN
    CREATE INDEX idx_credit_notes_user ON public.credit_notes(user_id, date DESC);
EXCEPTION WHEN duplicate_table THEN
    RAISE NOTICE 'Índice idx_credit_notes_user ya existe, omitiendo.';
END $$;

DO $$ BEGIN
    CREATE INDEX idx_credit_notes_original ON public.credit_notes(original_document_id);
EXCEPTION WHEN duplicate_table THEN
    RAISE NOTICE 'Índice idx_credit_notes_original ya existe, omitiendo.';
END $$;

-- 6. Función para prevenir facturar una cotización que ya tiene documento activo
CREATE OR REPLACE FUNCTION public.prevent_duplicate_billing()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.quote_id IS NOT NULL AND EXISTS (
        SELECT 1 FROM public.billing_documents
        WHERE quote_id = NEW.quote_id
          AND status = 'active'
          AND id IS DISTINCT FROM NEW.id
    ) THEN
        RAISE EXCEPTION 'La cotización ya tiene una factura o boleta activa. Anule el documento anterior para emitir uno nuevo.';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger (idempotente: eliminar si existe y recrear)
DO $$ BEGIN
    CREATE TRIGGER trg_prevent_duplicate_billing
        BEFORE INSERT OR UPDATE ON public.billing_documents
        FOR EACH ROW EXECUTE FUNCTION public.prevent_duplicate_billing();
EXCEPTION WHEN duplicate_object THEN
    RAISE NOTICE 'Trigger trg_prevent_duplicate_billing ya existe, omitiendo.';
END $$;

-- 7. RLS para credit_notes
ALTER TABLE public.credit_notes ENABLE ROW LEVEL SECURITY;

DO $$ BEGIN
    CREATE POLICY "Users can only access their own credit notes"
        ON public.credit_notes FOR ALL
        USING (auth.uid() = user_id);
EXCEPTION WHEN duplicate_object THEN
    RAISE NOTICE 'Política de credit_notes ya existe, omitiendo.';
END $$;
