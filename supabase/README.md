# Supabase — Documentación del Esquema y Arquitectura

## Archivos

| Archivo | Contenido |
|---------|-----------|
| **`schema.sql`** | Esquema SQL completo: tablas, tipos, índices, triggers, funciones, RLS, seeds |
| **`REGISTRO_CON_RUT.md`** | Diseño del registro con RUT único global para evitar multicuentas |
| **`OBRAS_Y_BITACORA.md`** | Tablas `works` y `maintenance_logs`, flujo de pantallas, geolocalización |
| **`ALMACENAMIENTO.md`** | Estrategia de Storage: buckets, rutas, URLs firmadas, políticas |
| **`FREEMIUM.md`** | Modelo de suscripción: planes, features, límites, verificación en SQL y Flutter |

## Tablas principales

```
auth.users
    │
    ├──► profiles              (RUT único global)
    │
    ├──► clients
    │       │
    │       └──► works         (lat/lng de obra)
    │               │
    │               ├──► quotes
    │               │       ├──► quote_sections
    │               │       │       └──► quote_subsections
    │               │       │               └──► quote_items
    │               │       │
    │               │       ├──► quote_attachments  (metadata de archivos)
    │               │       ├──► quote_status_logs  (historial de estados)
    │               │       ├──► quote_share_links  (links públicos)
    │               │       └──► billing_documents
    │               │
    │               └──► maintenance_logs
    │                       └──► photos en Storage
    │
    ├──► products
    │       └──► product_categories
    │
    ├──► quote_templates       (plantillas reutilizables)
    │
    ├──► notifications         (alertas internas)
    │
    ├──► folio_counters
    │
    └──► pending_operations
```

## Buckets de Storage

| Bucket | Para qué | Ruta ejemplo |
|--------|---------|--------------|
| `logos` | Logo de empresa | `logos/{user_id}/logo_123.png` |
| `signatures` | Firma digital de cotización | `signatures/{user_id}/{quote_id}/sig_123.png` |
| `quote_attachments` | Fotos/planos adjuntos a cotización | `quote_attachments/{user_id}/{quote_id}/plano.pdf` |
| `maintenance_photos` | Fotos de bitácora de mantención | `maintenance_photos/{user_id}/{log_id}/photo_123.jpg` |

## Features nuevos incluidos en el esquema

- ✅ Registro con RUT único global (anti-multicuentas)
- ✅ Estados de cotización: draft, sent, accepted, rejected, expired
- ✅ Fecha de validez de cotización (`valid_until`)
- ✅ Descuentos por línea (`quote_items.discount_percent`) y descuento global (`quotes.global_discount_percent`)
- ✅ Obras/proyectos con geolocalización GPS (`works.latitude`, `works.longitude`)
- ✅ Cotizaciones vinculadas a obra (`quotes.work_id`)
- ✅ Bitácora de mantenciones con geostamp (`maintenance_logs.geostamp_lat/lng`)
- ✅ Fotos en bitácora (`maintenance_logs.photos` JSONB)
- ✅ Adjuntos en cotizaciones (`quote_attachments` tabla)
- ✅ Categorías de productos (`product_categories`)
- ✅ Todas las imágenes en Supabase Storage (sin ImgBB)
- ✅ Modelo freemium con 3 planes: free, pro, enterprise
- ✅ Verificación de features por plan (`has_feature_access()`)
- ✅ Límites numéricos por plan (cotizaciones, clientes, productos, obras)
- ✅ Contadores mensuales con reset automático
- ✅ Plantillas de cotización (`quote_templates`)
- ✅ Historial de cambios de estado (`quote_status_logs`)
- ✅ Notificaciones internas (`notifications`)
- ✅ Links compartibles para clientes (`quote_share_links`)
- ✅ Campo `is_invoiced` + `invoice_id` en cotizaciones
- ✅ Geostamp y fotos en bitácora de mantenciones
- ✅ Estados de obra (`active`, `completed`, `archived`, `on_hold`)
- ✅ Imágenes de productos (`products.image_url`)

## Próximos pasos

1. Revisar y validar `schema.sql`
2. Crear proyecto en Supabase y ejecutar el schema
3. Crear los 4 buckets en Storage
4. Implementar `SupabaseService` (reemplazo de `FirestoreService`)
5. Implementar `SupabaseAuthService` (reemplazo de `AuthService`)
6. Implementar `SupabaseStorageService` (reemplazo de `ImageService`)
7. Migrar pantallas una a una

## Notas

- Todo el schema está preparado para **RLS** (Row Level Security). Cada tabla tiene políticas que restringen el acceso al `user_id` autenticado.
- Las políticas de Storage validan que el primer segmento del path sea el `user_id`, evitando acceso cruzado entre usuarios.
- No se usa **PostGIS** por ahora. Las coordenadas se guardan como `numeric`. Si más adelante se necesitan queries de proximidad complejas, se habilita la extensión.
- Las URLs de Storage son **privadas** (requieren token firmado). No hay datos públicos.
