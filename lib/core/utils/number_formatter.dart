/// Turns doubles into short, readable strings for the tools screens.
class NumberFormatter {
  NumberFormatter._();

  /// Formats [value] without trailing zeros, using up to [precision]
  /// significant digits and scientific notation only for very large or very
  /// small numbers.
  static String format(double value, {int precision = 10}) {
    if (value.isNaN) return 'Error';
    if (value.isInfinite) return value.isNegative ? '-∞' : '∞';
    if (value == 0) return '0';

    final abs = value.abs();
    if (abs >= 1e15 || abs < 1e-9) {
      return _trimExponent(value.toStringAsExponential(precision - 1));
    }

    if (value == value.truncateToDouble()) {
      return value.toInt().toString();
    }

    return _trimZeros(value.toStringAsPrecision(precision));
  }

  /// Parses user input, accepting a comma as the decimal separator.
  static double? parse(String text) {
    final cleaned = text.trim().replaceAll(',', '.');
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned);
  }

  static String _trimZeros(String text) {
    if (!text.contains('.') || text.contains('e')) return text;
    var result = text.replaceFirst(RegExp(r'0+$'), '');
    if (result.endsWith('.')) result = result.substring(0, result.length - 1);
    return result;
  }

  static String _trimExponent(String text) {
    final parts = text.split('e');
    return '${_trimZeros(parts[0])}e${parts[1].replaceFirst('+', '')}';
  }
}
