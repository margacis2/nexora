import 'dart:convert';

import 'package:dio/dio.dart';

/// Unit definition inside a [ConverterCategory].
class UnitDef {
  const UnitDef({
    required this.id,
    required this.label,
    required this.symbol,
    required this.toBaseFactor,
  });

  final String id;
  final String label;
  final String symbol;
  /// Multiply a value in this unit by [toBaseFactor] to convert into the
  /// category's canonical base unit (unused for Temperature affine formulas).
  final double toBaseFactor;
}

/// Offline conversion category supporting all 13 engineering/everyday categories.
class ConverterCategory {
  const ConverterCategory({
    required this.id,
    required this.name,
    required this.units,
  });

  final String id;
  final String name;
  final List<UnitDef> units;
}

/// Pure offline unit conversion engine covering 13 categories + optional
/// online currency exchange rates with explicit timestamps.
class ConverterEngine {
  const ConverterEngine._();

  static const List<ConverterCategory> categories = [
    ConverterCategory(
      id: 'length',
      name: 'Length',
      units: [
        UnitDef(id: 'm', label: 'Meter', symbol: 'm', toBaseFactor: 1.0),
        UnitDef(id: 'km', label: 'Kilometer', symbol: 'km', toBaseFactor: 1000.0),
        UnitDef(id: 'cm', label: 'Centimeter', symbol: 'cm', toBaseFactor: 0.01),
        UnitDef(id: 'mm', label: 'Millimeter', symbol: 'mm', toBaseFactor: 0.001),
        UnitDef(id: 'mi', label: 'Mile', symbol: 'mi', toBaseFactor: 1609.344),
        UnitDef(id: 'yd', label: 'Yard', symbol: 'yd', toBaseFactor: 0.9144),
        UnitDef(id: 'ft', label: 'Foot', symbol: 'ft', toBaseFactor: 0.3048),
        UnitDef(id: 'in', label: 'Inch', symbol: 'in', toBaseFactor: 0.0254),
        UnitDef(id: 'nmi', label: 'Nautical Mile', symbol: 'nmi', toBaseFactor: 1852.0),
      ],
    ),
    ConverterCategory(
      id: 'weight',
      name: 'Weight / Mass',
      units: [
        UnitDef(id: 'kg', label: 'Kilogram', symbol: 'kg', toBaseFactor: 1.0),
        UnitDef(id: 'g', label: 'Gram', symbol: 'g', toBaseFactor: 0.001),
        UnitDef(id: 'mg', label: 'Milligram', symbol: 'mg', toBaseFactor: 1e-6),
        UnitDef(id: 't', label: 'Metric Ton', symbol: 't', toBaseFactor: 1000.0),
        UnitDef(id: 'lb', label: 'Pound', symbol: 'lb', toBaseFactor: 0.45359237),
        UnitDef(id: 'oz', label: 'Ounce', symbol: 'oz', toBaseFactor: 0.028349523125),
      ],
    ),
    ConverterCategory(
      id: 'temperature',
      name: 'Temperature',
      units: [
        UnitDef(id: 'c', label: 'Celsius', symbol: '°C', toBaseFactor: 1),
        UnitDef(id: 'f', label: 'Fahrenheit', symbol: '°F', toBaseFactor: 1),
        UnitDef(id: 'k', label: 'Kelvin', symbol: 'K', toBaseFactor: 1),
        UnitDef(id: 'r', label: 'Rankine', symbol: '°R', toBaseFactor: 1),
      ],
    ),
    ConverterCategory(
      id: 'area',
      name: 'Area',
      units: [
        UnitDef(id: 'm2', label: 'Square Meter', symbol: 'm²', toBaseFactor: 1.0),
        UnitDef(id: 'km2', label: 'Square Kilometer', symbol: 'km²', toBaseFactor: 1e6),
        UnitDef(id: 'ha', label: 'Hectare', symbol: 'ha', toBaseFactor: 10000.0),
        UnitDef(id: 'acre', label: 'Acre', symbol: 'ac', toBaseFactor: 4046.8564224),
        UnitDef(id: 'ft2', label: 'Square Foot', symbol: 'ft²', toBaseFactor: 0.09290304),
        UnitDef(id: 'in2', label: 'Square Inch', symbol: 'in²', toBaseFactor: 0.00064516),
      ],
    ),
    ConverterCategory(
      id: 'volume',
      name: 'Volume',
      units: [
        UnitDef(id: 'l', label: 'Liter', symbol: 'L', toBaseFactor: 1.0),
        UnitDef(id: 'ml', label: 'Milliliter', symbol: 'mL', toBaseFactor: 0.001),
        UnitDef(id: 'm3', label: 'Cubic Meter', symbol: 'm³', toBaseFactor: 1000.0),
        UnitDef(id: 'gal', label: 'US Gallon', symbol: 'gal', toBaseFactor: 3.785411784),
        UnitDef(id: 'qt', label: 'US Quart', symbol: 'qt', toBaseFactor: 0.946352946),
        UnitDef(id: 'cup', label: 'US Cup', symbol: 'cup', toBaseFactor: 0.2365882365),
        UnitDef(id: 'floz', label: 'US Fluid Ounce', symbol: 'fl oz', toBaseFactor: 0.0295735295625),
      ],
    ),
    ConverterCategory(
      id: 'speed',
      name: 'Speed',
      units: [
        UnitDef(id: 'mps', label: 'Meters/second', symbol: 'm/s', toBaseFactor: 1.0),
        UnitDef(id: 'kph', label: 'Kilometers/hour', symbol: 'km/h', toBaseFactor: 1 / 3.6),
        UnitDef(id: 'mph', label: 'Miles/hour', symbol: 'mph', toBaseFactor: 0.44704),
        UnitDef(id: 'kn', label: 'Knot', symbol: 'kn', toBaseFactor: 0.5144444444444445),
      ],
    ),
    ConverterCategory(
      id: 'time',
      name: 'Time',
      units: [
        UnitDef(id: 's', label: 'Second', symbol: 's', toBaseFactor: 1.0),
        UnitDef(id: 'ms', label: 'Millisecond', symbol: 'ms', toBaseFactor: 0.001),
        UnitDef(id: 'min', label: 'Minute', symbol: 'min', toBaseFactor: 60.0),
        UnitDef(id: 'hr', label: 'Hour', symbol: 'h', toBaseFactor: 3600.0),
        UnitDef(id: 'day', label: 'Day', symbol: 'd', toBaseFactor: 86400.0),
        UnitDef(id: 'wk', label: 'Week', symbol: 'wk', toBaseFactor: 604800.0),
      ],
    ),
    ConverterCategory(
      id: 'storage',
      name: 'Digital Storage',
      units: [
        UnitDef(id: 'B', label: 'Byte', symbol: 'B', toBaseFactor: 1.0),
        UnitDef(id: 'KB', label: 'Kilobyte (1000)', symbol: 'KB', toBaseFactor: 1000.0),
        UnitDef(id: 'KiB', label: 'Kibibyte (1024)', symbol: 'KiB', toBaseFactor: 1024.0),
        UnitDef(id: 'MB', label: 'Megabyte (1000²)', symbol: 'MB', toBaseFactor: 1e6),
        UnitDef(id: 'MiB', label: 'Mebibyte (1024²)', symbol: 'MiB', toBaseFactor: 1048576.0),
        UnitDef(id: 'GB', label: 'Gigabyte (1000³)', symbol: 'GB', toBaseFactor: 1e9),
        UnitDef(id: 'GiB', label: 'Gibibyte (1024³)', symbol: 'GiB', toBaseFactor: 1073741824.0),
        UnitDef(id: 'TB', label: 'Terabyte (1000⁴)', symbol: 'TB', toBaseFactor: 1e12),
      ],
    ),
    ConverterCategory(
      id: 'datarate',
      name: 'Data Transfer Rate',
      units: [
        UnitDef(id: 'bps', label: 'Bits/second', symbol: 'bps', toBaseFactor: 1.0),
        UnitDef(id: 'kbps', label: 'Kilobits/second', symbol: 'kbps', toBaseFactor: 1000.0),
        UnitDef(id: 'mbps', label: 'Megabits/second', symbol: 'Mbps', toBaseFactor: 1e6),
        UnitDef(id: 'gbps', label: 'Gigabits/second', symbol: 'Gbps', toBaseFactor: 1e9),
        UnitDef(id: 'MBps', label: 'Megabytes/second', symbol: 'MB/s', toBaseFactor: 8e6),
      ],
    ),
    ConverterCategory(
      id: 'pressure',
      name: 'Pressure',
      units: [
        UnitDef(id: 'pa', label: 'Pascal', symbol: 'Pa', toBaseFactor: 1.0),
        UnitDef(id: 'kpa', label: 'Kilopascal', symbol: 'kPa', toBaseFactor: 1000.0),
        UnitDef(id: 'bar', label: 'Bar', symbol: 'bar', toBaseFactor: 100000.0),
        UnitDef(id: 'atm', label: 'Atmosphere', symbol: 'atm', toBaseFactor: 101325.0),
        UnitDef(id: 'psi', label: 'PSI', symbol: 'psi', toBaseFactor: 6894.757293168361),
      ],
    ),
    ConverterCategory(
      id: 'energy',
      name: 'Energy',
      units: [
        UnitDef(id: 'j', label: 'Joule', symbol: 'J', toBaseFactor: 1.0),
        UnitDef(id: 'kj', label: 'Kilojoule', symbol: 'kJ', toBaseFactor: 1000.0),
        UnitDef(id: 'cal', label: 'Calorie (th)', symbol: 'cal', toBaseFactor: 4.184),
        UnitDef(id: 'kcal', label: 'Kilocalorie', symbol: 'kcal', toBaseFactor: 4184.0),
        UnitDef(id: 'wh', label: 'Watt-hour', symbol: 'Wh', toBaseFactor: 3600.0),
        UnitDef(id: 'kwh', label: 'Kilowatt-hour', symbol: 'kWh', toBaseFactor: 3600000.0),
      ],
    ),
    ConverterCategory(
      id: 'power',
      name: 'Power',
      units: [
        UnitDef(id: 'w', label: 'Watt', symbol: 'W', toBaseFactor: 1.0),
        UnitDef(id: 'kw', label: 'Kilowatt', symbol: 'kW', toBaseFactor: 1000.0),
        UnitDef(id: 'mw', label: 'Megawatt', symbol: 'MW', toBaseFactor: 1e6),
        UnitDef(id: 'hp', label: 'Mechanical Horsepower', symbol: 'hp', toBaseFactor: 745.6998715822702),
      ],
    ),
    ConverterCategory(
      id: 'angle',
      name: 'Angle',
      units: [
        UnitDef(id: 'deg', label: 'Degree', symbol: '°', toBaseFactor: 1.0),
        UnitDef(id: 'rad', label: 'Radian', symbol: 'rad', toBaseFactor: 57.29577951308232),
        UnitDef(id: 'grad', label: 'Gradian', symbol: 'grad', toBaseFactor: 0.9),
        UnitDef(id: 'turn', label: 'Turn / Revolution', symbol: 'rev', toBaseFactor: 360.0),
      ],
    ),
  ];

