/// One unit of measurement. Linear units convert through [toBase], a factor
/// to the category's base unit; units with an offset (temperature) supply
/// their own conversion functions.
class Unit {
  const Unit(this.name, this.symbol, this.toBase)
    : _toBaseFn = null,
      _fromBaseFn = null;

  const Unit.custom(
    this.name,
    this.symbol, {
    required double Function(double) toBase,
    required double Function(double) fromBase,
  }) : toBase = 1,
       _toBaseFn = toBase,
       _fromBaseFn = fromBase;

  final String name;
  final String symbol;
  final double toBase;
  final double Function(double)? _toBaseFn;
  final double Function(double)? _fromBaseFn;

  double convertToBase(double value) =>
      _toBaseFn?.call(value) ?? value * toBase;

  double convertFromBase(double value) =>
      _fromBaseFn?.call(value) ?? value / toBase;

  String get label => '$name ($symbol)';
}

class UnitCategory {
  const UnitCategory({
    required this.name,
    required this.units,
    required this.defaultFrom,
    required this.defaultTo,
  });

  final String name;

  final List<Unit> units;
  final int defaultFrom;
  final int defaultTo;

  static double convert(double value, Unit from, Unit to) =>
      to.convertFromBase(from.convertToBase(value));
}

class UnitDefinitions {
  UnitDefinitions._();

  static const double _inch = 0.0254;
  static const double _foot = 0.3048;
  static const double _usGallon = 3.785411784;

  static final List<UnitCategory> categories = [
    const UnitCategory(
      name: 'Length',
      defaultFrom: 4,
      defaultTo: 1,
      units: [
        Unit('Millimeter', 'mm', 0.001),
        Unit('Centimeter', 'cm', 0.01),
        Unit('Meter', 'm', 1),
        Unit('Kilometer', 'km', 1000),
        Unit('Inch', 'in', _inch),
        Unit('Foot', 'ft', _foot),
        Unit('Yard', 'yd', 0.9144),
        Unit('Mile', 'mi', 1609.344),
        Unit('Nautical mile', 'nmi', 1852),
      ],
    ),
    const UnitCategory(
      name: 'Mass',
      defaultFrom: 2,
      defaultTo: 5,
      units: [
        Unit('Milligram', 'mg', 0.000001),
        Unit('Gram', 'g', 0.001),
        Unit('Kilogram', 'kg', 1),
        Unit('Metric ton', 't', 1000),
        Unit('Ounce', 'oz', 0.028349523125),
        Unit('Pound', 'lb', 0.45359237),
        Unit('Stone', 'st', 6.35029318),
      ],
    ),
    UnitCategory(
      name: 'Temperature',
      defaultFrom: 0,
      defaultTo: 1,
      units: [
        const Unit('Celsius', '°C', 1),
        Unit.custom(
          'Fahrenheit',
          '°F',
          toBase: (f) => (f - 32) * 5 / 9,
          fromBase: (c) => c * 9 / 5 + 32,
        ),
        Unit.custom(
          'Kelvin',
          'K',
          toBase: (k) => k - 273.15,
          fromBase: (c) => c + 273.15,
        ),
      ],
    ),
    const UnitCategory(
      name: 'Area',
      defaultFrom: 2,
      defaultTo: 6,
      units: [
        Unit('Square millimeter', 'mm²', 0.000001),
        Unit('Square centimeter', 'cm²', 0.0001),
        Unit('Square meter', 'm²', 1),
        Unit('Hectare', 'ha', 10000),
        Unit('Square kilometer', 'km²', 1000000),
        Unit('Square inch', 'in²', _inch * _inch),
        Unit('Square foot', 'ft²', _foot * _foot),
        Unit('Square yard', 'yd²', 0.83612736),
        Unit('Acre', 'ac', 4046.8564224),
        Unit('Square mile', 'mi²', 2589988.110336),
      ],
    ),
    const UnitCategory(
      name: 'Volume',
      defaultFrom: 1,
      defaultTo: 9,
      units: [
        Unit('Milliliter', 'mL', 0.001),
        Unit('Liter', 'L', 1),
        Unit('Cubic meter', 'm³', 1000),
        Unit('Teaspoon (US)', 'tsp', _usGallon / 768),
        Unit('Tablespoon (US)', 'tbsp', _usGallon / 256),
        Unit('Fluid ounce (US)', 'fl oz', _usGallon / 128),
        Unit('Cup (US)', 'cup', _usGallon / 16),
        Unit('Pint (US)', 'pt', _usGallon / 8),
        Unit('Quart (US)', 'qt', _usGallon / 4),
        Unit('Gallon (US)', 'gal', _usGallon),
        Unit('Gallon (UK)', 'gal UK', 4.54609),
        Unit('Cubic foot', 'ft³', 28.316846592),
      ],
    ),
    const UnitCategory(
      name: 'Speed',
      defaultFrom: 1,
      defaultTo: 2,
      units: [
        Unit('Meter per second', 'm/s', 1),
        Unit('Kilometer per hour', 'km/h', 1 / 3.6),
        Unit('Mile per hour', 'mph', 0.44704),
        Unit('Knot', 'kn', 1852 / 3600),
        Unit('Foot per second', 'ft/s', _foot),
      ],
    ),
    const UnitCategory(
      name: 'Time',
      defaultFrom: 3,
      defaultTo: 2,
      units: [
        Unit('Millisecond', 'ms', 0.001),
        Unit('Second', 's', 1),
        Unit('Minute', 'min', 60),
        Unit('Hour', 'h', 3600),
        Unit('Day', 'd', 86400),
        Unit('Week', 'wk', 604800),
        Unit('Month (avg)', 'mo', 2629800),
        Unit('Year (365.25 d)', 'yr', 31557600),
      ],
    ),
    const UnitCategory(
      name: 'Data',
      defaultFrom: 3,
      defaultTo: 4,
      units: [
        Unit('Bit', 'b', 0.125),
        Unit('Byte', 'B', 1),
        Unit('Kilobyte', 'KB', 1024),
        Unit('Megabyte', 'MB', 1048576),
        Unit('Gigabyte', 'GB', 1073741824),
        Unit('Terabyte', 'TB', 1099511627776),
      ],
    ),
    const UnitCategory(
      name: 'Energy',
      defaultFrom: 3,
      defaultTo: 1,
      units: [
        Unit('Joule', 'J', 1),
        Unit('Kilojoule', 'kJ', 1000),
        Unit('Calorie', 'cal', 4.184),
        Unit('Kilocalorie', 'kcal', 4184),
        Unit('Watt hour', 'Wh', 3600),
        Unit('Kilowatt hour', 'kWh', 3600000),
      ],
    ),
    const UnitCategory(
      name: 'Pressure',
      defaultFrom: 3,
      defaultTo: 2,
      units: [
        Unit('Pascal', 'Pa', 1),
        Unit('Kilopascal', 'kPa', 1000),
        Unit('Bar', 'bar', 100000),
        Unit('PSI', 'psi', 6894.757293168),
        Unit('Atmosphere', 'atm', 101325),
        Unit('mm of mercury', 'mmHg', 133.322387415),
      ],
    ),
    const UnitCategory(
      name: 'Angle',
      defaultFrom: 0,
      defaultTo: 1,
      units: [
        Unit('Degree', '°', 1),
        Unit('Radian', 'rad', 57.29577951308232),
        Unit('Gradian', 'grad', 0.9),
        Unit('Turn', 'turn', 360),
      ],
    ),
  ];
}
