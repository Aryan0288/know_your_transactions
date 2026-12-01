import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:know_your_expenses/features/transaction/model/model_statistics.dart';
import 'package:know_your_expenses/features/transaction/service/statistics_calculator.dart';
import 'package:know_your_expenses/features/transaction/view_model/view_model_statistics.dart';
import 'statistics_calculator_test.dart' show statsTransaction;

void main() {
  final calculator = StatisticsCalculator(
    defaultCategoryIds: {'food', 'self_transfer'},
  );
  final today = DateTime(2026, 11, 19, 12);
  const base = StatisticsFilter(month: StatisticsMonth(2026, 11));

  test(
    'Custom range includes the complete start and end days across months',
    () {
      final range = StatisticsDateRange(
        DateTime(2026, 8, 15, 15),
        DateTime(2026, 10, 15, 9),
      );
      final result = calculator.calculate(
        [
          statsTransaction('before', date: DateTime(2026, 8, 14, 23, 59)),
          statsTransaction('start', date: DateTime(2026, 8, 15)),
          statsTransaction('middle', date: DateTime(2026, 9, 20)),
          statsTransaction('last', date: DateTime(2026, 10, 15, 23, 59, 59)),
          statsTransaction('after', date: DateTime(2026, 10, 16)),
        ],
        base.copyWith(period: StatisticsPeriod.custom, range: range),
        today,
      );
      expect(result.transactions.map((t) => t.id), ['start', 'middle', 'last']);
      expect(result.total, 300);
      expect(range.inclusiveDays, 62);
    },
  );

  test('Same-day, leap-day and year-crossing ranges count calendar dates', () {
    expect(
      StatisticsDateRange(
        DateTime(2026, 11, 19),
        DateTime(2026, 11, 19, 23),
      ).inclusiveDays,
      1,
    );
    expect(
      StatisticsDateRange(
        DateTime(2024, 2, 28),
        DateTime(2024, 3, 1),
      ).inclusiveDays,
      3,
    );
    expect(
      StatisticsDateRange(
        DateTime(2025, 12, 31),
        DateTime(2026, 1, 1),
      ).inclusiveDays,
      2,
    );
    expect(
      () => StatisticsDateRange(DateTime(2026, 10, 16), DateTime(2026, 10, 15)),
      throwsArgumentError,
    );
  });

  test(
    'Range calculation retains space/type rules and excludes self transfers and future days',
    () {
      final filter = base.copyWith(
        period: StatisticsPeriod.custom,
        range: StatisticsDateRange(
          DateTime(2026, 11, 1),
          DateTime(2026, 12, 31),
        ),
        spaceId: 'home',
        type: StatisticsType.income,
      );
      final result = calculator.calculate(
        [
          statsTransaction('right', group: 'home', expense: false),
          statsTransaction('other-space', group: 'trip', expense: false),
          statsTransaction('expense', group: 'home'),
          statsTransaction(
            'self',
            group: 'home',
            expense: false,
            category: 'self_transfer',
          ),
          statsTransaction(
            'future',
            group: 'home',
            expense: false,
            date: DateTime(2026, 11, 20),
          ),
        ],
        filter,
        today,
      );
      expect(result.transactions.single.id, 'right');
      expect(
        () => calculator.calculate(
          [],
          base.copyWith(period: StatisticsPeriod.custom),
          today,
        ),
        throwsArgumentError,
      );
    },
  );

  test(
    'Draft range is isolated until Apply and future endpoints are bounded to today',
    () {
      final container = ProviderContainer(
        overrides: [statisticsTodayProvider.overrideWith((ref) => today)],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(statisticsDraftProvider, (_, _) {});
      addTearDown(subscription.close);
      final draft = container.read(statisticsDraftProvider.notifier);
      draft.selectPeriod(StatisticsPeriod.custom);
      expect(container.read(statisticsDraftProvider).range!.inclusiveDays, 19);
      draft.selectRange(
        StatisticsDateRange(DateTime(2026, 8, 15), DateTime(2026, 10, 15)),
      );
      expect(
        container.read(statisticsFilterProvider).period,
        StatisticsPeriod.month,
      );
      container
          .read(statisticsFilterProvider.notifier)
          .apply(container.read(statisticsDraftProvider));
      expect(
        container.read(statisticsFilterProvider).range!.start,
        DateTime(2026, 8, 15),
      );
      draft.reset();
      expect(container.read(statisticsDraftProvider).range, isNull);
      expect(container.read(statisticsFilterProvider).range!.inclusiveDays, 62);
      container
          .read(statisticsFilterProvider.notifier)
          .apply(
            base.copyWith(
              period: StatisticsPeriod.custom,
              range: StatisticsDateRange(
                DateTime(2026, 11, 18),
                DateTime(2026, 12, 2),
              ),
            ),
          );
      expect(
        container.read(statisticsFilterProvider).range!.end,
        DateTime(2026, 11, 19),
      );
    },
  );

  test('Explicit month comparison ignores the main custom range bounds', () {
    final result = calculator.compare(
      [
        statsTransaction('aug', date: DateTime(2026, 8, 31)),
        statsTransaction('nov', amount: 200),
      ],
      base.copyWith(
        period: StatisticsPeriod.custom,
        range: StatisticsDateRange(DateTime(2026, 9, 1), DateTime(2026, 10, 1)),
      ),
      const StatisticsComparisonMonths(
        baseline: StatisticsMonth(2026, 8),
        target: StatisticsMonth(2026, 11),
      ),
      today,
    );
    expect(result.baseline.total, 100);
    expect(result.target.total, 200);
  });
}
