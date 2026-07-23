-- ============================================================================
-- MIGRACIÓN: Buckets de Supabase Storage
-- ============================================================================
-- Crea los buckets necesarios para logos, firmas, adjuntos y fotos de mantención.
-- Idempotente: puede ejecutarse varias veces sin errores.
-- ============================================================================

-- Bucket para logos de empresa
DO $$ BEGIN
    INSERT INTO storage.buckets (id, name, public, avif_autodetection, file_size_limit, allowed_mime_types)
    VALUES ('logos', 'logos', true, false, 5242880, ARRAY['image/png', 'image/jpeg', 'image/jpg']);
EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'Bucket logos ya existe, omitiendo.';
END $$;

-- Bucket para firmas digitales
DO $$ BEGIN
    INSERT INTO storage.buckets (id, name, public, avif_autodetection, file_size_limit, allowed_mime_types)
    VALUES ('signatures', 'signatures', true, false, 2097152, ARRAY['image/png']);
EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'Bucket signatures ya existe, omitiendo.';
END $$;

-- Bucket para adjuntos de cotización
DO $$ BEGIN
    INSERT INTO storage.buckets (id, name, public, avif_autodetection, file_size_limit, allowed_mime_types)
    VALUES ('quote_attachments', 'quote_attachments', true, false, 10485760, ARRAY['image/png', 'image/jpeg', 'image/jpg', 'application/pdf']);
EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'Bucket quote_attachments ya existe, omitiendo.';
END $$;

-- Bucket para fotos de mantención
DO $$ BEGIN
    INSERT INTO storage.buckets (id, name, public, avif_autodetection, file_size_limit, allowed_mime_types)
    VALUES ('maintenance_photos', 'maintenance_photos', true, false, 10485760, ARRAY['image/png', 'image/jpeg', 'image/jpg']);
EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'Bucket maintenance_photos ya existe, omitiendo.';
END $$;

-- ============================================================================
-- POLÍTICAS DE STORAGE
-- ============================================================================

-- Políticas para bucket logos
DO $$ BEGIN
    CREATE POLICY "Users can upload their own logo"
        ON storage.objects FOR INSERT
        WITH CHECK (bucket_id = 'logos' AND auth.uid()::text = (storage.foldername(name))[1]);
EXCEPTION WHEN duplicate_object THEN
    RAISE NOTICE 'Política upload logos ya existe, omitiendo.';
END $$;

DO $$ BEGIN
    CREATE POLICY "Users can read their own logo"
        ON storage.objects FOR SELECT
        USING (bucket_id = 'logos' AND auth.uid()::text = (storage.foldername(name))[1]);
EXCEPTION WHEN duplicate_object THEN
    RAISE NOTICE 'Política read logos ya existe, omitiendo.';
END $$;

DO $$ BEGIN
    CREATE POLICY "Users can update their own logo"
        ON storage.objects FOR UPDATE
        USING (bucket_id = 'logos' AND auth.uid()::text = (storage.foldername(name))[1]);
EXCEPTION WHEN duplicate_object THEN
    RAISE NOTICE 'Política update logos ya existe, omitiendo.';
END $$;

DO $$ BEGIN
    CREATE POLICY "Users can delete their own logo"
        ON storage.objects FOR DELETE
        USING (bucket_id = 'logos' AND auth.uid()::text = (storage.foldername(name))[1]);
EXCEPTION WHEN duplicate_object THEN
    RAISE NOTICE 'Política delete logos ya existe, omitiendo.';
END $$;

-- Políticas para bucket signatures
DO $$ BEGIN
    CREATE POLICY "Users can upload signatures"
        ON storage.objects FOR INSERT
        WITH CHECK (bucket_id = 'signatures' AND auth.uid()::text = (storage.foldername(name))[1]);
EXCEPTION WHEN duplicate_object THEN
    RAISE NOTICE 'Política upload signatures ya existe, omitiendo.';
END $$;

DO $$ BEGIN
    CREATE POLICY "Users can read signatures"
        ON storage.objects FOR SELECT
        USING (bucket_id = 'signatures' AND auth.uid()::text = (storage.foldername(name))[1]);
EXCEPTION WHEN duplicate_object THEN
    RAISE NOTICE 'Política read signatures ya existe, omitiendo.';
END $$;

DO $$ BEGIN
    CREATE POLICY "Users can delete signatures"
        ON storage.objects FOR DELETE
        USING (bucket_id = 'signatures' AND auth.uid()::text = (storage.foldername(name))[1]);
EXCEPTION WHEN duplicate_object THEN
    RAISE NOTICE 'Política delete signatures ya existe, omitiendo.';
END $$;

-- Políticas para bucket quote_attachments
DO $$ BEGIN
    CREATE POLICY "Users can upload quote attachments"
        ON storage.objects FOR INSERT
        WITH CHECK (bucket_id = 'quote_attachments' AND auth.uid()::text = (storage.foldername(name))[1]);
EXCEPTION WHEN duplicate_object THEN
    RAISE NOTICE 'Política upload attachments ya existe, omitiendo.';
END $$;

DO $$ BEGIN
    CREATE POLICY "Users can read quote attachments"
        ON storage.objects FOR SELECT
        USING (bucket_id = 'quote_attachments' AND auth.uid()::text = (storage.foldername(name))[1]);
EXCEPTION WHEN duplicate_object THEN
    RAISE NOTICE 'Política read attachments ya existe, omitiendo.';
END $$;

DO $$ BEGIN
    CREATE POLICY "Users can delete quote attachments"
        ON storage.objects FOR DELETE
        USING (bucket_id = 'quote_attachments' AND auth.uid()::text = (storage.foldername(name))[1]);
EXCEPTION WHEN duplicate_object THEN
    RAISE NOTICE 'Política delete attachments ya existe, omitiendo.';
END $$;

-- Políticas para bucket maintenance_photos
DO $$ BEGIN
    CREATE POLICY "Users can upload maintenance photos"
        ON storage.objects FOR INSERT
        WITH CHECK (bucket_id = 'maintenance_photos' AND auth.uid()::text = (storage.foldername(name))[1]);
EXCEPTION WHEN duplicate_object THEN
    RAISE NOTICE 'Política upload maintenance ya existe, omitiendo.';
END $$;

DO $$ BEGIN
    CREATE POLICY "Users can read maintenance photos"
        ON storage.objects FOR SELECT
        USING (bucket_id = 'maintenance_photos' AND auth.uid()::text = (storage.foldername(name))[1]);
EXCEPTION WHEN duplicate_object THEN
    RAISE NOTICE 'Política read maintenance ya existe, omitiendo.';
END $$;

DO $$ BEGIN
    CREATE POLICY "Users can delete maintenance photos"
        ON storage.objects FOR DELETE
        USING (bucket_id = 'maintenance_photos' AND auth.uid()::text = (storage.foldername(name))[1]);
EXCEPTION WHEN duplicate_object THEN
    RAISE NOTICE 'Política delete maintenance ya existe, omitiendo.';
END $$;
