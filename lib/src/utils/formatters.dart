import 'package:flutter/services.dart';

/// Colección de [TextInputFormatter] reutilizables para la aplicación.
class AppFormatters {
  const AppFormatters._();

  /// Formatea un RUT chileno mientras el usuario escribe.
  ///
  /// Inserta puntos y guión en tiempo real, permitiendo solo dígitos
  /// y la letra K/k como dígito verificador. Ejemplo de flujo:
  /// `1234567` → `1.234.567` → `12.345.678` → `12.345.678-9`.
  static TextInputFormatter get rut => _RutInputFormatter();

  /// Formatea un número telefónico chileno mientras el usuario escribe.
  ///
  /// Soporta móviles y fijos:
  /// - Móvil: `9 1234 5678` (9 dígitos)
  /// - Fijo Santiago: `2 1234 5678` (9 dígitos)
  /// - Fijo regiones: `32 1234 5678` (10 dígitos)
  /// El prefijo `+56` debe agregarse mediante `prefixText` en el InputDecoration.
  static TextInputFormatter get chilePhone => _ChilePhoneInputFormatter();
}

class _RutInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    // Permite borrar todo.
    if (newValue.text.isEmpty) return newValue;

    // Detecta si el usuario está borrando.
    final isDeleting = newValue.text.length < oldValue.text.length;

    // Normaliza a mayúsculas.
    var text = newValue.text.toUpperCase();

    // Detecta si el texto ya tenía guion (RUT completo) para preservar el DV
    // en RUTs con cuerpo de 6-7 dígitos (ej: 1.234.567-8).
    final hadDash = oldValue.text.contains('-') || newValue.text.contains('-');

    // Remueve cualquier formato previo para reconstruir.
    text = text.replaceAll(RegExp(r'[^0-9K]'), '');

    if (text.isEmpty) return newValue.copyWith(text: '', selection: const TextSelection.collapsed(offset: 0));

    // Separa el cuerpo numérico del dígito verificador.
    String body;
    String? dv;
    if (text.endsWith('K')) {
      body = text.substring(0, text.length - 1);
      dv = 'K';
    } else if (text.length > 8) {
      // Si hay más de 8 dígitos numéricos, el último dígito es el verificador.
      body = text.substring(0, 8);
      dv = text.substring(8, text.length > 9 ? 9 : text.length);
    } else if (hadDash && text.length > 6) {
      // Al editar un RUT existente con cuerpo de 6-7 dígitos, el último carácter es el DV.
      body = text.substring(0, text.length - 1);
      dv = text.substring(text.length - 1);
    } else {
      body = text;
      dv = null;
    }

    // El cuerpo no debe tener más de 8 dígitos (rut máximo 99.999.999).
    if (body.length > 8) body = body.substring(0, 8);

    // Formatea el cuerpo con puntos.
    final buffer = StringBuffer();
    for (var i = 0; i < body.length; i++) {
      // Inserta punto cada 3 dígitos desde la derecha.
      if (i > 0 && (body.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(body[i]);
    }

    if (dv != null) {
      buffer.write('-');
      buffer.write(dv);
    }

    final formatted = buffer.toString();

    // Si el usuario está borrando, permite que el borrado ocurra sin mover el cursor al final.
    if (isDeleting) {
      return TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: newValue.selection.end.clamp(0, formatted.length)),
      );
    }

    // Ajusta la posición del cursor al final para evitar saltos raros.
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _ChilePhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    // Si el nuevo valor está vacío, permitir borrar todo.
    if (newValue.text.isEmpty) return newValue;

    // Detecta si el usuario está borrando.
    final isDeleting = newValue.text.length < oldValue.text.length;

    // Extrae solo dígitos del nuevo valor.
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    // Si no hay dígitos, devuelve vacío.
    if (digits.isEmpty) {
      return const TextEditingValue(text: '', selection: TextSelection.collapsed(offset: 0));
    }

    // Determina el tipo de número y el máximo de dígitos permitido.
    // - Móvil (9): 9 dígitos totales → 9 XXXX XXXX
    // - Fijo Santiago (2): 9 dígitos totales → 2 XXXX XXXX
    // - Fijo regiones (3X, 4X, 5X): 10 dígitos totales → XX XXXX XXXX
    final firstDigit = digits[0];
    final isRegionCode = ['3', '4', '5'].contains(firstDigit);
    final maxLength = isRegionCode ? 10 : 9;

    // Limita los dígitos al máximo permitido.
    final limitedDigits = digits.length > maxLength ? digits.substring(0, maxLength) : digits;

    final buffer = StringBuffer();

    if (isRegionCode) {
      // Fijo regiones: XX XXXX XXXX
      // Código de área de 2 dígitos + 8 dígitos de número
      if (limitedDigits.length >= 2) {
        buffer.write(limitedDigits.substring(0, 2));
        final remaining = limitedDigits.substring(2);
        if (remaining.isNotEmpty) {
          buffer.write(' ');
          final secondBlockEnd = remaining.length >= 4 ? 4 : remaining.length;
          buffer.write(remaining.substring(0, secondBlockEnd));
          if (remaining.length > 4) {
            buffer.write(' ');
            buffer.write(remaining.substring(4));
          }
        }
      } else {
        // Aún no hay 2 dígitos, solo escribe lo que hay.
        buffer.write(limitedDigits);
      }
    } else {
      // Móvil o fijo Santiago: X XXXX XXXX
      buffer.write(limitedDigits[0]);

      if (limitedDigits.length > 1) {
        buffer.write(' ');
        final secondBlockEnd = limitedDigits.length >= 5 ? 5 : limitedDigits.length;
        buffer.write(limitedDigits.substring(1, secondBlockEnd));

        if (limitedDigits.length > 5) {
          buffer.write(' ');
          buffer.write(limitedDigits.substring(5));
        }
      }
    }

    final formatted = buffer.toString();

    // Si el usuario está borrando, permite que el borrado ocurra sin mover el cursor al final.
    if (isDeleting) {
      return TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: newValue.selection.end.clamp(0, formatted.length)),
      );
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