  /// Converts [value] from [fromUnitId] to [toUnitId] inside [categoryId].
  static double convert({
    required String categoryId,
    required String fromUnitId,
    required String toUnitId,
    required double value,
  }) {
    if (fromUnitId == toUnitId) return value;
    if (categoryId == 'temperature') {
      return _convertTemperature(fromUnitId, toUnitId, value);
    }
    final cat = categories.firstWhere((c) => c.id == categoryId);
    final fromUnit = cat.units.firstWhere((u) => u.id == fromUnitId);
    final toUnit = cat.units.firstWhere((u) => u.id == toUnitId);
    final baseValue = value * fromUnit.toBaseFactor;
    return baseValue / toUnit.toBaseFactor;
  }

  static double _convertTemperature(String from, String to, double val) {
    final celsius = switch (from) {
      'c' => val,
      'f' => (val - 32.0) * 5.0 / 9.0,
      'k' => val - 273.15,
      'r' => (val - 491.67) * 5.0 / 9.0,
      _ => throw ArgumentError('Unknown temperature unit: $from'),
    };
    return switch (to) {
      'c' => celsius,
      'f' => (celsius * 9.0 / 5.0) + 32.0,
      'k' => celsius + 273.15,
      'r' => (celsius + 273.15) * 9.0 / 5.0,
      _ => throw ArgumentError('Unknown temperature unit: $to'),
    };
  }

