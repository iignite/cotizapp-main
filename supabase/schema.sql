-- ============================================================================
-- Esquema SQL de Cotizapp para Supabase (PostgreSQL)
-- ============================================================================
-- Este script define todas las tablas, relaciones, índices y políticas
-- de seguridad a nivel de fila (RLS) necesarias para migrar desde Firestore.
--
-- Convenciones:
--   - Claves primarias: UUID generados por Supabase (gen_random_uuid())
--   - Timestamps automáticos: created_at / updated_at con triggers
--   - Soft delete: No se usa; eliminación es permanente (igual que Firestore)
--   - Moneda: Precios almacenados como NUMERIC(12,2) para evitar errores de punto flotante
--   - IVA fijo al 19% como constraint CHECK o valor por defecto
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. EXTENSIONES
-- ----------------------------------------------------------------------------
-- Nota: gen_random_uuid() viene de pgcrypto, ya activo por defecto en Supabase.
-- No se requieren extensiones adicionales.

-- ----------------------------------------------------------------------------
-- 2. TABLAS
-- ----------------------------------------------------------------------------

-- ============================================================================
-- TIPOS DE SUSCRIPCIÓN
-- ============================================================================
create type plan_tier as enum ('free', 'pro', 'enterprise');

-- ============================================================================
-- PERFILES DE USUARIO (CompanyProfile)
-- ============================================================================
-- Cada usuario autenticado tiene exactamente un perfil de empresa.
-- Se vincula con auth.users de Supabase Auth mediante user_id.
-- ============================================================================
create table public.profiles (
    id              uuid primary key default gen_random_uuid(),
    user_id         uuid not null unique references auth.users(id) on delete cascade,
    name            text not null,
    rut             text not null unique,        -- ÚNICO GLOBAL: evita multicuentas con el mismo RUT
    giro            text,
    address         text not null,
    comuna          text,
    city            text,
    phone           text not null,
    email           text,
    logo_url        text,                       -- URL en Supabase Storage
    local_logo_path text,                       -- Ruta local/cache (opcional)
    has_digital_signature boolean default false,
    digital_signature_path text,
    digital_signature_password text,
    plan            plan_tier default 'free',      -- Nivel de suscripción (free, pro, enterprise)
    plan_expires_at timestamptz,                   -- Fecha de vencimiento del plan (NULL = sin vencimiento)
    quotes_used_this_month integer default 0,      -- Contador de cotizaciones del mes actual
    quotes_limit    integer default 10,            -- Límite mensual según plan
    clients_limit   integer default 20,            -- Límite de clientes según plan
    products_limit  integer default 30,            -- Límite de productos según plan
    works_limit     integer default 0,             -- Límite de obras según plan (0 = free)
    maintenance_logs_limit integer default 0,      -- Límite de bitácoras según plan (0 = free)
    created_at      timestamptz default now(),
    updated_at      timestamptz default now()
);

comment on table public.profiles is 'Perfil de empresa vinculado a cada usuario autenticado';
comment on column public.profiles.user_id is 'Referencia a auth.users de Supabase Auth';
comment on column public.profiles.rut is 'RUT del representante o empresa. UNIQUE global para evitar multicuentas';
comment on column public.profiles.plan is 'Nivel de suscripción: free, pro o enterprise';
comment on column public.profiles.quotes_used_this_month is 'Contador de cotizaciones creadas en el mes actual (resetea mensualmente)';

-- ============================================================================
-- FEATURES POR PLAN (Modelo Freemium)
-- ============================================================================
-- Define qué funcionalidades están disponibles en cada nivel de suscripción.
-- La app consulta esta tabla para bloquear o mostrar features de pago.
-- ============================================================================
create type feature_code as enum (
    'zone_quotes',              -- Cotizaciones por zonas/partidas
    'discounts',                -- Descuentos por línea y global
    'quote_attachments',        -- Adjuntar archivos a cotizaciones
    'signature',                -- Firmas digitales en cotizaciones
    'billing',                  -- Facturación electrónica (DTE)
    'works',                    -- Obras/proyectos con geolocalización
    'maintenance_logs',         -- Bitácora de mantenciones
    'excel_export',             -- Exportar a Excel/CSV
    'quote_templates',          -- Plantillas de cotización reutilizables
    'custom_pdf',               -- Personalizar colores y layout del PDF
    'advanced_analytics',       -- Dashboard con gráficos avanzados
    'multiple_profiles',        -- Múltiples perfiles de empresa
    'api_access',               -- Acceso a API/webhooks
    'priority_support'          -- Soporte prioritario (etiqueta/visual)
);

create table public.plan_features (
    id          uuid primary key default gen_random_uuid(),
    plan        plan_tier not null,
    feature     feature_code not null,
    enabled     boolean default true,
    constraint unique_plan_feature unique (plan, feature)
);

comment on table public.plan_features is 'Matriz de funcionalidades disponibles por plan de suscripción';

-- ============================================================================
-- CLIENTES
-- ============================================================================
-- El RUT es UNIQUE por usuario (no global) ya que distintos usuarios pueden
-- tener clientes con el mismo RUT en contextos diferentes.
-- ============================================================================
create table public.clients (
    id          uuid primary key default gen_random_uuid(),
    user_id     uuid not null references auth.users(id) on delete cascade,
    name        text not null,
    rut         text,
    giro        text,
    address     text not null,
    comuna      text,
    city        text,
    phone       text not null,
    email       text,
    created_at  timestamptz default now(),
    updated_at  timestamptz default now(),
    constraint unique_user_rut unique (user_id, rut)
);

