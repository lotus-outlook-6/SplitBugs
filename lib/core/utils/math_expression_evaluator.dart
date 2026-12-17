/// Evaluates basic arithmetic expressions with standard operator precedence
/// (parentheses, unary signs, `*` / `/`, `+` / `-`, and decimal numbers).
class MathExpressionEvaluator {
  MathExpressionEvaluator._();

  static final RegExp _operatorOrParenPattern = RegExp(r'[+\-*/()×÷−]');

  /// Returns true when [input] contains arithmetic operators or parentheses
  /// beyond a plain positive number.
  static bool isExpression(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return false;
    return _operatorOrParenPattern.hasMatch(trimmed);
  }

  /// Evaluates [input] and returns the numeric result, or `null` if invalid
  /// (syntax error, unmatched parentheses, division by zero, or non-finite).
  static double? evaluate(String input) {
    final normalized = input
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-')
        .trim();
    if (normalized.isEmpty) return null;

    final parser = _Parser(normalized);
    final result = parser.parse();
    if (result == null || !result.isFinite) return null;
    return result;
  }

  /// Evaluates [input] as a currency-friendly formatted string (up to 2 decimal
  /// places, without unnecessary trailing fractional zeros), or `null` if invalid.
  static String? evaluateToFormattedString(String input) {
    final value = evaluate(input);
    if (value == null) return null;
    return formatResult(value);
  }

  /// Formats [value] rounded to 2 decimal places, stripping redundant trailing
  /// zeros (e.g. `110.00` -> `110`, `12.50` -> `12.5`, `57.67` -> `57.67`).
  static String formatResult(double value) {
    final scaled = (value * 100).roundToDouble();
    final rounded = scaled == 0 ? 0.0 : scaled / 100;
    final fixed = rounded.toStringAsFixed(2);
    if (fixed.contains('.')) {
      return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
    }
    return fixed;
  }
}

class _Parser {
  _Parser(this.source);

  final String source;
  int _index = 0;

  double? parse() {
    final value = _parseExpression();
    if (value == null) return null;
    _skipWhitespace();
    if (_index < source.length) return null;
    return value;
  }

  double? _parseExpression() {
    final initial = _parseTerm();
    if (initial == null) return null;
    var acc = initial;

    while (true) {
      _skipWhitespace();
      if (_index >= source.length) break;

      final op = source[_index];
      if (op != '+' && op != '-') break;

      _index++;
      final right = _parseTerm();
      if (right == null) return null;

      acc = op == '+' ? acc + right : acc - right;
    }

    return acc;
  }

  double? _parseTerm() {
    final initial = _parseFactor();
    if (initial == null) return null;
    var acc = initial;

    while (true) {
      _skipWhitespace();
      if (_index >= source.length) break;

      final ch = source[_index];
      if (ch == '*' || ch == '/') {
        _index++;
        final right = _parseFactor();
        if (right == null) return null;
        if (ch == '/') {
          if (right == 0) return null;
          acc = acc / right;
        } else {
          acc = acc * right;
        }
      } else if (ch == '(') {
        // Support implicit multiplication such as `2(3+4)` or `(2+3)(4+5)`.
        final right = _parseFactor();
        if (right == null) return null;
        acc = acc * right;
      } else {
        break;
      }
    }

    return acc;
  }

  double? _parseFactor() {
    _skipWhitespace();
    if (_index >= source.length) return null;

    final ch = source[_index];
    if (ch == '+') {
      _index++;
      return _parseFactor();
    }
    if (ch == '-') {
      _index++;
      final inner = _parseFactor();
      if (inner == null) return null;
      return -inner;
    }

    final value = _parsePrimary();
    if (value == null) return null;

    // Support implicit multiplication like `(2+3)4`.
    _skipWhitespace();
    if (_index < source.length &&
        ch == '(' &&
        _isDigitOrDot(source[_index])) {
      final rhs = _parsePrimary();
      if (rhs == null) return null;
      return value * rhs;
    }

    return value;
  }

  double? _parsePrimary() {
    _skipWhitespace();
    if (_index >= source.length) return null;

    final ch = source[_index];
    if (ch == '(') {
      _index++;
      final inner = _parseExpression();
      if (inner == null) return null;
      _skipWhitespace();
      if (_index >= source.length || source[_index] != ')') {
        return null;
      }
      _index++;
      return inner;
    }

    return _parseNumber();
  }

  double? _parseNumber() {
    _skipWhitespace();
    if (_index >= source.length) return null;

    final start = _index;
    var hasDigit = false;
    var hasDot = false;

    while (_index < source.length) {
      final ch = source[_index];
      if (_isDigit(ch)) {
        hasDigit = true;
        _index++;
      } else if (ch == '.' && !hasDot) {
        hasDot = true;
        _index++;
      } else {
        break;
      }
    }

    if (!hasDigit) return null;
    // Reject trailing digits right before another dot like `1.2.3`.
    if (_index < source.length && source[_index] == '.') return null;

    final token = source.substring(start, _index);
    final parsed = double.tryParse(token);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) return null;
    return parsed;
  }

  void _skipWhitespace() {
    while (_index < source.length && source[_index].trim().isEmpty) {
      _index++;
    }
  }

  bool _isDigit(String ch) {
    final code = ch.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }

  bool _isDigitOrDot(String ch) => _isDigit(ch) || ch == '.';
}
