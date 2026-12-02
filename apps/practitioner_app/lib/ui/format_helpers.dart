import 'dart:ui';
import 'package:intl/intl.dart';
import 'shadcn_ui.dart';

const currencyOptions = <ShadSelectOption<String>>[
  ShadSelectOption(value: 'USD', label: 'USD (\$)', sublabel: 'US Dollar'),
  ShadSelectOption(value: 'INR', label: 'INR (₹)', sublabel: 'Indian Rupee'),
  ShadSelectOption(value: 'EUR', label: 'EUR (€)', sublabel: 'Euro'),
  ShadSelectOption(value: 'GBP', label: 'GBP (£)', sublabel: 'British Pound'),
  ShadSelectOption(value: 'AED', label: 'AED (د.إ)', sublabel: 'UAE Dirham'),
  ShadSelectOption(value: 'SAR', label: 'SAR (﷼)', sublabel: 'Saudi Riyal'),
  ShadSelectOption(value: 'CAD', label: 'CAD (CA\$)', sublabel: 'Canadian Dollar'),
  ShadSelectOption(value: 'AUD', label: 'AUD (A\$)', sublabel: 'Australian Dollar'),
  ShadSelectOption(value: 'SGD', label: 'SGD (S\$)', sublabel: 'Singapore Dollar'),
  ShadSelectOption(value: 'JPY', label: 'JPY (¥)', sublabel: 'Japanese Yen'),
];

String currencySymbol(String? code) {
  switch ((code ?? 'USD').toUpperCase()) {
    case 'USD':
      return '\$';
    case 'INR':
      return '₹';
    case 'EUR':
      return '€';
    case 'GBP':
      return '£';
    case 'JPY':
    case 'CNY':
      return '¥';
    case 'CAD':
      return 'CA\$';
    case 'AUD':
      return 'A\$';
    case 'SGD':
      return 'S\$';
    case 'AED':
      return 'AED ';
    case 'SAR':
      return 'SAR ';
    default:
      return '${(code ?? 'USD').toUpperCase()} ';
  }
}

String formatCurrency(num amount, String? code) {
  final sym = currencySymbol(code);
  final formatted = amount % 1 == 0 ? amount.toStringAsFixed(0) : amount.toStringAsFixed(2);
  return '$sym$formatted';
}

String detectDeviceCurrency() {
  final now = DateTime.now();
  if (now.timeZoneOffset == const Duration(hours: 5, minutes: 30) ||
      now.timeZoneName.toUpperCase() == 'IST') {
    return 'INR';
  }
  final country = PlatformDispatcher.instance.locale.countryCode?.toUpperCase();
  switch (country) {
    case 'IN':
      return 'INR';
    case 'GB':
      return 'GBP';
    case 'AE':
      return 'AED';
    case 'SA':
      return 'SAR';
    case 'CA':
      return 'CAD';
    case 'AU':
      return 'AUD';
    case 'SG':
      return 'SGD';
    case 'JP':
      return 'JPY';
    case 'DE':
    case 'FR':
    case 'ES':
    case 'IT':
    case 'NL':
      return 'EUR';
    default:
      return 'USD';
  }
}

String detectDeviceDateFormat() {
  final now = DateTime.now();
  if (now.timeZoneOffset == const Duration(hours: 5, minutes: 30) ||
      now.timeZoneName.toUpperCase() == 'IST') {
    return 'dd/MM/yyyy';
  }
  final country = PlatformDispatcher.instance.locale.countryCode?.toUpperCase();
  if (country == 'US') return 'MM/dd/yyyy';
  if (const {'IN', 'GB', 'AU', 'AE', 'SA', 'SG', 'FR', 'DE'}.contains(country)) {
    return 'dd/MM/yyyy';
  }
  return 'MMM d, yyyy';
}

String formatDisplayDate(String rawDate, String pattern) {
  final dt = DateTime.tryParse(rawDate);
  if (dt == null) return rawDate;
  try {
    return DateFormat(pattern).format(dt);
  } catch (_) {
    return rawDate;
  }
}

String formatDisplayTime(String hhmm, String timeFormat) {
  final parts = hhmm.split(':');
  if (parts.length < 2) return hhmm;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return hhmm;
  if (timeFormat == '24h') {
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }
  final period = h >= 12 ? 'PM' : 'AM';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:${m.toString().padLeft(2, '0')} $period';
}