comment on table public.clients is 'Clientes de cada usuario';
comment on column public.clients.rut is 'RUT chileno con validación de formato en la app';

-- ============================================================================
-- OBRAS / PROYECTOS
-- ============================================================================
-- Cada obra o proyecto tiene ubicación geográfica (lat/lng) y está vinculada
-- opcionalmente a un cliente. Las cotizaciones pueden estar asociadas a una obra.
-- ============================================================================
create table public.works (
    id          uuid primary key default gen_random_uuid(),
    user_id     uuid not null references auth.users(id) on delete cascade,
    client_id   uuid references public.clients(id) on delete set null,
    name        text not null,
    address     text not null,
    latitude    numeric(10, 8),                  -- Latitud GPS (-90 a 90)
    longitude   numeric(11, 8),                  -- Longitud GPS (-180 a 180)
    status      text default 'active',           -- 'active', 'completed', 'archived', 'on_hold'
    start_date  date,                            -- Fecha de inicio del proyecto
    end_date    date,                            -- Fecha de término del proyecto
    description text,
    created_at  timestamptz default now(),
    updated_at  timestamptz default now()
);

comment on table public.works is 'Obras o proyectos con ubicación geográfica';
comment on column public.works.latitude is 'Latitud GPS de la obra para geolocalización';
comment on column public.works.longitude is 'Longitud GPS de la obra para geolocalización';

-- ============================================================================
-- CATEGORÍAS DE PRODUCTOS
-- ============================================================================
-- Nueva tabla (no existía en Firestore). Permite organizar el catálogo.
-- ============================================================================
create table public.product_categories (
    id          uuid primary key default gen_random_uuid(),
    user_id     uuid not null references auth.users(id) on delete cascade,
    name        text not null,
    created_at  timestamptz default now(),
    updated_at  timestamptz default now()
);

comment on table public.product_categories is 'Categorías para agrupar productos del catálogo';

-- ============================================================================
-- PRODUCTOS
-- ============================================================================
create table public.products (
    id              uuid primary key default gen_random_uuid(),
    user_id         uuid not null references auth.users(id) on delete cascade,
    category_id     uuid references public.product_categories(id) on delete set null,
    code            text,
    description     text not null,
    unit_of_measure text not null,
    price_with_vat  numeric(12,2) not null,
    net_price       numeric(12,2) generated always as (round(price_with_vat / 1.19, 2)) stored,
    image_url       text,                       -- URL de imagen del producto en Supabase Storage
    created_at      timestamptz default now(),
    updated_at      timestamptz default now()
);

comment on table public.products is 'Catálogo de productos/servicios del usuario';
comment on column public.products.net_price is 'Calculado automáticamente como price_with_vat / 1.19';

-- ============================================================================
-- COTIZACIONES
-- ============================================================================
-- Almacena el encabezado de cada cotización. Los ítems están en tablas hijas.
-- Se agrega status para trazabilidad del ciclo de vida (nuevo feature).
-- ============================================================================
create type quote_status as enum ('draft', 'sent', 'accepted', 'rejected', 'expired');

create table public.quotes (
    id                  uuid primary key default gen_random_uuid(),
    user_id             uuid not null references auth.users(id) on delete cascade,
    folio               integer not null,
    work_id             uuid,                    -- Vinculación opcional a obra/proyecto (FK agregada tras crear works)
    client_id           uuid not null references public.clients(id) on delete restrict,
    client_name_snapshot text not null,          -- Denormalizado: nombre del cliente al momento de crear la cotización
    date                date not null default current_date,
    valid_until         date,                    -- Fecha de expiración de la cotización (nuevo)
    status              quote_status default 'draft',
    payment_conditions  text,
    notes               text,
    signature_storage_path text,                -- Ruta interna en bucket signatures
    signature_public_url   text,                -- URL firmada de la firma en Storage
    signed_at           timestamptz,
    sent_at             timestamptz,            -- Fecha/hora en que se envió la cotización
    sent_via            text,                   -- 'email', 'whatsapp', 'link'
    is_invoiced         boolean default false,  -- Si ya fue facturada
    -- invoice_id se agrega después de crear billing_documents (FK diferida)
    global_discount_percent numeric(5,2) default 0 check (global_discount_percent >= 0 and global_discount_percent <= 100),
    created_at          timestamptz default now(),
    updated_at          timestamptz default now(),
    constraint unique_user_folio unique (user_id, folio)
);

comment on table public.quotes is 'Encabezado de cotizaciones comerciales';
comment on column public.quotes.client_name_snapshot is 'Denormalizado para mostrar en listados sin JOIN';
comment on column public.quotes.valid_until is 'Fecha límite de validez de la cotización';
comment on column public.quotes.global_discount_percent is 'Descuento global aplicado sobre el subtotal';

-- ============================================================================
-- SECCIONES DE COTIZACIÓN (Partidas)
-- ============================================================================
create table public.quote_sections (
    id          uuid primary key default gen_random_uuid(),
    quote_id    uuid not null references public.quotes(id) on delete cascade,
    name        text not null,
    sort_order  integer not null default 0,
    created_at  timestamptz default now()
);

comment on table public.quote_sections is 'Partidas principales de una cotización por zonas';

