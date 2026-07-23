-- Migración: Crear bucket 'signatures' y políticas RLS para firmas digitales
-- Ejecutar en Supabase SQL Editor

-- Crear bucket 'signatures' si no existe
insert into storage.buckets (id, name, public)
select 'signatures', 'signatures', true
where not exists (
    select 1 from storage.buckets where id = 'signatures'
);

-- Política: usuarios pueden subir sus propias firmas
CREATE POLICY "Users can upload their own signatures"
    ON storage.objects FOR INSERT
    WITH CHECK (
        bucket_id = 'signatures'
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

-- Política: usuarios pueden ver sus propias firmas
CREATE POLICY "Users can view their own signatures"
    ON storage.objects FOR SELECT
    USING (
        bucket_id = 'signatures'
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

-- Política: usuarios pueden eliminar sus propias firmas
CREATE POLICY "Users can delete their own signatures"
    ON storage.objects FOR DELETE
    USING (
        bucket_id = 'signatures'
        AND auth.uid()::text = (storage.foldername(name))[1]
    );
