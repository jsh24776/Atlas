abstract final class PesoFormatter {
  static String format(num amount) {
    if (!amount.isFinite) {
      throw ArgumentError.value(amount, 'amount', 'Must be finite.');
    }

    final rounded = amount.round();
    final digits = rounded.abs().toString();
    final grouped = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        grouped.write(',');
      }
      grouped.write(digits[index]);
    }
    return '₱${rounded < 0 ? '-' : ''}$grouped';
  }
}