-- ============================================================================
-- SUBSECCIONES DE COTIZACIÓN (Subpartidas)
-- ============================================================================
create table public.quote_subsections (
    id          uuid primary key default gen_random_uuid(),
    section_id  uuid not null references public.quote_sections(id) on delete cascade,
    name        text not null,
    sort_order  integer not null default 0,
    created_at  timestamptz default now()
);

comment on table public.quote_subsections is 'Subpartidas anidadas dentro de una partida';

-- ============================================================================
-- ÍTEMS DE COTIZACIÓN
-- ============================================================================
-- Puede pertenecer directamente a una sección (subsection_id IS NULL)
-- o a una subsección (subsection_id IS NOT NULL).
-- ============================================================================
create table public.quote_items (
    id              uuid primary key default gen_random_uuid(),
    quote_id        uuid not null references public.quotes(id) on delete cascade,
    section_id      uuid not null references public.quote_sections(id) on delete cascade,
    subsection_id   uuid references public.quote_subsections(id) on delete cascade,
    product_id      uuid references public.products(id) on delete set null,
    description     text not null,
    unit_of_measure text not null,
    quantity        numeric(12,2) not null default 1,
    unit_price      numeric(12,2) not null,
    discount_percent numeric(5,2) default 0 check (discount_percent >= 0 and discount_percent <= 100),
    sort_order      integer not null default 0,
    created_at      timestamptz default now()
);

comment on table public.quote_items is 'Líneas de ítem dentro de una cotización';
comment on column public.quote_items.product_id is 'Referencia opcional al catálogo; NULL si es ítem manual';
comment on column public.quote_items.discount_percent is 'Descuento por línea (nuevo feature)';

-- ============================================================================
-- CONTADORES DE FOLIOS
-- ============================================================================
-- Reemplaza los documentos counters/{quotes,invoices,receipts} de Firestore.
-- PostgreSQL maneja la atomicidad con transacciones nativas.
-- ============================================================================
create table public.folio_counters (
    user_id     uuid not null references auth.users(id) on delete cascade,
    doc_type    text not null check (doc_type in ('quotes', 'invoices', 'receipts')),
    last_number integer not null default 0,
    primary key (user_id, doc_type)
);

comment on table public.folio_counters is 'Contadores atómicos para folios de cotizaciones, facturas y boletas';

-- ============================================================================
-- DOCUMENTOS DE FACTURACIÓN (Facturas y Boletas)
-- ============================================================================
create type billing_type as enum ('invoice', 'receipt');
create type billing_status as enum ('active', 'cancelled');

create table public.billing_documents (
    id              uuid primary key default gen_random_uuid(),
    user_id         uuid not null references auth.users(id) on delete cascade,
    folio           integer not null,
    type            billing_type not null,
    status          billing_status not null default 'active',
    date            date not null default current_date,
    quote_id        uuid references public.quotes(id) on delete set null,
    emitter_data    jsonb not null,              -- Snapshot del perfil de empresa en el momento de emitir
    receiver_data   jsonb not null,              -- Snapshot del cliente en el momento de emitir
    items           jsonb not null,              -- Array de ítems con descripción, cantidad, precio, total
    net_amount      numeric(12,2) not null,
    iva_amount      numeric(12,2) not null,
    total_amount    numeric(12,2) not null,
    ted_xml         text,                        -- Timbre Electrónico mock
    is_signed       boolean default false,
    signed_at       timestamptz,
    cancelled_at    timestamptz,                 -- Fecha de anulación
    cancel_reason   text,                        -- Motivo de anulación (SII requiere motivo)
    credit_note_id  uuid,                        -- Referencia a nota de crédito si fue anulada
    created_at      timestamptz default now(),
    constraint unique_user_billing_folio unique (user_id, type, folio)
);

comment on table public.billing_documents is 'Facturas (DTE 33) y Boletas (DTE 39) emitidas';
comment on column public.billing_documents.emitter_data is 'Denormalizado: evita JOIN y preserva estado histórico';
comment on column public.billing_documents.status is 'active = vigente, cancelled = anulada (solo con nota de crédito)';
comment on column public.billing_documents.cancel_reason is 'Motivo de anulación requerido por normativa SII';

-- Agregar columna invoice_id a quotes (diferida porque billing_documents no existía al crear quotes)
ALTER TABLE public.quotes ADD COLUMN invoice_id uuid;

-- FK diferida: quotes → billing_documents
ALTER TABLE public.quotes
    ADD CONSTRAINT fk_quotes_invoice
    FOREIGN KEY (invoice_id) REFERENCES public.billing_documents(id) ON DELETE SET NULL;

-- ============================================================================
-- NOTAS DE CRÉDITO
-- ============================================================================
-- Documento que anula o corrige una factura emitida. Vinculada obligatoriamente
-- al documento de facturación original.
-- ============================================================================
create table public.credit_notes (
    id              uuid primary key default gen_random_uuid(),
    user_id         uuid not null references auth.users(id) on delete cascade,
    folio           integer not null,
    original_document_id uuid not null references public.billing_documents(id) on delete restrict,
    date            date not null default current_date,
    emitter_data    jsonb not null,              -- Snapshot del emisor
    receiver_data   jsonb not null,              -- Snapshot del receptor
    items           jsonb not null,              -- Ítems que se anulan/corrigen
    net_amount      numeric(12,2) not null,
    iva_amount      numeric(12,2) not null,
    total_amount    numeric(12,2) not null,
    cancel_reason   text not null,               -- Motivo de la nota de crédito
    ted_xml         text,                        -- Timbre Electrónico mock
    created_at      timestamptz default now(),
    constraint unique_user_credit_note_folio unique (user_id, folio)
);

