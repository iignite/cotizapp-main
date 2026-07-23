# Estrategia de Almacenamiento de Archivos

## Resumen

Todas las imágenes y documentos se almacenan en **Supabase Storage** (no en ImgBB ni Firebase Storage). Cada tipo de archivo tiene su propio bucket privado. Las URLs se guardan en las tablas de PostgreSQL.

---

## Buckets de Supabase Storage

| Bucket | Privacidad | Tipos de archivo | Límite sugerido |
|--------|-----------|------------------|-----------------|
| `logos` | Privado | PNG, JPG, WEBP | 2MB |
| `signatures` | Privado | PNG | 1MB |
| `quote_attachments` | Privado | PNG, JPG, PDF, HEIC | 10MB |
| `maintenance_photos` | Privado | JPG, PNG | 5MB |

> **Privado** significa que las URLs requieren token firmado de Supabase. No son públicas.

---

## Estructura de rutas

### 1. Logos de empresa
```
logos/
  └── {user_id}/
      └── logo_{timestamp}.png
```

**Ejemplo:**
```
logos/a1b2c3d4/logo_1715097600.png
```

**Flujo:**
1. Usuario sube logo desde `ProfileScreen`
2. Se guarda en bucket `logos/{user_id}/logo_{timestamp}.png`
3. Se obtiene URL firmada con `supabase.storage.from('logos').createSignedUrl(path, 3600)`
4. Se guarda `logo_url` en `profiles.logo_url`
5. Se guarda `local_logo_path` en Hive para offline

**Reemplazo:**
- Cada nuevo logo sobreescribe el anterior (misma ruta) o se genera uno nuevo y se borra el viejo.
- Solo hay **un logo activo** por usuario.

---

### 2. Firmas digitales
```
signatures/
  └── {user_id}/
      └── {quote_id}/
          └── signature_{timestamp}.png
```

**Ejemplo:**
```
signatures/a1b2c3d4/quote-uuid/signature_1715097600.png
```

**Flujo:**
1. Cliente firma en `SignatureScreen` usando el widget `signature` (canvas)
2. Se exporta a PNG bytes
3. Se sube a bucket `signatures/{user_id}/{quote_id}/signature_{timestamp}.png`
4. Se guarda URL firmada en `quotes.signature_url`
5. Se guarda `signed_at` en `quotes.signed_at`

**Política:**
- Una firma **no se puede reemplazar**. Si se necesita firmar de nuevo, se crea un nuevo archivo y se actualiza `signature_url`.
- Al eliminar una cotización, se elimina la carpeta `signatures/{user_id}/{quote_id}/` completa.

---

### 3. Adjuntos de cotización
```
quote_attachments/
  └── {user_id}/
      └── {quote_id}/
          └── {filename}
```

**Ejemplo:**
```
quote_attachments/a1b2c3d4/quote-uuid/plano_electrico.pdf
quote_attachments/a1b2c3d4/quote-uuid/foto_obra_01.jpg
```

**Flujo:**
1. Desde `QuoteFormScreen` o `QuoteDetailScreen`, el usuario adjunta archivos
2. Se suben a bucket `quote_attachments/{user_id}/{quote_id}/{filename}`
3. Se inserta fila en `quote_attachments` (metadata)
4. Se muestran thumbnails o íconos en la pantalla de la cotización

**Tabla `quote_attachments`:**
```sql
id          uuid
cquote_id   uuid
file_name   text
file_type   text       -- image/jpeg, application/pdf
file_size   integer    -- bytes
storage_path text      -- {user_id}/{quote_id}/{filename}
public_url  text       -- URL firmada
uploaded_at timestamptz
```

**Límite:** máximo 10 archivos por cotización (controlado en la app).

---

### 4. Fotos de bitácora de mantención
```
maintenance_photos/
  └── {user_id}/
      └── {maintenance_log_id}/
          └── photo_{timestamp}.jpg
```

**Ejemplo:**
```
maintenance_photos/a1b2c3d4/log-uuid/photo_1715097600.jpg
```

**Flujo:**
1. Técnico toma foto desde `MaintenanceLogFormScreen`
2. Se sube a bucket `maintenance_photos/{user_id}/{log_id}/photo_{timestamp}.jpg`
3. Se inserta fila en `maintenance_logs` con `photos` JSONB:
   ```json
   [
     {
       "url": "https://.../photo_1715097600.jpg",
       "caption": "Fachada antes de mantención",
       "taken_at": "2026-05-07T10:00:00Z"
     }
   ]
   ```

**Diferencia con `quote_attachments`:**
- `quote_attachments` tiene tabla dedicada (más estructurado, permite queries SQL)
- `maintenance_logs.photos` usa JSONB (más flexible, menos joins)

---

## URLs firmadas (Signed URLs)

Supabase Storage privado requiere URLs firmadas para acceder desde la app:

```dart
// Obtener URL válida por 1 hora
final String signedUrl = await supabase
  .storage
  .from('logos')
  .createSignedUrl('a1b2c3d4/logo_1715097600.png', 3600);
```

**Estrategia de cache:**
- En la app, guardar las URLs firmadas en memoria con un TTL de 50 minutos
- Cuando expiran, renovar automáticamente en background
- Las URLs no se persisten en Hive (expiran), solo se persisten los `storage_path`

---

## Políticas de Storage (RLS)

Todas las políticas validan que el primer segmento del path sea el `user_id` del usuario autenticado:

```sql
-- Ejemplo para logos
with check (bucket_id = 'logos' and auth.uid()::text = (storage.foldername(name))[1]);
```

Esto garantiza que:
- Un usuario solo puede subir/ver/borrar archivos en su propia carpeta `{user_id}/`
- No puede acceder a logos, firmas ni fotos de otros usuarios

---

## Eliminación en cascada

| Entidad eliminada | Acción en Storage |
|-------------------|-------------------|
| Usuario (auth.users) | Borrar carpeta `{user_id}/` completa de todos los buckets |
| Cotización (quotes) | Borrar carpeta `signatures/{user_id}/{quote_id}/` y `quote_attachments/{user_id}/{quote_id}/` |
| Log de mantención (maintenance_logs) | Borrar carpeta `maintenance_photos/{user_id}/{log_id}/` |

**Implementación:**
- En Supabase, usar **Database Webhooks** o **Edge Functions** para ejecutar limpieza de Storage cuando se elimina una fila.
- Alternativa: la app se encarga de borrar archivos antes de eliminar la entidad en la DB.

---

## Comparación con la app actual

| Aspecto | Actual (Firebase + ImgBB) | Nuevo (Supabase) |
|---------|---------------------------|------------------|
| Logo | ImgBB API | Supabase Storage bucket `logos` |
| Firma | ImgBB API | Supabase Storage bucket `signatures` |
| Adjuntos cotización | No existe | Nuevo: bucket `quote_attachments` + tabla `quote_attachments` |
| Fotos mantención | No existe | Nuevo: bucket `maintenance_photos` + campo JSONB |
| API Key externa | ImgBB key hardcodeada | Ninguna. Todo es nativo de Supabase |
| Privacidad | Pública (ImgBB URLs) | Privada (URLs firmadas) |
| Offline | Guarda `localLogoPath` en Hive | Guarda `storage_path` en Hive, descarga con signed URL |

---

## Dependencias Flutter

```yaml
dependencies:
  supabase_flutter: ^2.0.0    # Ya incluye Storage client
  image_picker: ^1.0.0         # Para seleccionar fotos de galería/cámara
  path_provider: ^2.0.0        # Para rutas locales de cache
```

No se necesita `image_service` con ImgBB. Se reemplaza por `SupabaseStorageService`.
