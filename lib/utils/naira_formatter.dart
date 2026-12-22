/// Formats integer kobo amounts into Nigerian Naira without floating-point rounding drift.
abstract final class NairaFormatter {
  static String formatKobo(int kobo, {bool showSign = false}) {
    final isNegative = kobo < 0;
    final absKobo = kobo.abs();
    final naira = absKobo ~/ 100;
    final remKobo = absKobo % 100;

    final nairaText = _withThousandsSeparators(naira);
    final sign = isNegative
        ? '-'
        : (showSign && kobo > 0 ? '+' : '');

    if (remKobo == 0) {
      return '$sign₦$nairaText';
    }
    final koboPadded = remKobo.toString().padLeft(2, '0');
    return '$sign₦$nairaText.$koboPadded';
  }

  static String _withThousandsSeparators(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}
