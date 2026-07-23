# Obras y Bitácora de Mantenciones — Diseño de Integración

## Tablas agregadas al esquema

### `public.works` (Obras / Proyectos)

| Campo | Tipo | Descripción |
|-------|------|-------------|
| `id` | uuid | PK |
| `user_id` | uuid | FK a `auth.users` (RLS) |
| `client_id` | uuid | FK a `clients` (opcional). Si la obra pertenece a un cliente existente. |
| `name` | text | Nombre de la obra |
| `address` | text | Dirección textual |
| `latitude` | numeric(10,8) | Latitud GPS |
| `longitude` | numeric(11,8) | Longitud GPS |
| `status` | text | Estado: `active`, `completed`, `archived`, `on_hold` |
| `start_date` | date | Fecha de inicio del proyecto |
| `end_date` | date | Fecha de término del proyecto |
| `description` | text | Notas generales |

**Relaciones:**
- `works.client_id → clients.id` (opcional)
- `quotes.work_id → works.id` (opcional, `ON DELETE SET NULL`)

### `public.maintenance_logs` (Bitácora)

| Campo | Tipo | Descripción |
|-------|------|-------------|
| `id` | uuid | PK |
| `user_id` | uuid | FK a `auth.users` (RLS) |
| `work_id` | uuid | FK a `works` (obligatorio) |
| `date` | date | Fecha de la visita/mantención |
| `type` | text | Tipo: `preventive`, `corrective`, `emergency` |
| `status` | text | Estado: `scheduled`, `completed`, `cancelled` |
| `description` | text | Detalle de lo realizado |
| `performed_by` | text | Nombre del técnico |
| `next_maintenance_date` | date | Fecha sugerida próxima visita |
| `geostamp_lat` | numeric(10,8) | Latitud GPS **del momento del registro** |
| `geostamp_lng` | numeric(11,8) | Longitud GPS **del momento del registro** |
| `photos` | jsonb | Array `[{url, caption, taken_at}]` |

---

## Integración con Cotizaciones

```
┌──────────────┐         ┌──────────────┐         ┌──────────────┐
│   clients    │◄────────│    works     │◄────────│   quotes     │
│  (cliente)   │  0..1   │   (obra)     │  0..1   │ (cotización) │
└──────────────┘         └──────┬───────┘         └──────────────┘
                                │
                                ▼
                       ┌──────────────┐
                       │maintenance_  │
                       │    logs      │
                       └──────────────┘
```

**Casos de uso:**

1. **Cotización para una obra nueva**
   - Usuario crea `Work` desde `WorkFormScreen` (nombre, dirección, GPS)
   - Luego crea `Quote` y selecciona la obra en `QuoteFormScreen` (nuevo campo `work_id`)
   - El PDF de la cotización puede incluir el nombre de la obra y su dirección

2. **Cotización para un cliente sin obra específica**
   - `work_id` queda `NULL` en `Quote`
   - Comportamiento actual sin cambios

3. **Bitácora posterior a la cotización**
   - Una vez aceptada la cotización, el usuario visita la obra
   - Crea `MaintenanceLog` vinculado a `works.id`
   - Captura GPS actual (`geostamp_lat/lng`) para constancia de visita
   - Sube fotos a bucket `maintenance_photos` y guarda URLs en `photos`

---

## Flujo de pantallas (futuro)

### 1. Lista de Obras (`WorkListScreen`)
- Lista de obras del usuario con búsqueda por nombre/dirección
- Cada tile muestra: nombre, dirección, cantidad de cotizaciones, cantidad de mantenciones
- FAB para crear obra nueva

### 2. Formulario de Obra (`WorkFormScreen`)
- Campos: nombre, dirección, descripción
- **Selector de cliente** (opcional, reutiliza `ClientSelectionScreen`)
- **Botón de geolocalización**: usa `geolocator` para capturar `lat/lng` actuales
- Mapa miniatura con pin (opcional, `flutter_map` o `google_maps_flutter`)

### 3. Detalle de Obra (`WorkDetailScreen`)
- Tabs:
  - **Info**: datos de la obra, mapa con ubicación, cliente asociado
  - **Cotizaciones**: listado de quotes con `work_id = esta obra`
  - **Bitácora**: listado de `maintenance_logs` ordenado por fecha DESC

