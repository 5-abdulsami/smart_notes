/// Evaluates calculator expressions such as `12×(3+4)−5%`.
///
/// Supports `+ - × ÷ * /`, parentheses, decimals, unary minus and `%`.
/// A percentage added to or subtracted from a value is taken relative to
/// it, like on a pocket calculator: `200+10%` is 220. Anywhere else `x%`
/// means x/100.
class ExpressionEvaluator {
  ExpressionEvaluator._(this._input);

  final String _input;
  int _pos = 0;

  /// Returns the value of [expression], or null if it is incomplete or
  /// invalid.
  static double? tryEvaluate(String expression) {
    final normalized = expression
        .replaceAll(' ', '')
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-');
    if (normalized.isEmpty) return null;

    try {
      final parser = ExpressionEvaluator._(normalized);
      final result = parser._parseExpression();
      if (parser._pos != parser._input.length) return null;
      return result;
    } on FormatException {
      return null;
    }
  }

  String? get _current => _pos < _input.length ? _input[_pos] : null;

  double _parseExpression() {
    var value = _parseTerm().value;
    while (_current == '+' || _current == '-') {
      final op = _current;
      _pos++;
      final term = _parseTerm();
      final operand = term.isPercent ? value * term.value : term.value;
      value = op == '+' ? value + operand : value - operand;
    }
    return value;
  }

  _Term _parseTerm() {
    var term = _parseFactor();
    while (_current == '*' || _current == '/') {
      final op = _current;
      _pos++;
      final right = _parseFactor().value;
      term = _Term(op == '*' ? term.value * right : term.value / right);
    }
    return term;
  }

  _Term _parseFactor() {
    if (_current == '-') {
      _pos++;
      final inner = _parseFactor();
      return _Term(-inner.value, isPercent: inner.isPercent);
    }
    if (_current == '+') {
      _pos++;
      return _parseFactor();
    }

    var value = _parsePrimary();
    var isPercent = false;
    while (_current == '%') {
      _pos++;
      value /= 100;
      isPercent = true;
    }
    return _Term(value, isPercent: isPercent);
  }

  double _parsePrimary() {
    if (_current == '(') {
      _pos++;
      final value = _parseExpression();
      if (_current != ')') throw const FormatException('Missing )');
      _pos++;
      return value;
    }

    final start = _pos;
    while (_current != null && RegExp(r'[0-9.]').hasMatch(_current!)) {
      _pos++;
    }
    final number = double.tryParse(_input.substring(start, _pos));
    if (number == null) throw const FormatException('Expected a number');
    return number;
  }
}

class _Term {
  const _Term(this.value, {this.isPercent = false});

  final double value;
  final bool isPercent;
}