  /// Fetches optional live ECB exchange rates via Frankfurter open API.
  /// Always preserves explicit [date] timestamp so callers never misrepresent
  /// cached or historical rates as live.
  static Future<({String date, Map<String, double> rates})>
      fetchOnlineCurrencyRates({String base = 'USD'}) async {
    final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8)));
    final res = await dio.get<dynamic>(
      'https://api.frankfurter.app/latest',
      queryParameters: {'from': base},
    );
    final map = res.data is String
        ? jsonDecode(res.data as String) as Map<String, dynamic>
        : res.data as Map<String, dynamic>;
    final rawRates = (map['rates'] as Map<String, dynamic>?) ?? const {};
    final parsedRates = <String, double>{
      base: 1.0,
      for (final e in rawRates.entries) e.key: (e.value as num).toDouble(),
    };
    return (
      date: (map['date'] as String?) ?? DateTime.now().toIso8601String(),
      rates: parsedRates,
    );
  }

  /// Performs a unit+value swap: computes converted output (`from -> to`), swaps
  /// units, and returns the converted value as the new input (`newFrom`, `newTo`,
  /// `newInputValue`). Round-tripping twice preserves the original value/units.
  static ({String fromUnitId, String toUnitId, double value}) swapUnitAndValue({
    required String categoryId,
    required String fromUnitId,
    required String toUnitId,
    required double inputValue,
  }) {
    final output = convert(
      categoryId: categoryId,
      fromUnitId: fromUnitId,
      toUnitId: toUnitId,
      value: inputValue,
    );
    return (
      fromUnitId: toUnitId,
      toUnitId: fromUnitId,
      value: output,
    );
  }

  /// Converts [amount] between currencies using [rates] relative to common base
  /// and swaps `(fromCode, toCode, amount -> converted)`.
  static double convertCurrency({
    required double amount,
    required String fromCode,
    required String toCode,
    required Map<String, double> rates,
  }) {
    if (fromCode == toCode) return amount;
    final fromRate = rates[fromCode];
    final toRate = rates[toCode];
    if (fromRate == null || toRate == null || fromRate <= 0) {
      throw ArgumentError('Unsupported currency pair $fromCode -> $toCode');
    }
    return (amount / fromRate) * toRate;
  }

  static ({String fromCode, String toCode, double amount})
      swapCurrencyAndAmount({
    required double amount,
    required String fromCode,
    required String toCode,
    required Map<String, double> rates,
  }) {
    final output = convertCurrency(
      amount: amount,
      fromCode: fromCode,
      toCode: toCode,
      rates: rates,
    );
    return (
      fromCode: toCode,
      toCode: fromCode,
      amount: output,
    );
  }

  static const List<CurrencyInfo> currencies = [
    CurrencyInfo('USD', 'US Dollar', '🇺🇸', 1.0),
    CurrencyInfo('EUR', 'Euro', '🇪🇺', 0.92),
    CurrencyInfo('INR', 'Indian Rupee', '🇮🇳', 84.5),
    CurrencyInfo('GBP', 'British Pound', '🇬🇧', 0.79),
    CurrencyInfo('JPY', 'Japanese Yen', '🇯🇵', 150.0),
    CurrencyInfo('CAD', 'Canadian Dollar', '🇨🇦', 1.40),
    CurrencyInfo('AUD', 'Australian Dollar', '🇦🇺', 1.54),
    CurrencyInfo('CHF', 'Swiss Franc', '🇨🇭', 0.88),
    CurrencyInfo('CNY', 'Chinese Yuan', '🇨🇳', 7.25),
    CurrencyInfo('SGD', 'Singapore Dollar', '🇸🇬', 1.34),
    CurrencyInfo('AED', 'UAE Dirham', '🇦🇪', 3.6725),
    CurrencyInfo('SAR', 'Saudi Riyal', '🇸🇦', 3.75),
    CurrencyInfo('KRW', 'South Korean Won', '🇰🇷', 1400.0),
    CurrencyInfo('BRL', 'Brazilian Real', '🇧🇷', 5.80),
    CurrencyInfo('MXN', 'Mexican Peso', '🇲🇽', 20.2),
    CurrencyInfo('ZAR', 'South African Rand', '🇿🇦', 18.0),
    CurrencyInfo('SEK', 'Swedish Krona', '🇸🇪', 10.9),
    CurrencyInfo('NOK', 'Norwegian Krone', '🇳🇴', 11.0),
    CurrencyInfo('DKK', 'Danish Krone', '🇩🇰', 6.86),
    CurrencyInfo('NZD', 'New Zealand Dollar', '🇳🇿', 1.69),
    CurrencyInfo('HKD', 'Hong Kong Dollar', '🇭🇰', 7.78),
    CurrencyInfo('TRY', 'Turkish Lira', '🇹🇷', 34.6),
    CurrencyInfo('PLN', 'Polish Zloty', '🇵🇱', 4.05),
    CurrencyInfo('THB', 'Thai Baht', '🇹🇭', 34.4),
    CurrencyInfo('IDR', 'Indonesian Rupiah', '🇮🇩', 15850.0),
    CurrencyInfo('MYR', 'Malaysian Ringgit', '🇲🇾', 4.46),
    CurrencyInfo('PHP', 'Philippine Peso', '🇵🇭', 58.6),
    CurrencyInfo('ILS', 'Israeli New Shekel', '🇮🇱', 3.65),
    CurrencyInfo('CZK', 'Czech Koruna', '🇨🇿', 23.4),
    CurrencyInfo('HUF', 'Hungarian Forint', '🇭🇺', 388.0),
    CurrencyInfo('RON', 'Romanian Leu', '🇷🇴', 4.58),
    CurrencyInfo('ISK', 'Icelandic Krona', '🇮🇸', 138.0),
  ];

  static const List<String> defaultPinnedCurrencies = [
    'USD',
    'EUR',
    'INR',
    'GBP',
  ];

  static const String offlineSeedDate = '2026-12-09 (Offline Reference)';

  static Map<String, double> get offlineSeedRates => {
        for (final c in currencies) c.code: c.fallbackUsdRate,
      };

  static CurrencyInfo? currencyByCode(String code) {
    for (final c in currencies) {
      if (c.code == code) return c;
    }
    return null;
  }
}

class CurrencyInfo {
  const CurrencyInfo(this.code, this.name, this.flag, this.fallbackUsdRate);

  final String code;
  final String name;
  final String flag;
  final double fallbackUsdRate;
}
