import 'package:flutter_test/flutter_test.dart';
import 'package:notes_app/core/utils/expression_evaluator.dart';
import 'package:notes_app/core/utils/number_formatter.dart';
import 'package:notes_app/core/utils/unit_definitions.dart';

void main() {
  group('ExpressionEvaluator', () {
    double? eval(String e) => ExpressionEvaluator.tryEvaluate(e);

    test('basic arithmetic and precedence', () {
      expect(eval('2+3×4'), 14);
      expect(eval('(2+3)×4'), 20);
      expect(eval('10÷4'), 2.5);
      expect(eval('−5+2'), -3);
      expect(eval('6×−2'), -12);
    });

    test('percent', () {
      expect(eval('50%'), 0.5);
      expect(eval('200+10%'), 220);
      expect(eval('200−25%'), 150);
      expect(eval('200×10%'), 20);
    });

    test('incomplete input returns null', () {
      expect(eval('2+'), isNull);
      expect(eval('(2+3'), isNull);
      expect(eval(''), isNull);
    });
  });

  group('NumberFormatter', () {
    test('formats cleanly', () {
      expect(NumberFormatter.format(0.1 + 0.2), '0.3');
      expect(NumberFormatter.format(14), '14');
      expect(NumberFormatter.format(2.5), '2.5');
      expect(NumberFormatter.format(1e20), '1e20');
    });
  });

  group('Units', () {
    Unit unit(String category, String symbol) => UnitDefinitions.categories
        .firstWhere((c) => c.name == category)
        .units
        .firstWhere((u) => u.symbol == symbol);

    test('length, mass, temperature', () {
      expect(
        UnitCategory.convert(1, unit('Length', 'ft'), unit('Length', 'cm')),
        closeTo(30.48, 1e-9),
      );
      expect(
        UnitCategory.convert(1, unit('Mass', 'kg'), unit('Mass', 'lb')),
        closeTo(2.20462262, 1e-6),
      );
      expect(
        UnitCategory.convert(
          100,
          unit('Temperature', '°C'),
          unit('Temperature', '°F'),
        ),
        closeTo(212, 1e-9),
      );
      expect(
        UnitCategory.convert(
          32,
          unit('Temperature', '°F'),
          unit('Temperature', 'K'),
        ),
        closeTo(273.15, 1e-9),
      );
    });

    test('every category has valid defaults', () {
      for (final c in UnitDefinitions.categories) {
        expect(c.defaultFrom, lessThan(c.units.length), reason: c.name);
        expect(c.defaultTo, lessThan(c.units.length), reason: c.name);
      }
    });
  });
}
