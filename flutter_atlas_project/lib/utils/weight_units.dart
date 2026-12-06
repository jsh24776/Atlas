class WeightUnits {
  static const double kilogramsPerPound = 0.45359237;

  static String label(bool isKg) => isKg ? 'kg' : 'lb';

  static double fromKilograms(double weightKg, {required bool isKg}) =>
      isKg ? weightKg : weightKg / kilogramsPerPound;

  static double toKilograms(double weight, {required bool isKg}) =>
      isKg ? weight : weight * kilogramsPerPound;

  static double parseInputToKilograms(
    String input, {
    required bool isKg,
    double? unchangedOriginalKilograms,
    String? initialInput,
  }) {
    if (unchangedOriginalKilograms != null &&
        initialInput != null &&
        input.trim() == initialInput.trim()) {
      return unchangedOriginalKilograms;
    }
    final weight = double.tryParse(input.trim());
    if (weight == null || !weight.isFinite || weight < 0) {
      throw const FormatException(
        'Enter a finite, nonnegative weight.',
      );
    }
    return toKilograms(weight, isKg: isKg);
  }

  static String format(
    double weightKg, {
    required bool isKg,
    int fractionDigits = 1,
  }) =>
      fromKilograms(weightKg, isKg: isKg).toStringAsFixed(fractionDigits);

  static String formatInput(double weightKg, {required bool isKg}) =>
      format(weightKg, isKg: isKg, fractionDigits: isKg ? 1 : 4);
}