comment on table public.credit_notes is 'Notas de crédito que anulan o corrigen facturas/boletas';
comment on column public.credit_notes.cancel_reason is 'Motivo de la nota de crédito (ej: anulación por error)';

-- FK: billing_documents → credit_notes (un documento puede tener una nota de crédito)
ALTER TABLE public.billing_documents
    ADD CONSTRAINT fk_billing_credit_note
    FOREIGN KEY (credit_note_id) REFERENCES public.credit_notes(id) ON DELETE SET NULL;

-- ============================================================================
-- BITÁCORA DE MANTENCIONES
-- ============================================================================
-- Registro de mantenciones realizadas en una obra. Incluye geostamp del
-- momento de la visita (no necesariamente igual a la ubicación de la obra)
-- y fotos adjuntas.
-- ============================================================================
create table public.maintenance_logs (
    id                  uuid primary key default gen_random_uuid(),
    user_id             uuid not null references auth.users(id) on delete cascade,
    work_id             uuid not null references public.works(id) on delete cascade,
    date                date not null default current_date,
    type                text default 'preventive',  -- 'preventive', 'corrective', 'emergency'
    status              text default 'completed',   -- 'scheduled', 'completed', 'cancelled'
    description         text not null,
    performed_by        text,                       -- Nombre del técnico o persona que realizó la mantención
    next_maintenance_date date,                     -- Fecha sugerida para la próxima mantención
    geostamp_lat        numeric(10, 8),             -- Latitud GPS donde se registró la visita
    geostamp_lng        numeric(11, 8),             -- Longitud GPS donde se registró la visita
    photos              jsonb default '[]'::jsonb,  -- Array de URLs en Supabase Storage [{url, caption, taken_at}]
    created_at          timestamptz default now(),
    updated_at          timestamptz default now()
);

comment on table public.maintenance_logs is 'Bitácora de mantenciones realizadas en obras';
comment on column public.maintenance_logs.geostamp_lat is 'Latitud GPS capturada en el momento del registro (geostamp)';
comment on column public.maintenance_logs.geostamp_lng is 'Longitud GPS capturada en el momento del registro (geostamp)';
comment on column public.maintenance_logs.photos is 'Array JSON de fotos adjuntas con URL, descripción y fecha';

-- ============================================================================
-- PLANTILLAS DE COTIZACIÓN
-- ============================================================================
-- Estructuras reutilizables de cotizaciones con sections/subsections/items.
-- Solo usuarios con plan Pro/Enterprise pueden crear y usar plantillas.
-- ============================================================================
create table public.quote_templates (
    id          uuid primary key default gen_random_uuid(),
    user_id     uuid not null references auth.users(id) on delete cascade,
    name        text not null,
    description text,
    sections    jsonb not null,                   -- Estructura de sections/subsections/items
    is_default  boolean default false,
    created_at  timestamptz default now(),
    updated_at  timestamptz default now()
);

comment on table public.quote_templates is 'Plantillas reutilizables de cotizaciones';

-- ============================================================================
-- HISTORIAL DE ESTADOS DE COTIZACIÓN
-- ============================================================================
-- Registra cada cambio de estado para trazabilidad completa del ciclo de vida.
-- ============================================================================
create table public.quote_status_logs (
    id          uuid primary key default gen_random_uuid(),
    quote_id    uuid not null references public.quotes(id) on delete cascade,
    from_status quote_status,
    to_status   quote_status not null,
    changed_by  text,                           -- Nombre del usuario o "system"
    changed_at  timestamptz default now()
);

comment on table public.quote_status_logs is 'Historial de cambios de estado de cotizaciones';

-- ============================================================================
-- NOTIFICACIONES
-- ============================================================================
-- Alertas internas para el usuario: firma recibida, mantención próxima, etc.
-- ============================================================================
create table public.notifications (
    id          uuid primary key default gen_random_uuid(),
    user_id     uuid not null references auth.users(id) on delete cascade,
    title       text not null,
    body        text not null,
    type        text not null,                  -- 'quote_signed', 'maintenance_due', 'plan_limit'
    entity_id   uuid,                           -- ID de la entidad relacionada (quote, work, etc.)
    is_read     boolean default false,
    created_at  timestamptz default now()
);

comment on table public.notifications is 'Notificaciones internas del usuario';

-- ============================================================================
-- LINKS COMPARTIBLES DE COTIZACIÓN
-- ============================================================================
-- Permite que clientes vean cotizaciones sin autenticarse mediante token único.
-- ============================================================================
create table public.quote_share_links (
    id          uuid primary key default gen_random_uuid(),
    quote_id    uuid not null references public.quotes(id) on delete cascade,
    token       text not null unique,
    expires_at  timestamptz,
    view_count  integer default 0,
    created_at  timestamptz default now()
);

comment on table public.quote_share_links is 'Links compartibles para acceso público a cotizaciones';

-- ============================================================================
-- ADJUNTOS DE COTIZACIÓN
-- ============================================================================
-- Fotos, planos o documentos adjuntos a una cotización específica.
-- Los archivos físicos van al bucket `quote_attachments` de Supabase Storage.
-- ============================================================================
create table public.quote_attachments (
    id          uuid primary key default gen_random_uuid(),
    user_id     uuid not null references auth.users(id) on delete cascade,
    quote_id    uuid not null references public.quotes(id) on delete cascade,
    file_name   text not null,
    file_type   text,                           -- image/jpeg, application/pdf, etc.
    file_size   integer,                        -- bytes
    storage_path text not null,                 -- Ruta dentro del bucket: {user_id}/{quote_id}/{file_name}
    public_url  text not null,                  -- URL firmada o pública de Supabase Storage
    uploaded_at timestamptz default now()
);

