import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../home/view_model/view_model_group.dart';
import '../model/model_statistics.dart';
import '../model/model_transaction.dart';
import '../service/statistics_formatters.dart';
import 'view_model_statistics.dart';

enum ComparisonDirection { same, higher, lower }

enum ComparisonTone { neutral, positive, negative }

/// Comparison labels and scales are derived once when their providers change.
final statisticsComparisonPresentationProvider =
    Provider.autoDispose<AsyncValue<StatisticsComparisonPresentation>>((ref) {
      final comparison = ref.watch(statisticsCustomComparisonProvider);
      final type = ref.watch(
        statisticsFilterProvider.select((value) => value.type),
      );
      final today = ref.watch(statisticsTodayProvider);
      final groups = ref.watch(userGroupsStreamProvider).asData?.value ?? [];
      return comparison.whenData(
        (data) => StatisticsComparisonPresentation(
          comparison: data,
          type: type,
          today: today,
          spaceNames: {for (final group in groups) group.id: group.name},
        ),
      );
    });

@immutable
class ComparisonChangePresentation {
  final ComparisonDirection direction;
  final ComparisonTone tone;
  final String amount;
  final String qualifier;
  final String status;
  final String categoryLabel;

  factory ComparisonChangePresentation({
    required double before,
    required double after,
    required StatisticsType type,
  }) {
    final difference = after - before;
    final same = difference.abs() < .005;
    final higher = difference > 0;
    final expense = type == StatisticsType.expense;
    final direction = same
        ? ComparisonDirection.same
        : higher
        ? ComparisonDirection.higher
        : ComparisonDirection.lower;
    final tone = same
        ? ComparisonTone.neutral
        : (expense ? !higher : higher)
        ? ComparisonTone.positive
        : ComparisonTone.negative;
    final moreOrLess = higher ? 'more' : 'less';
    final amount = statisticsMoney(same ? after : difference.abs());
    final status = same
        ? (expense ? 'Same spending' : 'Same amount received')
        : before == 0
        ? (expense ? 'New spending' : 'New income')
        : '${statisticsPercentage(difference / before * 100)} '
              '${higher ? 'higher' : 'lower'} ${expense ? 'spending' : 'income'}';
    return ComparisonChangePresentation._(
      direction: direction,
      tone: tone,
      amount: amount,
      qualifier: same
          ? 'each month'
          : '$moreOrLess ${expense ? 'spent' : 'received'}',
      status: status,
      categoryLabel: same ? 'No change' : '$amount $moreOrLess',
    );
  }

  const ComparisonChangePresentation._({
    required this.direction,
    required this.tone,
    required this.amount,
    required this.qualifier,
    required this.status,
    required this.categoryLabel,
  });
}

@immutable
class ComparisonMonthPresentation {
  final StatisticsMonth month;
  final String pickerLabel;
  final String label;
  final String periodLabel;
  final String dates;
  final String status;
  final String amount;
  final double fraction;
  final bool inProgress;

  ComparisonMonthPresentation({
    required this.month,
    required double total,
    required double maximum,
    required DateTime today,
  }) : pickerLabel = DateFormat('MMM yyyy').format(month.start),
       label = DateFormat('MMMM yyyy').format(month.start),
       inProgress = month == StatisticsMonth.fromDate(today),
       periodLabel =
           '${DateFormat('MMMM yyyy').format(month.start)}'
           '${month == StatisticsMonth.fromDate(today) ? ' · so far' : ''}',
       dates =
           '1–${month == StatisticsMonth.fromDate(today) ? today.day : month.nextStart.subtract(const Duration(days: 1)).day} '
           '${DateFormat('MMM yyyy').format(month.start)}',
       status = month == StatisticsMonth.fromDate(today)
           ? 'In progress'
           : 'Full month',
       amount = statisticsMoney(total),
       fraction = maximum == 0 ? 0 : (total / maximum).clamp(0, 1);
}

