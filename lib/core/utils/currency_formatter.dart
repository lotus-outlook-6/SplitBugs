import 'package:intl/intl.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';

/// Derives currency symbol and number grouping format (Indian vs International)
/// automatically from the active user's registered phone country code.
class CurrencyFormatter {
  CurrencyFormatter._();

  static String get userPhone => StorageService.getString('user_phone') ?? '';

  /// Extracts dial code prefix such as `+91` or `+1` from `user_phone`.
  static String get countryCode {
    final trimmed = userPhone.trim();
    if (trimmed.isEmpty) return '+91';
    final match = RegExp(r'^(\+\d{1,4})').firstMatch(trimmed);
    return match?.group(1) ?? '+91';
  }

  static bool get isIndianStandard => countryCode == '+91';

  /// Default group currency label matching `CreateGroupScreen._currencies`.
  static String defaultCurrencyLabelForUser() {
    switch (countryCode) {
      case '+1':
        return 'USD (\$)';
      case '+44':
        return 'GBP (£)';
      case '+49':
      case '+33':
      case '+39':
      case '+34':
        return 'EUR (€)';
      case '+61':
        return 'AUD (\$)';
      case '+81':
        return 'JPY (¥)';
      case '+91':
      default:
        return 'INR (₹)';
    }
  }

  static String defaultSymbolForUser() {
    switch (countryCode) {
      case '+1':
      case '+61':
        return '\$';
      case '+44':
        return '£';
      case '+49':
      case '+33':
      case '+39':
      case '+34':
        return '€';
      case '+81':
        return '¥';
      case '+91':
      default:
        return '₹';
    }
  }

  static String extractSymbol(String currencyLabelOrSymbol) {
    if (currencyLabelOrSymbol.contains('AUD') || currencyLabelOrSymbol.contains('A\$')) {
      return 'A\$';
    }
    if (currencyLabelOrSymbol.contains('CAD') || currencyLabelOrSymbol.contains('C\$')) {
      return 'C\$';
    }
    if (currencyLabelOrSymbol.contains('₹')) return '₹';
    if (currencyLabelOrSymbol.contains('£')) return '£';
    if (currencyLabelOrSymbol.contains('€')) return '€';
    if (currencyLabelOrSymbol.contains('¥')) return '¥';
    if (currencyLabelOrSymbol.contains('\$')) return '\$';
    return defaultSymbolForUser();
  }

  /// Formats [amount] using Indian numbering (`1,00,000.00`) when user's phone
  /// is `+91` (and currency is INR / unspecified), and International numbering (`100,000.00`) otherwise.
  static String format(
    double amount, {
    String? symbol,
    bool includeSymbol = true,
  }) {
    final effectiveSymbol = symbol ?? defaultSymbolForUser();
    final useIndian = isIndianStandard && (symbol == null || effectiveSymbol == '₹');
    final formatter = NumberFormat(
      useIndian ? '#,##,##0.00' : '#,##0.00',
      useIndian ? 'en_IN' : 'en_US',
    );
    final formatted = formatter.format(amount.abs());
    final prefix = amount < 0 ? '-' : '';
    return includeSymbol ? '$prefix$effectiveSymbol$formatted' : '$prefix$formatted';
  }
}
