import 'dart:async';
import 'package:flutter/material.dart';

/// Adaptador que convierte un [Stream] en un [ChangeNotifier] para GoRouter.
///
/// Permite que GoRouter escuche cambios en el estado de autenticacion
/// y redirija automaticamente entre pantallas de login y app principal.
/// Emite un evento inicial para forzar la reconstruccion inmediata.
class GoRouterRefreshStream extends ChangeNotifier {
  late final StreamSubscription<dynamic> _subscription;

  GoRouterRefreshStream(Stream<dynamic> stream) {
    // Emitir evento inicial para forzar reconstruccion inmediata
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
    _subscription = stream.listen((_) => notifyListeners());
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