comment on table public.quote_attachments is 'Metadata de archivos adjuntos a cotizaciones';
comment on column public.quote_attachments.storage_path is 'Ruta interna del bucket: {user_id}/{quote_id}/{file_name}';

-- ============================================================================
-- OPERACIONES PENDIENTES (Offline Sync)
-- ============================================================================
-- Reemplaza la cola de operaciones de Hive para sincronización offline.
-- Solo necesaria si mantenemos el patrón offline-first con Supabase.
-- ============================================================================
create type pending_op_type as enum ('insert', 'update', 'delete');
create type pending_entity as enum ('profile', 'client', 'product', 'quote', 'billing');

create table public.pending_operations (
    id          uuid primary key default gen_random_uuid(),
    user_id     uuid not null references auth.users(id) on delete cascade,
    entity      pending_entity not null,
    entity_id   text not null,                   -- UUID de la entidad afectada
    operation   pending_op_type not null,
    payload     jsonb,                           -- Datos serializados para upsert
    created_at  timestamptz default now(),
    retry_count integer default 0,
    last_error  text
);

comment on table public.pending_operations is 'Cola de operaciones pendientes para sincronización offline';

-- ----------------------------------------------------------------------------
-- 3. ÍNDICES
-- ----------------------------------------------------------------------------

-- FK diferida: quotes → works (works se crea después que quotes en el script)
ALTER TABLE public.quotes
    ADD CONSTRAINT fk_quotes_work
    FOREIGN KEY (work_id) REFERENCES public.works(id) ON DELETE SET NULL;

-- Listados y búsquedas
CREATE INDEX idx_quotes_user_date ON public.quotes(user_id, date DESC);
CREATE INDEX idx_quotes_user_status ON public.quotes(user_id, status);
CREATE INDEX idx_quotes_user_client ON public.quotes(user_id, client_id);
CREATE INDEX idx_quotes_folio ON public.quotes(user_id, folio);

CREATE INDEX idx_clients_user_name ON public.clients(user_id, name);
CREATE INDEX idx_products_user_description ON public.products(user_id, description);

-- Jerarquía de cotización
CREATE INDEX idx_quote_sections_quote ON public.quote_sections(quote_id, sort_order);
CREATE INDEX idx_quote_subsections_section ON public.quote_subsections(section_id, sort_order);
CREATE INDEX idx_quote_items_quote ON public.quote_items(quote_id, section_id, sort_order);

-- Facturación
CREATE INDEX idx_billing_user_type ON public.billing_documents(user_id, type, date DESC);
CREATE INDEX idx_billing_quote ON public.billing_documents(quote_id);
CREATE INDEX idx_billing_status ON public.billing_documents(user_id, status, date DESC);

-- Notas de crédito
CREATE INDEX idx_credit_notes_user ON public.credit_notes(user_id, date DESC);
CREATE INDEX idx_credit_notes_original ON public.credit_notes(original_document_id);

-- Obras y geolocalización
CREATE INDEX idx_works_user_name ON public.works(user_id, name);
CREATE INDEX idx_works_user_client ON public.works(user_id, client_id);
CREATE INDEX idx_works_location ON public.works(latitude, longitude);

-- Bitácora de mantenciones
CREATE INDEX idx_maintenance_work_date ON public.maintenance_logs(work_id, date DESC);
CREATE INDEX idx_maintenance_user_date ON public.maintenance_logs(user_id, date DESC);
CREATE INDEX idx_maintenance_next ON public.maintenance_logs(next_maintenance_date);

-- Plantillas de cotización
CREATE INDEX idx_templates_user ON public.quote_templates(user_id, name);

-- Historial de estados
CREATE INDEX idx_status_logs_quote ON public.quote_status_logs(quote_id, changed_at DESC);

-- Notificaciones
CREATE INDEX idx_notifications_user_read ON public.notifications(user_id, is_read, created_at DESC);

-- Links compartibles
CREATE INDEX idx_share_links_token ON public.quote_share_links(token);
CREATE INDEX idx_share_links_quote ON public.quote_share_links(quote_id);

-- Adjuntos de cotización
CREATE INDEX idx_attachments_quote ON public.quote_attachments(quote_id, uploaded_at);

-- ----------------------------------------------------------------------------
-- 4. FUNCIONES AUXILIARES
-- ----------------------------------------------------------------------------

-- Función para actualizar updated_at automáticamente
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Triggers para updated_at
CREATE TRIGGER trg_profiles_updated_at BEFORE UPDATE ON public.profiles
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER trg_clients_updated_at BEFORE UPDATE ON public.clients
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER trg_products_updated_at BEFORE UPDATE ON public.products
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER trg_quotes_updated_at BEFORE UPDATE ON public.quotes
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER trg_product_categories_updated_at BEFORE UPDATE ON public.product_categories
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER trg_works_updated_at BEFORE UPDATE ON public.works
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER trg_maintenance_logs_updated_at BEFORE UPDATE ON public.maintenance_logs
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER trg_quote_templates_updated_at BEFORE UPDATE ON public.quote_templates
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