@immutable
class ComparisonCategoryPresentation {
  final StatisticsCategoryKey key;
  final TransactionModel category;
  final String name;
  final String beforeAmount;
  final String afterAmount;
  final double beforeFraction;
  final double afterFraction;
  final ComparisonChangePresentation change;

  ComparisonCategoryPresentation({
    required StatisticsCategoryChange source,
    required this.name,
    required StatisticsType type,
  }) : key = source.category.key,
       category = source.category.representative,
       beforeAmount = statisticsMoney(source.before),
       afterAmount = statisticsMoney(source.after),
       beforeFraction = _fraction(source.before, source),
       afterFraction = _fraction(source.after, source),
       change = ComparisonChangePresentation(
         before: source.before,
         after: source.after,
         type: type,
       );

  static double _fraction(double value, StatisticsCategoryChange change) {
    final maximum = math.max(change.before, change.after);
    return maximum == 0 ? 0 : (value / maximum).clamp(0, 1);
  }
}

@immutable
class StatisticsComparisonPresentation {
  final ComparisonMonthPresentation baseline;
  final ComparisonMonthPresentation target;
  final ComparisonChangePresentation change;
  final String contextLabel;
  final String note;
  final String? inProgressNote;
  final List<ComparisonCategoryPresentation> categories;

  factory StatisticsComparisonPresentation({
    required StatisticsComparison comparison,
    required StatisticsType type,
    required DateTime today,
    Map<String, String> spaceNames = const {},
  }) {
    final maximum = math.max(
      comparison.baseline.total,
      comparison.target.total,
    );
    final baseline = ComparisonMonthPresentation(
      month: comparison.baselineMonth,
      total: comparison.baseline.total,
      maximum: maximum,
      today: today,
    );
    final target = ComparisonMonthPresentation(
      month: comparison.targetMonth,
      total: comparison.target.total,
      maximum: maximum,
      today: today,
    );
    final change = ComparisonChangePresentation(
      before: comparison.baseline.total,
      after: comparison.target.total,
      type: type,
    );
    final counts = <String, int>{};
    for (final row in comparison.changes) {
      counts.update(row.category.name, (value) => value + 1, ifAbsent: () => 1);
    }
    final current = StatisticsMonth.fromDate(today);
    return StatisticsComparisonPresentation._(
      baseline: baseline,
      target: target,
      change: change,
      contextLabel: comparison.baselineMonth.year == comparison.targetMonth.year
          ? '${DateFormat('MMMM').format(target.month.start)} vs '
                '${DateFormat('MMMM').format(baseline.month.start)} · ${target.month.year}'
          : '${target.label} vs ${baseline.label}',
      note: change.direction == ComparisonDirection.same
          ? 'Both selected months have the same total.'
          : comparison.baseline.total == 0
          ? 'No recorded ${type == StatisticsType.expense ? 'expenses' : 'income'} in ${baseline.label}.'
          : '${target.label}${target.inProgress ? ' so far' : ''} compared with '
                '${baseline.label}${baseline.inProgress ? ' so far' : '’s full month'}.',
      inProgressNote: baseline.inProgress || target.inProgress
          ? '${DateFormat('MMMM').format(current.start)} includes 1–${today.day} '
                '${DateFormat('MMM').format(current.start)} only. Completed months include the full month.'
          : null,
      categories: List.unmodifiable(
        comparison.changes.map((row) {
          final scope = row.category.key.scope;
          final scopeName = scope == null
              ? 'Personal'
              : spaceNames[scope] ?? 'Group';
          return ComparisonCategoryPresentation(
            source: row,
            name:
                '${row.category.name}${counts[row.category.name]! > 1 ? ' · $scopeName' : ''}',
            type: type,
          );
        }),
      ),
    );
  }

  const StatisticsComparisonPresentation._({
    required this.baseline,
    required this.target,
    required this.change,
    required this.contextLabel,
    required this.note,
    required this.inProgressNote,
    required this.categories,
  });
}
