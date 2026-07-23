import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:cotizapp/src/services/app_lock_service.dart';
import 'package:cotizapp/src/services/secure_storage_service.dart';

/// Overlay de pantalla de bloqueo que protege el acceso a la aplicación.
///
/// Soporta autenticación biométrica (huella/rostro) y PIN numérico como respaldo.
/// Se activa cuando la app pasa a segundo plano y el bloqueo está habilitado.
class LockScreenOverlay extends StatefulWidget {
  final Widget child;
  const LockScreenOverlay({super.key, required this.child});

  @override
  State<LockScreenOverlay> createState() => _LockScreenOverlayState();
}

class _LockScreenOverlayState extends State<LockScreenOverlay> with WidgetsBindingObserver {
  final LocalAuthentication _auth = LocalAuthentication();
  final SecureStorageService _storage = SecureStorageService();
  final AppLockService _lockService = AppLockService();
  
  String _enteredPin = '';
  String? _biometricError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lockService.isLocked.addListener(_onLockStatusChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lockService.isLocked.removeListener(_onLockStatusChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _lockService.isLocked.value) {
      // Intentar biometría automáticamente al volver a la app si está bloqueada
      _authenticateWithBiometrics();
    }
  }

  void _onLockStatusChanged() {
    if (_lockService.isLocked.value) {
      // Si la app está en primer plano y se bloquea (ej: al inicio), intentamos biometría
      _authenticateWithBiometrics();
    } else {
      setState(() {
        _enteredPin = '';
      });
    }
  }

  /// Intenta autenticar al usuario mediante biometría (huella/rostro).
  Future<void> _authenticateWithBiometrics() async {
    if (kIsWeb) return;

    try {
      final didAuthenticate = await _auth.authenticate(
        localizedReason: 'Desbloquea Cotizapp para continuar',
      );

      if (didAuthenticate) {
        _lockService.unlock();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _biometricError = 'Biometría no disponible: ${e.toString().split('\n').first}';
      });
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) setState(() => _biometricError = null);
      });
    }
  }

  /// Procesa la entrada de un dígito del PIN y verifica si coincide con el
  /// hash almacenado de forma segura.
  void _handlePinInput(String digit) async {
    if (_enteredPin.length < 6) {
      setState(() {
        _enteredPin += digit;
      });

      if (_enteredPin.length >= 4) {
        final isValid = await _storage.verifyPin(_enteredPin);
        if (isValid) {
          _lockService.unlock();
        } else if (_enteredPin.length == 6) {
          // Si llegó a 6 y no coincide (suponiendo PIN de 4 o 6)
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('PIN incorrecto'), duration: Duration(seconds: 1)),
          );
          setState(() {
            _enteredPin = '';
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        ValueListenableBuilder<bool>(
          valueListenable: _lockService.isLocked,
          builder: (context, isLocked, _) {
            if (!isLocked) return const SizedBox.shrink();

            return BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                color: Colors.black.withValues(alpha: 0.8),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Spacer(flex: 2),
                        const Icon(Icons.lock_outline, size: 64, color: Colors.white),
                        const SizedBox(height: 16),
                        const Text(
                          'Aplicación Bloqueada',
                          style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                        if (_biometricError != null) ...[
                          const SizedBox(height: 16),
                          Text(
                            _biometricError!,
                            style: const TextStyle(color: Colors.orangeAccent, fontSize: 13),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: 32),
                        // Visualización de puntos del PIN
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            6,
                            (index) => Container(
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: index < _enteredPin.length ? Colors.blue : Colors.white24,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        // Teclado numérico
                        _buildNumericKeypad(),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildNumericKeypad() {
    return Column(
      children: [
        // Filas del 1-9
        for (int row = 0; row < 3; row++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int col = 0; col < 3; col++)
                  _buildKeypadButton('${row * 3 + col + 1}'),
              ],
            ),
          ),
        // Fila 0 + backspace + huella
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildIconKeypadButton(
                Icons.fingerprint,
                _authenticateWithBiometrics,
              ),
              const SizedBox(width: 8),
              _buildKeypadButton('0'),
              const SizedBox(width: 8),
              _buildIconKeypadButton(
                Icons.backspace_outlined,
                () {
                  if (_enteredPin.isNotEmpty) {
                    setState(() {
                      _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
                    });
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKeypadButton(String number) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _handlePinInput(number),
          borderRadius: BorderRadius.circular(36),
          child: Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            child: Text(
              number,
              style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w400),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIconKeypadButton(IconData icon, VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(36),
          child: Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            child: Icon(icon, color: Colors.white, size: 28),
          ),
        ),
      ),
    );
  }
}