-- Función para obtener el siguiente folio atómicamente (reemplaza Firestore transaction)
CREATE OR REPLACE FUNCTION public.get_next_folio(p_user_id uuid, p_doc_type text)
RETURNS integer AS $$
DECLARE
    next_val integer;
BEGIN
    INSERT INTO public.folio_counters (user_id, doc_type, last_number)
    VALUES (p_user_id, p_doc_type, 1)
    ON CONFLICT (user_id, doc_type)
    DO UPDATE SET last_number = public.folio_counters.last_number + 1
    RETURNING public.folio_counters.last_number INTO next_val;

    RETURN next_val;
END;
$$ LANGUAGE plpgsql;

-- Función para calcular totales de una cotización (útil para validaciones o vistas)
CREATE OR REPLACE FUNCTION public.get_quote_totals(p_quote_id uuid)
RETURNS TABLE(subtotal numeric, iva numeric, total numeric) AS $$
BEGIN
    RETURN QUERY
    WITH line_totals AS (
        SELECT
            qi.quantity * qi.unit_price * (1 - qi.discount_percent / 100) AS line_total
        FROM public.quote_items qi
        WHERE qi.quote_id = p_quote_id
    )
    SELECT
        coalesce(sum(lt.line_total), 0)::numeric(12,2) AS subtotal,
        round(coalesce(sum(lt.line_total), 0) * 0.19, 2)::numeric(12,2) AS iva,
        round(coalesce(sum(lt.line_total), 0) * 1.19, 2)::numeric(12,2) AS total
    FROM line_totals lt;
END;
$$ LANGUAGE plpgsql;

-- Función para verificar si un usuario tiene acceso a una feature según su plan
-- Devuelve true si el plan está activo (no vencido) y la feature está habilitada
CREATE OR REPLACE FUNCTION public.has_feature_access(p_user_id uuid, p_feature feature_code)
RETURNS boolean AS $$
DECLARE
    user_plan plan_tier;
    plan_expiry timestamptz;
