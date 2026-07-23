# Modelo Freemium — Diseño de Suscripciones

## Objetivo
La aplicación tiene tres niveles de suscripción: **Free**, **Pro** y **Enterprise**. Este documento define qué funcionalidades tiene cada plan, los límites numéricos y cómo se verifican tanto en el backend (PostgreSQL) como en el frontend (Flutter).

> **Nota importante**: El cobro real no está implementado. Los planes se asignan manualmente o simulan cambios. La arquitectura está preparada para integrar Stripe/PayPal en el futuro.

---

## Tablas de suscripción

### `profiles` (campos agregados)

| Campo | Tipo | Descripción |
|-------|------|-------------|
| `plan` | `plan_tier` | Nivel actual: `free`, `pro`, `enterprise` |
| `plan_expires_at` | `timestamptz` | Fecha de vencimiento. `NULL` = sin vencimiento. Si venció, se comporta como `free`. |
| `quotes_used_this_month` | `integer` | Contador de cotizaciones creadas en el mes actual |
| `quotes_limit` | `integer` | Límite mensual de cotizaciones |
| `clients_limit` | `integer` | Límite total de clientes |
| `products_limit` | `integer` | Límite total de productos |
| `works_limit` | `integer` | Límite total de obras |

### `plan_features`

Define qué features tiene cada plan. Se consulta con:

```sql
SELECT feature FROM plan_features WHERE plan = 'pro' AND enabled = true;
```

### `feature_code` (enum)

| Feature | Descripción |
|---------|-------------|
| `zone_quotes` | Cotizaciones por zonas/partidas |
| `discounts` | Descuentos por línea y global |
| `quote_attachments` | Adjuntar archivos a cotizaciones |
| `signature` | Firmas digitales en cotizaciones |
| `billing` | Facturación electrónica (DTE) |
| `works` | Obras/proyectos con geolocalización |
| `maintenance_logs` | Bitácora de mantenciones |
| `excel_export` | Exportar a Excel/CSV |
| `quote_templates` | Plantillas de cotización reutilizables |
| `custom_pdf` | Personalizar colores y layout del PDF |
| `advanced_analytics` | Dashboard con gráficos avanzados |
| `multiple_profiles` | Múltiples perfiles de empresa |
| `api_access` | Acceso a API/webhooks |
| `priority_support` | Soporte prioritario (etiqueta/visual) |

---

## Límites por plan

| Recurso | Free | Pro | Enterprise |
|---------|------|-----|------------|
| **Cotizaciones/mes** | 10 | 100 | Ilimitado |
| **Clientes** | 20 | 200 | Ilimitado |
| **Productos** | 30 | 500 | Ilimitado |
| **Obras** | 0 | 50 | Ilimitado |
| **Adjuntos/cotización** | 0 | 10 | 50 |
| **Fotos/mantención** | 0 | 10 | 50 |

---

## Features por plan

### Free (gratuito)
- ✅ Cotizaciones simples (hasta 10/mes)
- ✅ Clientes (hasta 20)
- ✅ Productos (hasta 30)
- ✅ PDF básico con logo
- ✅ Firma digital básica
- ❌ Cotizaciones por zonas/partidas
- ❌ Descuentos
- ❌ Adjuntos
- ❌ Facturación
- ❌ Obras
- ❌ Bitácora
- ❌ Exportar Excel
- ❌ Plantillas
- ❌ Personalizar PDF
- ❌ Analytics avanzado

### Pro (de pago)
- Todo lo de Free, más:
- ✅ Cotizaciones por zonas/partidas
- ✅ Descuentos por línea y global
- ✅ Adjuntar archivos a cotizaciones
- ✅ Facturación electrónica (DTE)
- ✅ Obras con geolocalización
- ✅ Bitácora de mantenciones
- ✅ Exportar a Excel/CSV
- ✅ Plantillas de cotización
- ✅ Personalizar PDF (colores, fuentes)
- Cotizaciones: 100/mes
- Clientes: 200
- Productos: 500

### Enterprise (de pago)
- Todo lo de Pro, más:
- ✅ Dashboard con gráficos avanzados
- ✅ Múltiples perfiles de empresa
- ✅ API/Webhooks
- ✅ Soporte prioritario (badge visual)
- Todo ilimitado

---

## Funciones SQL de verificación

### 1. `has_feature_access(user_id, feature)`

Verifica si el usuario tiene acceso a una feature según su plan activo.

```sql
SELECT public.has_feature_access(
    'a1b2c3d4-e5f6-7890-abcd-ef1234567890'::uuid,
    'zone_quotes'::feature_code
);
-- Returns: true o false
```

