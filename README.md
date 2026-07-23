# Cotizapp

Aplicación móvil y multiplataforma desarrollada en **Flutter** para la creación, gestión y exportación de cotizaciones comerciales en formato PDF profesional.

**Backend:** Supabase (PostgreSQL + Auth + Storage)  
**Frontend:** Flutter 3.x (Android, iOS, Web, Windows, macOS, Linux)

---

## ¿Qué es Cotizapp?

Es una app para **técnicos, mypymes y prestadores de servicios en terreno** (electricidad, refrigeración, construcción, mantenimiento) que necesitan generar cotizaciones profesionales de forma rápida, sin depender de Excel o software costoso.

Permite:
- Crear cotizaciones en modo simple o por partidas/zonas.
- Gestionar clientes, productos y obras/proyectos.
- Generar PDFs profesionales con logo, firma digital y totales.
- Generar facturación electrónica chilena (DTE 33/39).
- Registrar bitácoras de mantenimiento con fotos y geolocalización.
- Compartir cotizaciones por WhatsApp/Email.

---

## Estructura funcional

1. **Dashboard** — Resumen de actividad: cotizaciones, clientes, productos, métricas.
2. **Perfil de empresa** — Datos, logo, certificado digital.
3. **Clientes** — CRUD completo con validación de RUT chileno.
4. **Productos** — Catálogo con cálculo automático de precio neto desde precio con IVA 19%.
5. **Cotizaciones** — Modo simple (lista plana) o modo zonas/partidas (jerárquico).
6. **Obras/Proyectos** — Gestión de proyectos con geolocalización GPS.
7. **Bitácora de mantenimiento** — Registro de visitas técnicas con fotos y geostamp.
8. **PDF y firma digital** — Exportación profesional + canvas de firma del cliente.
9. **Facturación electrónica** — Factura (DTE 33) y Boleta (DTE 39) con formato oficial SII.
10. **Seguridad** — AppLock con PIN o biometría, bloqueo al salir de la app.

---

## Stack tecnológico

- **Flutter 3.x** — Framework UI multiplataforma.
- **Supabase** — Backend as a Service (PostgreSQL, Auth, Storage, Realtime).
- **GoRouter** — Navegación declarativa con ShellRoute.
- **pdf + printing** — Generación de PDFs profesionales.
- **geolocator + flutter_map** — Geolocalización y mapas.
- **share_plus** — Compartir PDF por WhatsApp/Email.
- **Hive** — Persistencia local de preferencias (tema, configuración).
- **flutter_secure_storage** — Almacenamiento seguro de PIN.

---

## Comandos clave

```bash
flutter analyze          # Lint + análisis estático
flutter test             # Ejecutar tests
flutter run              # Ejecutar en dispositivo/emulador
flutter run -d chrome    # Ejecutar en web
flutter run -d windows   # Ejecutar en Windows desktop
flutter pub get          # Instalar dependencias
```

---

## Arquitectura

```
lib/
  main.dart                    # Punto de entrada
  src/
    models/                    # Clases de datos
    screens/                   # Pantallas de UI
    services/                  # Lógica de negocio (SupabaseDatabaseService)
    navigation/                # GoRouter + ScaffoldWithNavBar
    theme/                     # AppTheme + ThemeProvider
    widgets/                   # Componentes reutilizables
    utils/                     # Validadores y formateadores
```

Patrón de acceso a datos: **Service Layer** — `SupabaseDatabaseService` es el gateway único a PostgreSQL. Las pantallas lo consumen directamente (sin BLoC/Riverpod/Provider).

---

## Convenciones de código

- Todos los comentarios en **español**.
- Doc comments (`///`) obligatorios en clases, métodos y propiedades públicas.
- `flutter analyze` limpio en todo momento.

---

*Proyecto de tesis académica — 2026.*
