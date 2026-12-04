import 'package:flutter_test/flutter_test.dart';
import 'package:split_bill_front/shared/date_input_formatter.dart';

String _type(String text) => const DateInputFormatter()
    .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text))
    .text;

void main() {
  test('põe as barras enquanto digita', () {
    expect(_type('0'), '0');
    expect(_type('041'), '04/1');
    expect(_type('04122026'), '04/12/2026');
    expect(_type('041220261'), '04/12/2026');
    expect(_type('04/12/2026'), '04/12/2026');
  });

  test('apagar a barra apaga o número antes dela', () {
    final value = const DateInputFormatter().formatEditUpdate(
        const TextEditingValue(text: '04/12'),
        const TextEditingValue(text: '04/1'));
    expect(value.text, '04/1');
    final slash = const DateInputFormatter().formatEditUpdate(
        const TextEditingValue(text: '04/'),
        const TextEditingValue(text: '04'));
    expect(slash.text, '0');
  });

  test('só aceita data completa e que existe', () {
    expect(parseDateBr('04/12/2026'), DateTime(2026, 12, 4));
    expect(parseDateBr('29/02/2028'), DateTime(2028, 2, 29));
    expect(parseDateBr('31/02/2026'), isNull);
    expect(parseDateBr('04/13/2026'), isNull);
    expect(parseDateBr('04/12/26'), isNull);
    expect(parseDateBr(''), isNull);
  });
}
