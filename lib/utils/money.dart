import 'package:intl/intl.dart';

/// The one place money is turned into text. Indian digit grouping, paise
/// shown only when there are any. [compact] is for chart axes.
String formatMoney(num amount, {bool compact = false}) {
  if (compact) {
    return NumberFormat.compactCurrency(locale: 'en_IN', symbol: '₹').format(amount);
  }
  final paise = (amount * 100).round();
  return NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: paise % 100 == 0 ? 0 : 2,
  ).format(paise / 100);
}
