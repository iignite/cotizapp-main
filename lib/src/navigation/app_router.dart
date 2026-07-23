import 'dart:async';
import 'package:cotizapp/src/models/billing_document.dart';
import 'package:cotizapp/src/models/client.dart';
import 'package:cotizapp/src/models/credit_note.dart';
import 'package:cotizapp/src/models/product.dart';
import 'package:cotizapp/src/models/quote.dart';
import 'package:cotizapp/src/models/maintenance_log.dart';
import 'package:cotizapp/src/models/work.dart';
import 'package:cotizapp/src/navigation/go_router_refresh_stream.dart';
import 'package:cotizapp/src/navigation/scaffold_with_nav_bar.dart';
import 'package:cotizapp/src/screens/client_detail_screen.dart';
import 'package:cotizapp/src/screens/client_form_screen.dart';
import 'package:cotizapp/src/screens/client_list_screen.dart';
import 'package:cotizapp/src/screens/forgot_password_screen.dart';
import 'package:cotizapp/src/screens/reset_password_screen.dart';
import 'package:cotizapp/src/screens/home_screen.dart';
import 'package:cotizapp/src/screens/login_screen.dart';
import 'package:cotizapp/src/screens/onboarding_screen.dart';
import 'package:cotizapp/src/screens/pdf_viewer_screen.dart';
import 'package:cotizapp/src/screens/product_form_screen.dart';
import 'package:cotizapp/src/screens/product_list_screen.dart';
import 'package:cotizapp/src/screens/profile_screen.dart';
import 'package:cotizapp/src/screens/quote_form_screen.dart';
import 'package:cotizapp/src/screens/quote_list_screen.dart';
import 'package:cotizapp/src/screens/register_screen.dart';
import 'package:cotizapp/src/screens/billing_list_screen.dart';
import 'package:cotizapp/src/screens/billing_document_detail_screen.dart';
import 'package:cotizapp/src/screens/credit_note_form_screen.dart';
import 'package:cotizapp/src/screens/credit_note_detail_screen.dart';
import 'package:cotizapp/src/screens/splash_screen.dart';
import 'package:cotizapp/src/screens/terms_of_service_screen.dart';
import 'package:cotizapp/src/screens/zone_quote_form_screen.dart';
import 'package:cotizapp/src/screens/signature_screen.dart';
import 'package:cotizapp/src/screens/work_list_screen.dart';
import 'package:cotizapp/src/screens/work_form_screen.dart';
import 'package:cotizapp/src/screens/work_detail_screen.dart';
import 'package:cotizapp/src/screens/maintenance_log_list_screen.dart';
import 'package:cotizapp/src/screens/maintenance_log_form_screen.dart';
import 'package:cotizapp/src/screens/maintenance_log_detail_screen.dart';
import 'package:cotizapp/src/screens/notification_list_screen.dart';
import 'package:cotizapp/src/screens/quote_template_list_screen.dart';
import 'package:cotizapp/src/screens/subscription_plans_screen.dart';
import 'package:cotizapp/src/screens/payment_form_screen.dart';
import 'package:cotizapp/src/screens/payment_checkout_screen.dart';
import 'package:cotizapp/src/screens/payment_success_screen.dart';
import 'package:cotizapp/src/screens/privacy_policy_screen.dart';
import 'package:cotizapp/src/screens/privacy_request_screen.dart';
import 'package:cotizapp/src/screens/plan_help_screen.dart';
import 'package:cotizapp/src/screens/contact_sales_screen.dart';
import 'package:cotizapp/src/screens/cancel_subscription_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Clave de navegador raíz para rutas independientes que se superponen al ShellRoute.
final _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Crea y retorna el enrutador principal de la aplicación usando GoRouter.
///
/// Escucha cambios en el estado de autenticación para redirigir entre
/// pantallas públicas (login, registro, recuperación) y privadas (app principal).
/// Usa [ShellRoute] para las 5 pestañas principales con barra de navegación inferior.
GoRouter createRouter(Stream<AuthState> authStateChanges) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/',
    refreshListenable: GoRouterRefreshStream(authStateChanges),
    redirect: (context, state) {
      final user = Supabase.instance.client.auth.currentUser;
      final bool loggedIn = user != null;
      final bool onLoginPage = state.matchedLocation == '/login';
      final bool onSplashPage = state.matchedLocation == '/';
      final bool onRegisterPage = state.matchedLocation == '/register';
      final bool onForgotPasswordPage = state.matchedLocation == '/forgot-password';
      final bool onPrivacyPolicyPage = state.matchedLocation == '/privacy-policy';
      final bool onTermsPage = state.matchedLocation == '/terms-of-service';

      // Si no esta logueado y esta en splash, ir directamente a login
      if (!loggedIn && onSplashPage) {
        return '/login';
      }

      // Si no esta logueado y no esta en una ruta publica permitida, ir a splash
      if (!loggedIn &&
          !onLoginPage &&
          !onSplashPage &&
          !onRegisterPage &&
          !onForgotPasswordPage &&
          !onPrivacyPolicyPage &&
          !onTermsPage) {
        return '/'; 
      }

      // Si esta logueado y esta en paginas de auth, verificar onboarding
      if (loggedIn && (onLoginPage || onSplashPage || onRegisterPage || onForgotPasswordPage)) {
        return '/onboarding-check';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
      GoRoute(path: '/forgot-password', builder: (context, state) => const ForgotPasswordScreen()),
      GoRoute(path: '/reset-password', builder: (context, state) => const ResetPasswordScreen()),
      GoRoute(
        path: '/onboarding-check',
        builder: (context, state) => const _OnboardingGate(),
      ),
      GoRoute(
        path: '/new-project-quote',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          Quote? quote;
          bool isDuplicate = false;

          if (extra is Quote) {
            quote = extra;
          } else if (extra is Map<String, dynamic>) {
            quote = extra['quote'] as Quote?;
            isDuplicate = extra['isDuplicate'] as bool? ?? false;
          }

          return ZoneQuoteFormScreen(quote: quote, isDuplicate: isDuplicate);
        },
      ),
      // Rutas principales del shell de navegación
      ShellRoute(
        builder: (context, state, child) {
          return ScaffoldWithNavBar(child: child);
        },
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/quotes',
            builder: (context, state) => const QuoteListScreen(),
          ),
      GoRoute(
        path: '/billing',
        builder: (context, state) => const BillingListScreen(),
      ),
          GoRoute(
            path: '/clients',
            builder: (context, state) => const ClientListScreen(),
          ),
          GoRoute(
            path: '/products',
            builder: (context, state) => const ProductListScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
          GoRoute(
            path: '/works',
            builder: (context, state) => const WorkListScreen(),
          ),
        ],
      ),
      // Rutas independientes que se superponen sobre la barra de navegación
      GoRoute(
        path: '/billing/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final doc = state.extra as BillingDocument;
          return BillingDocumentDetailScreen(doc: doc);
        },
      ),
      GoRoute(
        path: '/credit-notes/create',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final doc = state.extra as BillingDocument;
          return CreditNoteFormScreen(originalDocument: doc);
        },
      ),
      GoRoute(
        path: '/credit-notes/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final creditNote = state.extra as CreditNote;
          return CreditNoteDetailScreen(creditNote: creditNote);
        },
      ),
      GoRoute(
        path: '/clients/new',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ClientFormScreen(),
      ),
      GoRoute(
        path: '/clients/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final client = state.extra as Client?;
          return ClientFormScreen(client: client);
        },
      ),
      GoRoute(
        path: '/clients/:id/detail',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final clientId = state.pathParameters['id']!;
          return ClientDetailScreen(clientId: clientId);
        },
      ),
      GoRoute(
        path: '/products/new',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ProductFormScreen(),
      ),
      GoRoute(
        path: '/products/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final product = state.extra as Product?;
          return ProductFormScreen(product: product);
        },
      ),
      GoRoute(
        path: '/quotes/new',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          Quote? quote;
          bool isDuplicate = false;

          if (extra is Quote) {
            quote = extra;
          } else if (extra is Map<String, dynamic>) {
            quote = extra['quote'] as Quote?;
            isDuplicate = extra['isDuplicate'] as bool? ?? false;
          }

          return QuoteFormScreen(quote: quote, isDuplicate: isDuplicate);
        },
      ),

      GoRoute(
        path: '/quotes/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          Quote? quote;
          bool isDuplicate = false;

          if (extra is Quote) {
            quote = extra;
          } else if (extra is Map<String, dynamic>) {
            quote = extra['quote'] as Quote?;
            isDuplicate = extra['isDuplicate'] as bool? ?? false;
          }

          return QuoteFormScreen(quote: quote, isDuplicate: isDuplicate);
        },
      ),

      GoRoute(
        path: '/quotes/:id/zone',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          Quote? quote;
          bool isDuplicate = false;

          if (extra is Quote) {
            quote = extra;
          } else if (extra is Map<String, dynamic>) {
            quote = extra['quote'] as Quote?;
            isDuplicate = extra['isDuplicate'] as bool? ?? false;
          }

          return ZoneQuoteFormScreen(quote: quote, isDuplicate: isDuplicate);
        },
      ),
      GoRoute(
        path: '/quotes/:id/sign',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final quote = state.extra as Quote;
          return SignatureScreen(quote: quote);
        },
      ),
      GoRoute(
        path: '/quotes/:id/pdf',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final quote = state.extra as Quote;
          return PdfViewerScreen(quote: quote);
        },
      ),
      GoRoute(
        path: '/works/new',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const WorkFormScreen(),
      ),
      GoRoute(
        path: '/works/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final workId = state.pathParameters['id']!;
          return WorkDetailScreen(workId: workId);
        },
      ),
      GoRoute(
        path: '/works/:id/edit',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final work = state.extra as Work;
          return WorkFormScreen(work: work);
        },
      ),
      GoRoute(
        path: '/maintenance',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final workId = state.extra as String?;
          return MaintenanceLogListScreen(workId: workId);
        },
      ),
      GoRoute(
        path: '/maintenance/new',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final workId = state.extra as String?;
          return MaintenanceLogFormScreen(preselectedWorkId: workId);
        },
      ),
      GoRoute(
        path: '/maintenance/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final logId = state.pathParameters['id']!;
          return MaintenanceLogDetailScreen(logId: logId);
        },
      ),
      GoRoute(
        path: '/maintenance/:id/edit',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final log = state.extra as MaintenanceLog;
          return MaintenanceLogFormScreen(log: log);
        },
      ),
      GoRoute(
        path: '/templates',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const QuoteTemplateListScreen(),
      ),
      GoRoute(
        path: '/notifications',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const NotificationListScreen(),
      ),
      GoRoute(
        path: '/plans',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SubscriptionPlansScreen(),
      ),
      GoRoute(
        path: '/cancel-subscription',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const CancelSubscriptionScreen(),
      ),
      GoRoute(
        path: '/checkout',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PaymentCheckoutScreen(plan: 'pro'),
      ),
      GoRoute(
        path: '/checkout-enterprise',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PaymentCheckoutScreen(plan: 'enterprise'),
      ),
      GoRoute(
        path: '/payment/new',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final doc = state.extra as BillingDocument;
          return PaymentFormScreen(document: doc);
        },
      ),
      GoRoute(
        path: '/payment-success',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final plan = state.extra as String? ?? 'pro';
          return PaymentSuccessScreen(plan: plan);
        },
      ),
      GoRoute(
        path: '/plan-help',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PlanHelpScreen(),
      ),
      GoRoute(
        path: '/contact-sales',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ContactSalesScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/privacy-policy',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PrivacyPolicyScreen(),
      ),
      GoRoute(
        path: '/terms-of-service',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const TermsOfServiceScreen(),
      ),
      GoRoute(
        path: '/privacy-request',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PrivacyRequestScreen(),
      ),

    ],
  );
}

/// Widget que decide si mostrar onboarding o ir directo al home.
class _OnboardingGate extends StatefulWidget {
  const _OnboardingGate();

  @override
  State<_OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends State<_OnboardingGate> {
  @override
  void initState() {
    super.initState();
    _checkOnboarding();
  }

  Future<void> _checkOnboarding() async {
    await Future.delayed(const Duration(milliseconds: 100));
    if (!mounted) return;
    final showOnboarding = await shouldShowOnboarding();
    if (!mounted) return;
    if (showOnboarding) {
      context.go('/onboarding');
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
