import 'package:flutter/foundation.dart';

import 'model_transaction.dart';

enum StatisticsPeriod { all, day, week, month, year, custom }

enum StatisticsType { expense, income }

enum StatisticsSort { newest, oldest, highest, lowest }

/// A calendar month, independent of the length of the month and time of day.
@immutable
class StatisticsMonth implements Comparable<StatisticsMonth> {
  final int year;
  final int month;

  const StatisticsMonth(this.year, this.month)
    : assert(year >= 1),
      assert(month >= 1 && month <= 12);

  factory StatisticsMonth.fromDate(DateTime date) =>
      StatisticsMonth(date.toLocal().year, date.toLocal().month);

  DateTime get start => DateTime(year, month);
  DateTime get nextStart => DateTime(year, month + 1);
  StatisticsMonth get previous =>
      StatisticsMonth.fromDate(DateTime(year, month - 1));

  @override
  int compareTo(StatisticsMonth other) => start.compareTo(other.start);

  @override
  bool operator ==(Object other) =>
      other is StatisticsMonth && year == other.year && month == other.month;

  @override
  int get hashCode => Object.hash(year, month);
}

@immutable
class StatisticsDateRange {
  final DateTime start;
  final DateTime end;

  factory StatisticsDateRange(DateTime start, DateTime end) {
    DateTime localDay(DateTime value) {
      final local = value.toLocal();
      return DateTime(local.year, local.month, local.day);
    }

    final first = localDay(start);
    final last = localDay(end);
    if (last.isBefore(first)) {
      throw ArgumentError('The end date must be on or after the start date.');
    }
    return StatisticsDateRange._(first, last);
  }

  const StatisticsDateRange._(this.start, this.end);
  DateTime get endExclusive => DateTime(end.year, end.month, end.day + 1);
  int get inclusiveDays =>
      DateTime.utc(
        end.year,
        end.month,
        end.day,
      ).difference(DateTime.utc(start.year, start.month, start.day)).inDays +
      1;
}

@immutable
class StatisticsFilter {
  final String spaceId;
  final StatisticsPeriod period;
  final StatisticsType type;
  final StatisticsMonth month;
  final StatisticsDateRange? range;

  const StatisticsFilter({
    this.spaceId = 'all',
    this.period = StatisticsPeriod.month,
    this.type = StatisticsType.expense,
    required this.month,
    this.range,
  });

  StatisticsFilter copyWith({
    String? spaceId,
    StatisticsPeriod? period,
    StatisticsType? type,
    StatisticsMonth? month,
    StatisticsDateRange? range,
  }) => StatisticsFilter(
    spaceId: spaceId ?? this.spaceId,
    period: period ?? this.period,
    type: type ?? this.type,
    month: month ?? this.month,
    range: range ?? this.range,
  );
}

/// Names are display metadata. Identity includes the custom category's scope.
@immutable
class StatisticsCategoryKey {
  final String id;
  final String? scope;

  const StatisticsCategoryKey(this.id, {this.scope});

  @override
  bool operator ==(Object other) =>
      other is StatisticsCategoryKey && id == other.id && scope == other.scope;

  @override
  int get hashCode => Object.hash(id, scope);

  String get stableId => '${scope ?? ''}/$id';
}

@immutable
class StatisticsCategoryTotal {
  final StatisticsCategoryKey key;
  final TransactionModel representative;
  final double amount;

  const StatisticsCategoryTotal({
    required this.key,
    required this.representative,
    required this.amount,
  });

  String get name => representative.categoryName;
}

@immutable
class StatisticsSnapshot {
  final List<TransactionModel> transactions;
  final List<StatisticsCategoryTotal> categories;
  final double total;

  StatisticsSnapshot({
    required List<TransactionModel> transactions,
    required List<StatisticsCategoryTotal> categories,
    required this.total,
  }) : transactions = List.unmodifiable(transactions),
       categories = List.unmodifiable(categories);
}

@immutable
class StatisticsCategoryChange {
  final StatisticsCategoryTotal category;
  final double before;
  final double after;

  const StatisticsCategoryChange({
    required this.category,
    required this.before,
    required this.after,
  });

  double get difference => after - before;
}

@immutable
class StatisticsComparison {
  final StatisticsMonth baselineMonth;
  final StatisticsMonth targetMonth;
  final StatisticsSnapshot baseline;
  final StatisticsSnapshot target;
  final List<StatisticsCategoryChange> changes;

  StatisticsComparison({
    required this.baselineMonth,
    required this.targetMonth,
    required this.baseline,
    required this.target,
    required List<StatisticsCategoryChange> changes,
  }) : changes = List.unmodifiable(changes);

  double get difference => target.total - baseline.total;
  double? get percentage =>
      baseline.total == 0 ? null : difference / baseline.total * 100;
}

@immutable
class StatisticsComparisonMonths {
  final StatisticsMonth baseline;
  final StatisticsMonth target;

  const StatisticsComparisonMonths({
    required this.baseline,
    required this.target,
  });
}
