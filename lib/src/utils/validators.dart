/// Clase de utilidades para validaciones comunes en la aplicación.
class AppValidators {
  const AppValidators._();

  /// Sanitiza un RUT quitando puntos, guiones, comas y espacios.
  static String _sanitizeRut(String value) {
    return value.replaceAll(RegExp(r'[.,\-\s]'), '');
  }

  /// Calcula el dígito verificador esperado para un cuerpo de RUT.
  ///
  /// Implementa el algoritmo oficial de módulo 11 utilizado por el SII:
  /// 1. Multiplica cada dígito del cuerpo (de derecha a izquierda) por la
  ///    serie 2, 3, 4, 5, 6, 7, 2, 3, 4, 5, 6, 7...
  /// 2. Suma todos los productos.
  /// 3. Calcula 11 - (suma % 11).
  /// 4. Si el resultado es 11 → DV es '0'.
  ///    Si el resultado es 10 → DV es 'K'.
  ///    Si el resultado es 1-9 → DV es ese número.
  static String _calculateRutDv(String body) {
    int sum = 0;
    int multiplier = 2;

    for (int i = body.length - 1; i >= 0; i--) {
      final digit = int.parse(body[i]);
      sum += digit * multiplier;
      multiplier++;
      if (multiplier > 7) multiplier = 2;
    }

    final remainder = sum % 11;
    final dv = 11 - remainder;

    if (dv == 11) return '0';
    if (dv == 10) return 'K';
    return dv.toString();
  }

  /// Valida si un RUT chileno es correcto.
  ///
  /// Utiliza el algoritmo oficial de módulo 11 del SII para verificar
  /// el dígito verificador. Requiere que el RUT esté completo (cuerpo + DV).
  static String? isValidRut(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El RUT es requerido';
    }

    final sanitized = _sanitizeRut(value.trim()).toUpperCase();

    // El RUT debe tener al menos 7 caracteres (6 cuerpo + 1 DV mínimo práctico).
    if (sanitized.length < 7) {
      return 'RUT incompleto, falta el dígito verificador';
    }

    // Separar cuerpo y DV.
    final body = sanitized.substring(0, sanitized.length - 1);
    final dv = sanitized.substring(sanitized.length - 1);

    final expectedDv = _calculateRutDv(body);

    if (dv != expectedDv) {
      return 'El RUT ingresado no es válido';
    }

    return null;
  }

  /// Valida que el campo no esté vacío.
  static String? nonEmpty(String? value, {String message = 'Campo requerido'}) {
    if (value == null || value.trim().isEmpty) {
      return message;
    }
    return null;
  }

  /// Valida que el formato del correo electrónico sea correcto.
  ///
  /// Acepta cualquier dominio valido (no solo Gmail).
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El correo es requerido';
    }
    final emailRegex = RegExp(
      r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$',
    );
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Ingresa un correo válido';
    }
    return null;
  }

  /// Valida un número telefónico chileno.
  ///
  /// Acepta tanto el número nacional como el formato completo con prefijo `+56`.
  /// - Móvil: 9 1234 5678 o +56 9 1234 5678 (9 dígitos nacionales)
  /// - Fijo Santiago: 2 1234 5678 o +56 2 1234 5678 (9 dígitos nacionales)
  /// - Fijo regiones: 32 1234 5678 o +56 32 1234 5678 (10 dígitos nacionales)
  static String? isValidChilePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El teléfono es requerido';
    }

    // Extrae solo dígitos.
    final digits = value.trim().replaceAll(RegExp(r'[^0-9]'), '');

    // Determina los dígitos nacionales: si empieza con 56 y tiene más de 2 dígitos, quita el prefijo.
    final nationalDigits = digits.startsWith('56') && digits.length > 2
        ? digits.substring(2)
        : digits;

    // El primer dígito debe ser 9 (móvil), 2 (fijo Santiago), o 3,4,5 (fijo regiones).
    final firstDigit = nationalDigits[0];
    final isRegionCode = ['3', '4', '5'].contains(firstDigit);

    // Fijo regiones: 10 dígitos nacionales (XX + 8).
    // Móvil o fijo Santiago: 9 dígitos nacionales (X + 8).
    final expectedLength = isRegionCode ? 10 : 9;
    if (nationalDigits.length != expectedLength) {
      return 'Número incompleto';
    }

    final validFirst = ['2', '3', '4', '5', '9'];
    if (!validFirst.contains(firstDigit)) {
      return 'Prefijo de línea no válido en Chile';
    }

    return null;
  }
}
