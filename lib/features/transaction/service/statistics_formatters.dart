import 'package:intl/intl.dart';

final _wholeMoney = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);
final _fractionalMoney = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
);

String statisticsMoney(double value) =>
    (value == value.roundToDouble() ? _wholeMoney : _fractionalMoney).format(
      value,
    );

String statisticsPercentage(double value) =>
    '${value.abs().toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '')}%';