### 4. Formulario de Bitácora (`MaintenanceLogFormScreen`)
- Campos: fecha, descripción, realizó por, próxima mantención
- **Botón de geostamp**: captura GPS actual al momento de guardar
- **Galería de fotos**: sube múltiples fotos a Supabase Storage bucket `maintenance_photos`
  - Cada foto se guarda con ruta: `maintenance_photos/{user_id}/{log_id}/{timestamp}.jpg`
  - Las URLs se almacenan en el campo JSONB `photos`

---

## Geolocalización en Flutter

```dart
import 'package:geolocator/geolocator.dart';

Future<void> captureGeostamp() async {
  final permission = await Geolocator.requestPermission();
  if (permission == LocationPermission.denied) return;

  final position = await Geolocator.getCurrentPosition(
    desiredAccuracy: LocationAccuracy.high,
  );

  // Guardar en maintenance_logs
  final geostampLat = position.latitude;
  final geostampLng = position.longitude;
}
```

**Dependencias a agregar:**
```yaml
dependencies:
  geolocator: ^13.0.0
  flutter_map: ^8.0.0   # opcional, para mostrar mapa
```

---

## Supabase Storage

### Nuevo bucket: `maintenance_photos`

**Política de subida:**
```sql
create policy "Users can upload maintenance photos"
  on storage.objects for insert
  with check (
    bucket_id = 'maintenance_photos'
    and auth.uid()::text = (storage.foldername(name))[1]
  );
```

**Política de lectura:**
```sql
create policy "Users can read their maintenance photos"
  on storage.objects for select
  using (
    bucket_id = 'maintenance_photos'
    and auth.uid()::text = (storage.foldername(name))[1]
  );
```

**Estructura de rutas:**
```
maintenance_photos/
  └── {user_id}/
      └── {maintenance_log_id}/
          └── {timestamp}.jpg
```

---

## Queries útiles

### Obras con última mantención
```sql
SELECT
  w.*,
  c.name as client_name,
  ml.date as last_maintenance_date,
  ml.next_maintenance_date
FROM public.works w
LEFT JOIN public.clients c ON c.id = w.client_id
LEFT JOIN LATERAL (
  SELECT date, next_maintenance_date
  FROM public.maintenance_logs
  WHERE work_id = w.id
  ORDER BY date DESC
  LIMIT 1
) ml ON true
WHERE w.user_id = auth.uid();
```

### Mantenciones vencidas o próximas (7 días)
```sql
SELECT
  w.name as work_name,
  w.address,
  ml.next_maintenance_date
FROM public.maintenance_logs ml
JOIN public.works w ON w.id = ml.work_id
WHERE w.user_id = auth.uid()
  AND ml.next_maintenance_date <= current_date + interval '7 days'
ORDER BY ml.next_maintenance_date;
```

### Cotizaciones por obra
```sql
SELECT
  w.name as work_name,
  COUNT(q.id) as quote_count,
  SUM(q.total) as total_quoted  -- requiere JOIN con items o función get_quote_totals
FROM public.works w
LEFT JOIN public.quotes q ON q.work_id = w.id
WHERE w.user_id = auth.uid()
GROUP BY w.id, w.name;
```

---

## Notas de implementación

1. **GPS no es obligatorio en `works`**: `latitude` y `longitude` son nullable. El usuario puede crear una obra sin capturar GPS.
2. **Geostamp sí se captura automáticamente** al crear un `maintenance_log`, pero puede ser opcional si el usuario no otorga permisos.
3. **Fotos en JSONB**: El campo `photos` es un array JSON flexible. Ejemplo:
   ```json
   [
     {"url": "https://.../photo1.jpg", "caption": "Fachada antes", "taken_at": "2026-05-07T10:00:00Z"},
     {"url": "https://.../photo2.jpg", "caption": "Fachada después", "taken_at": "2026-05-07T12:00:00Z"}
   ]
   ```
4. **Sin PostGIS**: Las coordenadas se guardan como `numeric`. Para queries de proximidad ("obras a menos de 5 km"), se puede usar la fórmula Haversine en la app o en una función SQL. Si más adelante se necesitan queries geoespaciales complejas, se habilita la extensión `postgis` en Supabase.
