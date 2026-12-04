import 'package:flutter/services.dart';

/// Máscara dd/mm/aaaa: aceita só números e põe as barras sozinho.
class DateInputFormatter extends TextInputFormatter {
  const DateInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    // Apagou uma barra: apaga o número antes dela.
    final removedSlash = oldValue.text.length > newValue.text.length &&
        oldValue.text.replaceAll(RegExp(r'\D'), '') == digits &&
        digits.isNotEmpty;
    if (removedSlash) {
      digits = digits.substring(0, digits.length - 1);
    }
    if (digits.length > 8) {
      digits = digits.substring(0, 8);
    }
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i == 2 || i == 4) {
        buffer.write('/');
      }
      buffer.write(digits[i]);
    }
    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// "dd/mm/aaaa" -> data; null se incompleta ou inexistente (ex.: 31/02).
DateTime? parseDateBr(String text) {
  final match = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(text.trim());
  if (match == null) {
    return null;
  }
  final day = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final year = int.parse(match.group(3)!);
  if (year < 2000 || year > 2100) {
    return null;
  }
  final date = DateTime(year, month, day);
  if (date.day != day || date.month != month) {
    return null;
  }
  return date;
}

String formatDateBr(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