**Lógica:**
1. Obtiene `plan` y `plan_expires_at` de `profiles`
2. Si `plan_expires_at < now()`, trata como `free`
3. Busca en `plan_features` si existe el par `(plan, feature)` con `enabled = true`

### 2. `can_create_quote(user_id)`

Verifica si el usuario no ha excedido su límite mensual de cotizaciones.

```sql
SELECT public.can_create_quote('a1b2c3d4...'::uuid);
-- Returns: true o false
```

### 3. `increment_quote_counter(user_id)`

Incrementa el contador mensual al crear una cotización.

```sql
SELECT public.increment_quote_counter('a1b2c3d4...'::uuid);
```

### 4. `reset_monthly_counters()`

Resetea `quotes_used_this_month` a 0 para todos los usuarios. Se ejecuta el 1° de cada mes.

```sql
SELECT public.reset_monthly_counters();
```

> **Cómo automatizar**: En Supabase, usar **Cron Jobs** (extensión `pg_cron`) o una **Edge Function** invocada por un trigger de tiempo.

---

## Implementación en Flutter

### Servicio de suscripción

```dart
class SubscriptionService {
  final SupabaseClient _client;

  SubscriptionService(this._client);

  /// Verifica si el usuario actual tiene acceso a una feature
  Future<bool> hasFeature(FeatureCode feature) async {
    final userId = _client.auth.currentUser!.id;
    final result = await _client.rpc(
      'has_feature_access',
      params: {'p_user_id': userId, 'p_feature': feature.name},
    );
    return result as bool;
  }

  /// Verifica si puede crear una cotización más este mes
  Future<bool> canCreateQuote() async {
    final userId = _client.auth.currentUser!.id;
    final result = await _client.rpc('can_create_quote', params: {
      'p_user_id': userId,
    });
    return result as bool;
  }

  /// Obtiene el plan actual del usuario
  Future<PlanTier> getCurrentPlan() async {
    final userId = _client.auth.currentUser!.id;
    final data = await _client
        .from('profiles')
        .select('plan, plan_expires_at')
        .eq('user_id', userId)
        .single();

    final expiresAt = data['plan_expires_at'];
    if (expiresAt != null && DateTime.parse(expiresAt).isBefore(DateTime.now())) {
      return PlanTier.free;
    }
    return PlanTier.values.byName(data['plan']);
  }
}
```

### Enums en Dart

```dart
enum PlanTier { free, pro, enterprise }

enum FeatureCode {
  zoneQuotes,
  discounts,
  quoteAttachments,
  signature,
  billing,
  works,
  maintenanceLogs,
  excelExport,
  quoteTemplates,
  customPdf,
  advancedAnalytics,
  multipleProfiles,
  apiAccess,
  prioritySupport,
}
```

### Uso en pantallas

```dart
// En QuoteFormScreen, antes de mostrar el botón "Cotización por zonas"
FutureBuilder<bool>(
  future: subscriptionService.hasFeature(FeatureCode.zoneQuotes),
  builder: (context, snapshot) {
    if (snapshot.data == true) {
      return IconButton(
        icon: const Icon(Icons.account_tree),
        onPressed: () => convertToZoneQuote(),
      );
    }
    return const SizedBox.shrink(); // Ocultar feature de pago
  },
);

// Antes de crear una cotización
final canCreate = await subscriptionService.canCreateQuote();
if (!canCreate) {
  showDialog(
    context: context,
    builder: (_) => const LimitReachedDialog(
      title: 'Límite de cotizaciones alcanzado',
      message: 'Has usado tus 10 cotizaciones del mes. Actualiza a Pro para crear más.',
    ),
  );
  return;
}
```

### Widget reutilizable: `PremiumFeatureGate`

```dart
class PremiumFeatureGate extends StatelessWidget {
  final FeatureCode feature;
  final Widget child;
  final Widget? fallback;

  const PremiumFeatureGate({
    required this.feature,
    required this.child,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: SubscriptionService.instance.hasFeature(feature),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }
        if (snapshot.data == true) return child;
        return fallback ?? const SizedBox.shrink();
      },
    );
  }
}
```

Uso:
```dart
PremiumFeatureGate(
  feature: FeatureCode.works,
  child: ListTile(
    title: const Text('Obras'),
    onTap: () => navigateToWorks(),
  ),
  fallback: ListTile(
    title: const Text('Obras'),
    trailing: const Icon(Icons.lock, color: Colors.grey),
    onTap: () => showUpgradeDialog(),
  ),
);
```

---

## Simulación de planes (sin cobro real)

### Opción A: Cambio manual en base de datos

