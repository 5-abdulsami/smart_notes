import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/number_formatter.dart';
import '../../../core/utils/responsive.dart';

class PercentageView extends StatelessWidget {
  const PercentageView({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.all(Responsive.spacing16),
      children: [
        _PercentCard(
          title: 'What is X% of Y?',
          firstLabel: 'Percent (X)',
          secondLabel: 'Of value (Y)',
          firstSuffix: '%',
          compute: (x, y) => NumberFormatter.format(x * y / 100),
        ),
        _PercentCard(
          title: 'X is what % of Y?',
          firstLabel: 'Value (X)',
          secondLabel: 'Of total (Y)',
          compute: (x, y) =>
              y == 0 ? null : '${NumberFormatter.format(x / y * 100)}%',
        ),
        _PercentCard(
          title: 'Percent change from X to Y',
          firstLabel: 'From (X)',
          secondLabel: 'To (Y)',
          compute: (x, y) {
            if (x == 0) return null;
            final change = (y - x) / x.abs() * 100;
            final label = change >= 0 ? 'increase' : 'decrease';
            return '${NumberFormatter.format(change.abs())}% $label';
          },
        ),
        _PercentCard(
          title: 'Add or remove X% from Y',
          subtitle: 'Discounts, tax, tips, markups',
          firstLabel: 'Percent (X)',
          secondLabel: 'Value (Y)',
          firstSuffix: '%',
          compute: (x, y) {
            final amount = y * x / 100;
            return '+${NumberFormatter.format(x)}%: '
                '${NumberFormatter.format(y + amount)}\n'
                '−${NumberFormatter.format(x)}%: '
                '${NumberFormatter.format(y - amount)}\n'
                '(difference ${NumberFormatter.format(amount)})';
          },
        ),
      ],
    );
  }
}

class _PercentCard extends StatefulWidget {
  const _PercentCard({
    required this.title,
    required this.firstLabel,
    required this.secondLabel,
    required this.compute,
    this.subtitle,
    this.firstSuffix,
  });

  final String title;
  final String? subtitle;
  final String firstLabel;
  final String secondLabel;
  final String? firstSuffix;

  /// Returns the answer for X and Y, or null when there is none.
  final String? Function(double x, double y) compute;

  @override
  State<_PercentCard> createState() => _PercentCardState();
}

class _PercentCardState extends State<_PercentCard> {
  final TextEditingController _first = TextEditingController();
  final TextEditingController _second = TextEditingController();

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final x = NumberFormatter.parse(_first.text);
    final y = NumberFormatter.parse(_second.text);
    final result = (x == null || y == null) ? null : widget.compute(x, y);

    return Card(
      margin: EdgeInsets.only(bottom: Responsive.spacing16),
      child: Padding(
        padding: EdgeInsets.all(Responsive.spacing16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.title,
              style: TextStyle(
                fontSize: Responsive.fontSize16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            if (widget.subtitle != null)
              Text(
                widget.subtitle!,
                style: TextStyle(
                  fontSize: Responsive.fontSize12,
                  color: AppTheme.textSecondary,
                ),
              ),
            SizedBox(height: Responsive.spacing12),
            Row(
              children: [
                Expanded(
                  child: _buildField(
                    _first,
                    widget.firstLabel,
                    widget.firstSuffix,
                  ),
                ),
                SizedBox(width: Responsive.spacing12),
                Expanded(child: _buildField(_second, widget.secondLabel, null)),
              ],
            ),
            SizedBox(height: Responsive.spacing12),
            Container(
              padding: EdgeInsets.all(Responsive.spacing12),
              decoration: BoxDecoration(
                color: AppTheme.accentColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(Responsive.radius12),
              ),
              child: SelectableText(
                result ?? '—',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: Responsive.fontSize18,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(
    TextEditingController controller,
    String label,
    String? suffix,
  ) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      style: const TextStyle(color: AppTheme.textPrimary),
      decoration: InputDecoration(labelText: label, suffixText: suffix),
      onChanged: (_) => setState(() {}),
    );
  }
}