BEGIN
    SELECT plan, plan_expires_at
    INTO user_plan, plan_expiry
    FROM public.profiles
    WHERE user_id = p_user_id;

    -- Si el plan venció, tratar como free
    IF plan_expiry IS NOT NULL AND plan_expiry < now() THEN
        user_plan := 'free';
    END IF;

    RETURN EXISTS (
        SELECT 1 FROM public.plan_features
        WHERE plan = user_plan AND feature = p_feature AND enabled = true
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Función para verificar si un usuario puede crear más cotizaciones este mes
CREATE OR REPLACE FUNCTION public.can_create_quote(p_user_id uuid)
RETURNS boolean AS $$
DECLARE
    current_used integer;
    current_limit integer;
BEGIN
    SELECT quotes_used_this_month, quotes_limit
    INTO current_used, current_limit
    FROM public.profiles
    WHERE user_id = p_user_id;

    RETURN current_used < current_limit;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Función para incrementar el contador de cotizaciones del mes
CREATE OR REPLACE FUNCTION public.increment_quote_counter(p_user_id uuid)
RETURNS void AS $$
BEGIN
    UPDATE public.profiles
    SET quotes_used_this_month = quotes_used_this_month + 1
    WHERE user_id = p_user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Función para resetear contadores mensuales (ejecutar con cron o edge function)
CREATE OR REPLACE FUNCTION public.reset_monthly_counters()
RETURNS void AS $$
BEGIN
    UPDATE public.profiles
    SET quotes_used_this_month = 0;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Función para verificar límite de clientes antes de insertar
CREATE OR REPLACE FUNCTION public.check_client_limit()
RETURNS TRIGGER AS $$
DECLARE
    current_count integer;
    max_limit integer;
BEGIN
    SELECT clients_limit INTO max_limit
    FROM public.profiles
    WHERE user_id = NEW.user_id;

    SELECT COUNT(*) INTO current_count
    FROM public.clients
    WHERE user_id = NEW.user_id;

    IF current_count >= max_limit THEN
        RAISE EXCEPTION 'Límite de clientes alcanzado para el plan actual';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER trg_check_client_limit
    BEFORE INSERT ON public.clients
    FOR EACH ROW EXECUTE FUNCTION public.check_client_limit();

-- Función para verificar límite de productos antes de insertar
CREATE OR REPLACE FUNCTION public.check_product_limit()
RETURNS TRIGGER AS $$
DECLARE
    current_count integer;
    max_limit integer;
BEGIN
    SELECT products_limit INTO max_limit
    FROM public.profiles
    WHERE user_id = NEW.user_id;

    SELECT COUNT(*) INTO current_count
    FROM public.products
    WHERE user_id = NEW.user_id;

    IF current_count >= max_limit THEN
        RAISE EXCEPTION 'Límite de productos alcanzado para el plan actual';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER trg_check_product_limit
    BEFORE INSERT ON public.products
    FOR EACH ROW EXECUTE FUNCTION public.check_product_limit();

-- Función para verificar límite de obras antes de insertar
CREATE OR REPLACE FUNCTION public.check_work_limit()
RETURNS TRIGGER AS $$
DECLARE
    current_count integer;
    max_limit integer;
BEGIN
    SELECT works_limit INTO max_limit
    FROM public.profiles
    WHERE user_id = NEW.user_id;

    SELECT COUNT(*) INTO current_count
    FROM public.works
    WHERE user_id = NEW.user_id;

    IF current_count >= max_limit THEN
        RAISE EXCEPTION 'Límite de obras alcanzado para el plan actual';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER trg_check_work_limit
    BEFORE INSERT ON public.works
    FOR EACH ROW EXECUTE FUNCTION public.check_work_limit();

-- Función para verificar disponibilidad de RUT antes del registro
-- Se expone como RPC al cliente para validación previa
CREATE OR REPLACE FUNCTION public.is_rut_available(p_rut text)
RETURNS boolean AS $$
BEGIN
    RETURN NOT EXISTS (
        SELECT 1 FROM public.profiles WHERE profiles.rut = p_rut
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Función para eliminar usuario huérfano (sin perfil) por RUT duplicado
-- Útil para limpieza si el registro falla después de crear auth.user
CREATE OR REPLACE FUNCTION public.delete_orphan_user_by_email(p_email text)
RETURNS void AS $$
DECLARE
    target_user_id uuid;
BEGIN
    SELECT id INTO target_user_id
    FROM auth.users
    WHERE email = p_email
      AND NOT EXISTS (
          SELECT 1 FROM public.profiles WHERE profiles.user_id = auth.users.id
      );

    IF target_user_id IS NOT NULL THEN
        DELETE FROM auth.users WHERE id = target_user_id;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Función para prevenir facturar una cotización que ya fue facturada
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

CREATE TRIGGER trg_prevent_duplicate_billing
    BEFORE INSERT OR UPDATE ON public.billing_documents
    FOR EACH ROW EXECUTE FUNCTION public.prevent_duplicate_billing();

-- ----------------------------------------------------------------------------
-- 5. ROW LEVEL SECURITY (RLS)
-- ----------------------------------------------------------------------------

-- Habilitar RLS en todas las tablas
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.clients ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.works ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.product_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.quotes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.quote_sections ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.quote_subsections ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.quote_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.folio_counters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.credit_notes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pending_operations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.maintenance_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.quote_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.quote_status_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.quote_share_links ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.quote_attachments ENABLE ROW LEVEL SECURITY;

-- Política estándar: cada usuario solo ve sus propios datos
CREATE POLICY "Users can only access their own profiles"
    ON public.profiles FOR ALL
    USING (auth.uid() = user_id);

CREATE POLICY "Users can only access their own clients"
    ON public.clients FOR ALL
    USING (auth.uid() = user_id);

CREATE POLICY "Users can only access their own product categories"
    ON public.product_categories FOR ALL
    USING (auth.uid() = user_id);

CREATE POLICY "Users can only access their own products"
    ON public.products FOR ALL
    USING (auth.uid() = user_id);

CREATE POLICY "Users can only access their own quotes"
    ON public.quotes FOR ALL
    USING (auth.uid() = user_id);

CREATE POLICY "Users can access sections of their quotes"
    ON public.quote_sections FOR ALL
    USING (EXISTS (
        SELECT 1 FROM public.quotes q WHERE q.id = quote_sections.quote_id AND q.user_id = auth.uid()
    ));

CREATE POLICY "Users can access subsections of their quotes"
    ON public.quote_subsections FOR ALL
    USING (EXISTS (
        SELECT 1 FROM public.quote_sections qs
        JOIN public.quotes q ON q.id = qs.quote_id
        WHERE qs.id = quote_subsections.section_id AND q.user_id = auth.uid()
    ));

CREATE POLICY "Users can access items of their quotes"
    ON public.quote_items FOR ALL
    USING (EXISTS (
        SELECT 1 FROM public.quotes q WHERE q.id = quote_items.quote_id AND q.user_id = auth.uid()
    ));

CREATE POLICY "Users can only access their own folio counters"
    ON public.folio_counters FOR ALL
    USING (auth.uid() = user_id);

CREATE POLICY "Users can only access their own billing documents"
    ON public.billing_documents FOR ALL
    USING (auth.uid() = user_id);

CREATE POLICY "Users can only access their own credit notes"
    ON public.credit_notes FOR ALL
    USING (auth.uid() = user_id);

CREATE POLICY "Users can only access their own pending operations"
    ON public.pending_operations FOR ALL
    USING (auth.uid() = user_id);

CREATE POLICY "Users can only access their own works"
    ON public.works FOR ALL
    USING (auth.uid() = user_id);

CREATE POLICY "Users can access maintenance logs of their works"
    ON public.maintenance_logs FOR ALL
    USING (EXISTS (
        SELECT 1 FROM public.works w WHERE w.id = maintenance_logs.work_id AND w.user_id = auth.uid()
    ));

CREATE POLICY "Users can only access their own quote templates"
    ON public.quote_templates FOR ALL
    USING (auth.uid() = user_id);

CREATE POLICY "Users can access status logs of their quotes"
    ON public.quote_status_logs FOR ALL
    USING (EXISTS (
        SELECT 1 FROM public.quotes q WHERE q.id = quote_status_logs.quote_id AND q.user_id = auth.uid()
    ));

CREATE POLICY "Users can only access their own notifications"
    ON public.notifications FOR ALL
    USING (auth.uid() = user_id);

CREATE POLICY "Users can access share links of their quotes"
    ON public.quote_share_links FOR ALL
    USING (EXISTS (
        SELECT 1 FROM public.quotes q WHERE q.id = quote_share_links.quote_id AND q.user_id = auth.uid()
    ));

CREATE POLICY "Users can access attachments of their quotes"
    ON public.quote_attachments FOR ALL
    USING (EXISTS (
        SELECT 1 FROM public.quotes q WHERE q.id = quote_attachments.quote_id AND q.user_id = auth.uid()
    ));

-- ============================================================================
-- 6. BUCKETS DE SUPABASE STORAGE
-- ============================================================================
-- Los buckets se crean desde la UI de Supabase o via SQL (requiere rol de servicio).
--
-- BUCKETS:
--   create bucket logos              with public = false;
--   create bucket signatures         with public = false;
--   create bucket quote_attachments  with public = false;
--   create bucket maintenance_photos with public = false;
--
-- RUTAS DE ARCHIVOS:
--   logos/{user_id}/logo_{timestamp}.png
--   signatures/{user_id}/{quote_id}/signature_{timestamp}.png
--   quote_attachments/{user_id}/{quote_id}/{filename}
--   maintenance_photos/{user_id}/{maintenance_log_id}/{timestamp}.jpg
--
-- POLÍTICAS DE STORAGE (ejecutar en consola SQL de Supabase):
--
--   -- Logos
--   create policy "Users can upload their own logo"
--     on storage.objects for insert
--     with check (bucket_id = 'logos' and auth.uid()::text = (storage.foldername(name))[1]);
--   create policy "Users can read their own logo"
--     on storage.objects for select
--     using (bucket_id = 'logos' and auth.uid()::text = (storage.foldername(name))[1]);
--   create policy "Users can update their own logo"
--     on storage.objects for update
--     using (bucket_id = 'logos' and auth.uid()::text = (storage.foldername(name))[1]);
--   create policy "Users can delete their own logo"
--     on storage.objects for delete
--     using (bucket_id = 'logos' and auth.uid()::text = (storage.foldername(name))[1]);
--
--   -- Firmas
--   create policy "Users can upload signatures"
--     on storage.objects for insert
--     with check (bucket_id = 'signatures' and auth.uid()::text = (storage.foldername(name))[1]);
--   create policy "Users can read signatures"
--     on storage.objects for select
--     using (bucket_id = 'signatures' and auth.uid()::text = (storage.foldername(name))[1]);
--   create policy "Users can delete signatures"
--     on storage.objects for delete
--     using (bucket_id = 'signatures' and auth.uid()::text = (storage.foldername(name))[1]);
--
--   -- Adjuntos de cotización
--   create policy "Users can upload quote attachments"
--     on storage.objects for insert
--     with check (bucket_id = 'quote_attachments' and auth.uid()::text = (storage.foldername(name))[1]);
--   create policy "Users can read quote attachments"
--     on storage.objects for select
--     using (bucket_id = 'quote_attachments' and auth.uid()::text = (storage.foldername(name))[1]);
--   create policy "Users can delete quote attachments"
--     on storage.objects for delete
--     using (bucket_id = 'quote_attachments' and auth.uid()::text = (storage.foldername(name))[1]);
--
--   -- Fotos de mantención
--   create policy "Users can upload maintenance photos"
--     on storage.objects for insert
--     with check (bucket_id = 'maintenance_photos' and auth.uid()::text = (storage.foldername(name))[1]);
--   create policy "Users can read maintenance photos"
--     on storage.objects for select
--     using (bucket_id = 'maintenance_photos' and auth.uid()::text = (storage.foldername(name))[1]);
--   create policy "Users can delete maintenance photos"
--     on storage.objects for delete
--     using (bucket_id = 'maintenance_photos' and auth.uid()::text = (storage.foldername(name))[1]);
-- ----------------------------------------------------------------------------

-- ============================================================================
-- 7. SEEDS: FEATURES POR PLAN (Modelo Freemium)
-- ============================================================================
-- Estos inserts se ejecutan una sola vez al crear la base de datos.
-- Definen qué funcionalidades tiene cada plan de suscripción.
-- ============================================================================

-- PLAN FREE
INSERT INTO public.plan_features (plan, feature, enabled) VALUES
('free', 'signature', true),
('free', 'custom_pdf', false),
('free', 'zone_quotes', false),
('free', 'discounts', false),
('free', 'quote_attachments', false),
('free', 'billing', false),
('free', 'works', false),
('free', 'maintenance_logs', false),
('free', 'excel_export', false),
('free', 'quote_templates', false),
('free', 'advanced_analytics', false),
('free', 'multiple_profiles', false),
('free', 'api_access', false),
('free', 'priority_support', false);

-- PLAN PRO
INSERT INTO public.plan_features (plan, feature, enabled) VALUES
('pro', 'signature', true),
('pro', 'custom_pdf', true),
('pro', 'zone_quotes', true),
('pro', 'discounts', true),
('pro', 'quote_attachments', true),
('pro', 'billing', true),
('pro', 'works', true),
('pro', 'maintenance_logs', true),
('pro', 'excel_export', true),
('pro', 'quote_templates', true),
('pro', 'advanced_analytics', false),
('pro', 'multiple_profiles', false),
('pro', 'api_access', false),
('pro', 'priority_support', true);

-- PLAN ENTERPRISE
INSERT INTO public.plan_features (plan, feature, enabled) VALUES
('enterprise', 'signature', true),
('enterprise', 'custom_pdf', true),
('enterprise', 'zone_quotes', true),
('enterprise', 'discounts', true),
('enterprise', 'quote_attachments', true),
('enterprise', 'billing', true),
('enterprise', 'works', true),
('enterprise', 'maintenance_logs', true),
('enterprise', 'excel_export', true),
('enterprise', 'quote_templates', true),
('enterprise', 'advanced_analytics', true),
('enterprise', 'multiple_profiles', true),
('enterprise', 'api_access', true),
('enterprise', 'priority_support', true);
