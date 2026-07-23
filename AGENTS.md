# AGENTS.md — Cotizapp

## Project Overview
Flutter app for creating, managing, and exporting commercial quotes (cotizaciones) as professional PDFs. Targets Android, iOS, Web, and Desktop (Windows/macOS/Linux).

**Backend:** Supabase (PostgreSQL + Auth + Storage)
**Supabase project ID:** `mcdkqvpmxixpunsneesg`
**Supabase URL:** `https://mcdkqvpmxixpunsneesg.supabase.co`

## Key Commands
```bash
flutter analyze          # Lint + static analysis (no custom rules beyond flutter_lints)
flutter test             # Run tests (53 tests: unitarios + widget)
flutter run              # Run on connected device/emulator
flutter run -d chrome    # Run on web
flutter run -d windows   # Run on Windows desktop
flutter pub get          # Install dependencies
```

No CI, no pre-commit hooks, no Makefile. Verification order: `flutter analyze` → `flutter test`.

## Architecture

### Entry point
- `lib/main.dart` — initializes Supabase, Hive (para tema), AppLockService, formato de fechas `es_CL`

### Directory structure
```
lib/
  main.dart                    # App entry
  src/
    models/                    # Data classes: Client, Product, Quote, QuoteItem, QuoteSection, QuoteSubsection, CompanyProfile, BillingDocument, CreditNote
    screens/                   # All UI pages
    services/                  # Business logic: auth, supabase_database, pdf, billing, image, lock, secure_storage
    navigation/                # GoRouter setup + ScaffoldWithNavBar
    theme/                     # AppTheme (AppColors, buildAppTheme) + ThemeProvider
    widgets/                   # Reusable UI components
    utils/                     # Validators, Formatters
```

### Data flow pattern
- **SupabaseDatabaseService** is the single gateway to Supabase (PostgreSQL). All screens use it directly (no BLoC/Riverpod/Provider).
- **LocalCacheService** (Hive) exists but is dead code (legacy from Firestore migration). Not used with Supabase.
- **syncPending()** is a no-op placeholder for compatibility.

### Supabase structure
```
profiles                 # CompanyProfile (per user_id)
clients                  # Client (per user_id)
products                 # Product (per user_id)
quotes                   # Quote (per user_id)
quote_sections           # QuoteSection (per quote_id)
quote_subsections        # QuoteSubsection (per section_id)
quote_items              # QuoteItem (per quote_id/section_id/subsection_id)
billing_documents        # BillingDocument (facturas/boletas, per user_id)
credit_notes             # CreditNote (per user_id)
quote_templates          # QuoteTemplate (per user_id)
quote_share_links        # Share links (per quote_id)
notifications            # Notifications (per user_id)
maintenance_logs         # Maintenance logs (per work_id)
works                    # Work/Project (per user_id)
counters                 # Folio counters (per user_id/doc_type)
```

## Important Conventions & Quirks

### Quote model — two modes
- **Simple mode** (`QuoteFormScreen`): flat list of items wrapped in a single "General" section
- **Zone/Partidas mode** (`ZoneQuoteFormScreen`): hierarchical sections + subsections for complex project quotes
- Conversion between modes available via toolbar buttons in both screens
- PDF service auto-detects mode and renders different table layouts

### IVA (tax) is hardcoded at 19% (Chile)
- `Quote.tax` getter: `subtotal * 0.19`
- Net price from VAT price: `priceWithVat / 1.19`
- Do not change this without confirming with the user

### Folio generation
- Uses Supabase RPC `get_next_folio` for atomicity
- Desktop fallback: max local folio + 1

### Desktop vs Mobile behavior
- Google Sign-In on desktop uses manual OAuth2 flow with local HTTP server (`auth_service.dart:110-201`)
- **Desktop client ID/secret are hardcoded** in `auth_service.dart:47-48` — these are secrets, do not commit new ones

### Signature flow
- `SignatureScreen` lets client draw signature → uploads to Supabase Storage → saves `signatureStoragePath` + `signaturePublicUrl` + `signedAt` on Quote
- PDF renders signature image if `signaturePublicUrl` is present

### Billing (Facturación Electrónica)
- `BillingService` generates Factura (DTE 33) and Boleta (DTE 39) documents
- TED (Timbre Electrónico) XML generation with official visual format
- `BillingPdfService` generates official-format PDF with red border, PDF417 barcode

### Security
- `AppLockService` locks app on background (paused state) if enabled
- PIN stored in `FlutterSecureStorage`
- `LockScreenOverlay` wraps app via `MaterialApp.router` builder

### Theme
- `AppColors` defined in `lib/src/theme/app_theme.dart` — use these, don't invent new colors
- `ModernBackground` widget wraps most screens for consistent gradient background

### Navigation
- GoRouter with `ShellRoute` for main tabs (Home, Quotes, Clients, Products, Profile)
- Standalone routes use `parentNavigatorKey: _rootNavigatorKey` to overlay the shell
- Routes with `/quotes/:id` expect `Quote` object passed via `extra`

## Code Conventions
- **All code comments must be written in Spanish**
- Comments should be clear and descriptive, explaining the "why" not just the "what"
- Doc comments (`///`) required on all public classes, methods, and properties
- Inline comments for non-obvious logic, business rules, or workarounds

## Testing
- 53 tests existentes: unitarios (models) + widget (screens)
- If adding tests, mock SupabaseDatabaseService rather than hitting real Supabase

## Known Issues / Backend Required
- **Google Auth Web**: requires a Google Cloud OAuth Web Client ID configured in Supabase Dashboard → Auth → Providers → Google
- **Password reset redirect**: requires Site URL configured in Supabase Dashboard → Auth → URL Configuration (currently redirects to localhost)

## Sensitive Data
- Google OAuth desktop client secret in `auth_service.dart`
- `google-services.json` in `android/app/`
- Do not log, commit, or expose these values
