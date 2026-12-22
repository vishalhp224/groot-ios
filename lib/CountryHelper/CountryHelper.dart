import 'dart:ui' as ui;

class CountryHelper {
  static const List<String> supportedCountries = [
    'INDIA',
    'USA',
    'UK',
    'AUS',
    'CANADA',
  ];

  static String getCountry() {
    final String code =
        ui.PlatformDispatcher.instance.locale.countryCode?.toUpperCase() ?? '';

    switch (code) {
      case 'US':
        return 'USA';
      case 'GB':
      case 'UK':
        return 'UK';
      case 'AU':
        return 'AUS';
      case 'CA':
        return 'CANADA';
      case 'IN':
      default:
        return 'INDIA';
    }
  }

  static String formatCountry(String? input) {
    if (input == null || input.trim().isEmpty) return 'INDIA';
    final String upper = input.trim().toUpperCase();

    if (upper == 'USA' || upper == 'US' || upper.contains('UNITED STATES')) {
      return 'USA';
    } else if (upper == 'UK' || upper == 'GB' || upper.contains('UNITED KINGDOM')) {
      return 'UK';
    } else if (upper == 'AUS' || upper == 'AU' || upper.contains('AUSTRALIA')) {
      return 'AUS';
    } else if (upper == 'CANADA' || upper == 'CA') {
      return 'CANADA';
    } else {
      return 'INDIA';
    }
  }

  static String getCurrencySymbol([String? input]) {
    final String formatted = formatCountry(input);

    switch (formatted) {
      case 'USA':
        return '\$';
      case 'UK':
        return '£';
      case 'AUS':
        return '\$'; // or 'A\$'
      case 'CANADA':
        return '\$'; // or 'C\$'
      case 'INDIA':
      default:
        return '₹';
    }
  }

  static String getCurrencyCode([String? input]) {
    final String formatted = formatCountry(input);

    switch (formatted) {
      case 'USA':
        return 'USD';
      case 'UK':
        return 'GBP';
      case 'AUS':
        return 'AUD';
      case 'CANADA':
        return 'CAD';
      case 'INDIA':
      default:
        return 'INR';
    }
  }
}