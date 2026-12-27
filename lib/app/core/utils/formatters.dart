import 'package:intl/intl.dart';

/// Money is stored in paise everywhere in the backend; format it for display.
final NumberFormat _inr = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);

String formatMoney(num paise) => _inr.format((paise / 100).round());

String formatRupees(num rupees) => _inr.format(rupees);

/// 1500 -> 1.5k, 12000 -> 12k
String formatCount(int value) {
  if (value >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(value % 1000000 == 0 ? 0 : 1)}M';
  }
  if (value >= 1000) {
    return '${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 1)}k';
  }
  return '$value';
}