Un administrador ejecuta directamente en SQL:

```sql
UPDATE public.profiles
SET plan = 'pro',
    plan_expires_at = '2027-12-31'::timestamptz,
    quotes_limit = 100,
    clients_limit = 200,
    products_limit = 500
WHERE user_id = 'uuid-del-usuario';
```

### Opción B: Botón "Simular upgrade" en la app (solo para desarrollo)

```dart
// En ProfileScreen, solo visible en modo debug
if (kDebugMode) ...[
  ListTile(
    title: const Text('[DEV] Simular plan Pro'),
    onTap: () async {
      await supabase.from('profiles').update({
        'plan': 'pro',
        'plan_expires_at': '2027-12-31T00:00:00Z',
        'quotes_limit': 100,
        'clients_limit': 200,
        'products_limit': 500,
      }).eq('user_id', supabase.auth.currentUser!.id);
    },
  ),
]
```

### Opción C: Edge Function con "código de activación"

```typescript
// supabase/functions/activate-plan/index.ts
// El usuario ingresa un código "DEMO-PRO-2026" y se activa el plan
```

---

## Pantallas de upsell

Cuando un usuario free intenta usar una feature de pago:

```
┌─────────────────────────────────────────┐
│  🔒 Función Pro                          │
│                                         │
│  Las cotizaciones por zonas y partidas  │
│  están disponibles en el plan Pro.      │
│                                         │
│  ┌─────────────────────────────────┐   │
│  │  Ver planes y precios          │   │
│  └─────────────────────────────────┘   │
│                                         │
│  [Cerrar]                               │
└─────────────────────────────────────────┘
```

La app muestra este diálogo en vez de bloquear silenciosamente la feature.

---

## Límites en el backend vs frontend

| Verificación | Dónde | Por qué |
|-------------|-------|---------|
| `has_feature_access()` | Backend (RPC) + Frontend | El backend es la fuente de verdad. El frontend solo oculta/muestra UI. |
| `can_create_quote()` | Backend (RPC) + Frontend | Doble verificación: frontend muestra advertencia, backend rechaza insert. |
| Límite de clientes | Backend (trigger) + Frontend | El trigger `BEFORE INSERT` en `clients` rechaza si `count >= limit`. |
| Límite de productos | Backend (trigger) + Frontend | Igual que clientes. |

### Trigger para límites de clientes

```sql
CREATE OR REPLACE FUNCTION check_client_limit()
RETURNS TRIGGER AS $$
DECLARE
    current_count integer;
    max_limit integer;
BEGIN
    SELECT COUNT(*), clients_limit
    INTO current_count, max_limit
    FROM public.clients
    JOIN public.profiles ON profiles.user_id = clients.user_id
    WHERE clients.user_id = NEW.user_id
    GROUP BY clients_limit;

    IF current_count >= max_limit THEN
        RAISE EXCEPTION 'Límite de clientes alcanzado para el plan actual';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_client_limit
    BEFORE INSERT ON public.clients
    FOR EACH ROW EXECUTE FUNCTION check_client_limit();
```

---

## Futuro: Integración con pasarela de pagos

Cuando se implemente el cobro real, el flujo sería:

1. Usuario selecciona plan en la app
2. App redirige a Stripe/PayPal checkout
3. Pasarela confirma el pago vía webhook
4. Webhook llama a Edge Function de Supabase
5. Edge Function actualiza `profiles.plan`, `plan_expires_at` y límites
6. App recibe notificación y refresca estado de suscripción

**La arquitectura actual ya está preparada para esto.** Solo hay que:
- Crear la Edge Function del webhook
- Agregar la lógica de checkout en la app
- Todo lo demás (verificación de features, límites) ya funciona

---

## Resumen de cambios en el esquema

| Cambio | Archivo | Líneas |
|--------|---------|--------|
| `plan_tier` enum | `schema.sql` | Tipo creado |
| `feature_code` enum | `schema.sql` | Tipo creado |
| Campos en `profiles` | `schema.sql` | `plan`, `plan_expires_at`, `quotes_used_this_month`, `quotes_limit`, `clients_limit`, `products_limit`, `works_limit` |
| Tabla `plan_features` | `schema.sql` | Matriz de features por plan |
| Función `has_feature_access()` | `schema.sql` | Verifica acceso a feature |
| Función `can_create_quote()` | `schema.sql` | Verifica límite mensual |
| Función `increment_quote_counter()` | `schema.sql` | Incrementa contador |
| Función `reset_monthly_counters()` | `schema.sql` | Resetea contadores |
| Seeds `plan_features` | `schema.sql` | Inserts iniciales |
