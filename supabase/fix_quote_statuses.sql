-- Corregir estado de cotizaciones que ya fueron facturadas o firmadas
-- Ejecutar en Supabase SQL Editor

-- 1. Cotizaciones facturadas pero con estado 'draft' → cambiar a 'accepted'
UPDATE public.quotes
SET status = 'accepted'
WHERE is_invoiced = true AND status = 'draft';

-- 2. Cotizaciones firmadas pero con estado 'draft' → cambiar a 'accepted'
UPDATE public.quotes
SET status = 'accepted'
WHERE signature_public_url IS NOT NULL AND signature_public_url != '' AND status = 'draft';

-- Verificar resultados
SELECT folio, status, is_invoiced, signature_public_url IS NOT NULL as is_signed
FROM public.quotes
ORDER BY folio DESC;
