import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/expression_evaluator.dart';
import '../../../core/utils/number_formatter.dart';
import '../../../core/utils/responsive.dart';

class CalculatorView extends StatefulWidget {
  const CalculatorView({super.key});

  @override
  State<CalculatorView> createState() => _CalculatorViewState();
}

class _CalculatorViewState extends State<CalculatorView> {
  static const _operators = ['+', '−', '×', '÷'];

  String _expression = '';

  /// Set after "=", so typing a digit starts a new calculation while an
  /// operator continues from the result.
  bool _showingResult = false;

  String? get _preview {
    final value = ExpressionEvaluator.tryEvaluate(_expression);
    if (value == null) return null;
    return NumberFormatter.format(value);
  }

  void _onKey(String key) {
    setState(() {
      switch (key) {
        case 'C':
          _expression = '';
          _showingResult = false;
        case '⌫':
          if (_expression.isNotEmpty) {
            _expression = _expression.substring(0, _expression.length - 1);
          }
          _showingResult = false;
        case '=':
          final value = ExpressionEvaluator.tryEvaluate(_expression);
          if (value != null) {
            _expression = NumberFormatter.format(value);
            _showingResult = true;
          }
        default:
          _append(key);
      }
    });
  }

  void _append(String key) {
    final isOperator = _operators.contains(key);
    if (_showingResult && !isOperator && key != '%') {
      _expression = '';
    }
    _showingResult = false;

    if (isOperator && _expression.isNotEmpty) {
      final last = _expression[_expression.length - 1];
      // Replace a trailing operator rather than stacking them, except a
      // minus after × or ÷ for negative numbers.
      if (_operators.contains(last) &&
          !(key == '−' && (last == '×' || last == '÷'))) {
        _expression = _expression.substring(0, _expression.length - 1);
      }
    }

    if (key == '.') {
      final lastNumber = RegExp(r'[0-9.]*$').stringMatch(_expression) ?? '';
      if (lastNumber.contains('.')) return;
      if (lastNumber.isEmpty) key = '0.';
    }

    if (isOperator && _expression.isEmpty && key != '−') return;

    _expression += key;
  }

  void _copyResult() {
    final text = _preview ?? _expression;
    if (text.isEmpty) return;
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Copied to clipboard'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    final showPreview =
        !_showingResult && preview != null && preview != _expression;

    return Column(
      children: [
        Expanded(
          flex: 2,
          child: GestureDetector(
            onLongPress: _copyResult,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(Responsive.spacing24),
              alignment: Alignment.bottomRight,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    child: Text(
                      _expression.isEmpty ? '0' : _expression,
                      style: TextStyle(
                        fontSize: Responsive.getWidth(10),
                        fontWeight: FontWeight.w300,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  SizedBox(height: Responsive.spacing8),
                  Text(
                    showPreview ? '= $preview' : '',
                    style: TextStyle(
                      fontSize: Responsive.fontSize24,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          flex: 5,
          child: Padding(
            padding: EdgeInsets.all(Responsive.spacing12),
            child: Column(
              children: [
                _buildRow(['C', '(', ')', '÷']),
                _buildRow(['7', '8', '9', '×']),
                _buildRow(['4', '5', '6', '−']),
                _buildRow(['1', '2', '3', '+']),
                _buildRow(['%', '0', '.', '⌫']),
                _buildRow(['=']),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRow(List<String> keys) {
    return Expanded(
      child: Row(children: keys.map((key) => _buildKey(key)).toList()),
    );
  }

  Widget _buildKey(String key) {
    final isOperator = _operators.contains(key) || key == '%';
    final isEquals = key == '=';
    final isControl = key == 'C' || key == '⌫' || key == '(' || key == ')';

    final Color background;
    final Color foreground;
    if (isEquals) {
      background = AppTheme.accentColor;
      foreground = Colors.white;
    } else if (isOperator) {
      background = AppTheme.accentColor.withValues(alpha: 0.25);
      foreground = AppTheme.accentColor;
    } else if (isControl) {
      background = AppTheme.secondaryColor;
      foreground = key == 'C' ? AppTheme.errorColor : AppTheme.textPrimary;
    } else {
      background = AppTheme.cardColor;
      foreground = AppTheme.textPrimary;
    }

    return Expanded(
      child: Padding(
        padding: EdgeInsets.all(Responsive.spacing4),
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(Responsive.radius16),
          child: InkWell(
            borderRadius: BorderRadius.circular(Responsive.radius16),
            onTap: () => _onKey(key),
            onLongPress: key == '⌫' ? () => _onKey('C') : null,
            child: Center(
              child: key == '⌫'
                  ? Icon(
                      Icons.backspace_outlined,
                      color: foreground,
                      size: Responsive.iconSize24,
                    )
                  : Text(
                      key,
                      style: TextStyle(
                        fontSize: Responsive.fontSize24,
                        fontWeight: FontWeight.w500,
                        color: foreground,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
