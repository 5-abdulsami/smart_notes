import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/number_formatter.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/unit_definitions.dart';

class UnitConverterView extends StatefulWidget {
  const UnitConverterView({super.key});

  @override
  State<UnitConverterView> createState() => _UnitConverterViewState();
}

class _UnitConverterViewState extends State<UnitConverterView> {
  static const Map<String, IconData> _categoryIcons = {
    'Length': Icons.straighten,
    'Mass': Icons.scale,
    'Temperature': Icons.device_thermostat,
    'Area': Icons.crop_square,
    'Volume': Icons.water_drop_outlined,
    'Speed': Icons.speed,
    'Time': Icons.schedule,
    'Data': Icons.storage,
    'Energy': Icons.bolt,
    'Pressure': Icons.compress,
    'Angle': Icons.rotate_right,
  };

  final TextEditingController _inputController = TextEditingController(
    text: '1',
  );

  late UnitCategory _category;
  late Unit _from;
  late Unit _to;

  @override
  void initState() {
    super.initState();
    _selectCategory(UnitDefinitions.categories.first);
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _selectCategory(UnitCategory category) {
    _category = category;
    _from = category.units[category.defaultFrom];
    _to = category.units[category.defaultTo];
  }

  double? get _input => NumberFormatter.parse(_inputController.text);

  /// For lengths, the same distance written as feet and inches, which is
  /// how heights are usually given.
  String _feetAndInches(double meters) {
    final totalInches = meters / 0.0254;
    final sign = totalInches < 0 ? '-' : '';
    var feet = (totalInches.abs() / 12).floor();
    var inches = double.parse(
      (totalInches.abs() - feet * 12).toStringAsFixed(1),
    );
    if (inches >= 12) {
      feet += 1;
      inches -= 12;
    }
    return '$sign$feet ft ${NumberFormatter.format(inches)} in';
  }

  @override
  Widget build(BuildContext context) {
    final input = _input;
    final result = input == null
        ? null
        : UnitCategory.convert(input, _from, _to);

    return ListView(
      padding: EdgeInsets.all(Responsive.spacing16),
      children: [
        SizedBox(
          height: Responsive.spacing40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: UnitDefinitions.categories.length,
            separatorBuilder: (_, _) => SizedBox(width: Responsive.spacing8),
            itemBuilder: (context, index) {
              final category = UnitDefinitions.categories[index];
              return ChoiceChip(
                avatar: Icon(
                  _categoryIcons[category.name],
                  size: Responsive.iconSize20,
                ),
                label: Text(category.name),
                selected: category == _category,
                showCheckmark: false,
                selectedColor: AppTheme.accentColor.withValues(alpha: 0.3),
                onSelected: (_) => setState(() => _selectCategory(category)),
              );
            },
          ),
        ),
        SizedBox(height: Responsive.spacing16),
        Card(
          child: Padding(
            padding: EdgeInsets.all(Responsive.spacing16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _inputController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  style: TextStyle(
                    fontSize: Responsive.fontSize20,
                    color: AppTheme.textPrimary,
                  ),
                  decoration: const InputDecoration(labelText: 'Value'),
                  onChanged: (_) => setState(() {}),
                ),
                SizedBox(height: Responsive.spacing12),
                _buildUnitDropdown(
                  label: 'From',
                  value: _from,
                  onChanged: (unit) => setState(() => _from = unit),
                ),
                Center(
                  child: IconButton(
                    icon: const Icon(Icons.swap_vert),
                    color: AppTheme.accentColor,
                    tooltip: 'Swap units',
                    onPressed: () => setState(() {
                      final previous = _from;
                      _from = _to;
                      _to = previous;
                    }),
                  ),
                ),
                _buildUnitDropdown(
                  label: 'To',
                  value: _to,
                  onChanged: (unit) => setState(() => _to = unit),
                ),
                SizedBox(height: Responsive.spacing16),
                Container(
                  padding: EdgeInsets.all(Responsive.spacing16),
                  decoration: BoxDecoration(
                    color: AppTheme.accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(Responsive.radius12),
                  ),
                  child: SelectableText(
                    result == null
                        ? 'Enter a number'
                        : '${NumberFormatter.format(result)} ${_to.symbol}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: Responsive.fontSize24,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (input != null) ...[
          SizedBox(height: Responsive.spacing16),
          Text(
            '${NumberFormatter.format(input)} ${_from.symbol} equals',
            style: TextStyle(
              fontSize: Responsive.fontSize14,
              color: AppTheme.textSecondary,
            ),
          ),
          SizedBox(height: Responsive.spacing8),
          Card(
            child: Column(
              children: [
                if (_category.name == 'Length')
                  _buildResultRow(
                    'Feet + inches',
                    _feetAndInches(_from.convertToBase(input)),
                  ),
                for (final unit in _category.units)
                  if (unit != _from)
                    _buildResultRow(
                      unit.name,
                      '${NumberFormatter.format(UnitCategory.convert(input, _from, unit))} ${unit.symbol}',
                    ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildUnitDropdown({
    required String label,
    required Unit value,
    required ValueChanged<Unit> onChanged,
  }) {
    return DropdownButtonFormField<Unit>(
      initialValue: value,
      key: ValueKey('$label-${_category.name}-${value.symbol}'),
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      dropdownColor: AppTheme.secondaryColor,
      items: _category.units
          .map((unit) => DropdownMenuItem(value: unit, child: Text(unit.label)))
          .toList(),
      onChanged: (unit) {
        if (unit != null) onChanged(unit);
      },
    );
  }

  Widget _buildResultRow(String name, String value) {
    return ListTile(
      dense: true,
      title: Text(
        name,
        style: TextStyle(
          fontSize: Responsive.fontSize14,
          color: AppTheme.textSecondary,
        ),
      ),
      trailing: SelectableText(
        value,
        style: TextStyle(
          fontSize: Responsive.fontSize16,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
      ),
    );
  }
}
