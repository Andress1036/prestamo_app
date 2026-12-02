import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Monto sin decimales y con punto como separador de miles (20.000).
final NumberFormat formatoMonto = NumberFormat('#,##0', 'es_CO');

/// Convierte lo escrito en la caja de monto ("20.000") a número.
double? parseMonto(String texto) {
  return double.tryParse(texto.trim().replaceAll('.', ''));
}

/// Deja solo dígitos y va poniendo el punto de los miles mientras se escribe.
class MontoInputFormatter extends TextInputFormatter {
  static const int maxDigitos = 12;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue anterior,
    TextEditingValue nuevo,
  ) {
    var digitos = nuevo.text.replaceAll(RegExp(r'\D'), '');
    digitos = digitos.replaceFirst(RegExp(r'^0+'), '');
    if (digitos.length > maxDigitos) {
      digitos = digitos.substring(0, maxDigitos);
    }
    if (digitos.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final texto = formatoMonto.format(int.parse(digitos));

    // Mantiene el cursor junto a los mismos dígitos, aunque aparezcan puntos.
    final cursor = nuevo.selection.baseOffset.clamp(0, nuevo.text.length);
    final digitosADerecha = nuevo.text
        .substring(cursor)
        .replaceAll(RegExp(r'\D'), '')
        .length
        .clamp(0, digitos.length);

    var pos = texto.length;
    var contados = 0;
    while (pos > 0 && contados < digitosADerecha) {
      pos--;
      if (texto[pos] != '.') contados++;
    }

    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: pos),
    );
  }
}
