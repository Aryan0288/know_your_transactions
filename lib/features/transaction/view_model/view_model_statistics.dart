import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/view_model/view_model_group.dart';
import '../model/model_statistics.dart';
import '../model/model_transaction.dart';
import '../service/statistics_calculator.dart';
import 'view_model_transaction.dart';

/// Refreshes date boundaries at local midnight; the screen also refreshes on resume.
final statisticsTodayProvider = Provider.autoDispose<DateTime>((ref) {
  final now = DateTime.now();
  final nextDay = DateTime(now.year, now.month, now.day + 1);
  final timer = Timer(nextDay.difference(now), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return now;
});

final statisticsFilterProvider =
    NotifierProvider<StatisticsFilterController, StatisticsFilter>(
      StatisticsFilterController.new,
    );

class StatisticsFilterController extends Notifier<StatisticsFilter> {
  @override
  StatisticsFilter build() => StatisticsFilter(
    month: StatisticsMonth.fromDate(ref.read(statisticsTodayProvider)),
  );

  void apply(StatisticsFilter filter) {
    final now = ref.read(statisticsTodayProvider);
    final current = StatisticsMonth.fromDate(now);
    var next = filter.month.compareTo(current) > 0
        ? filter.copyWith(month: current)
        : filter;
    if (next.period == StatisticsPeriod.custom) {
      final range = next.range;
      if (range == null) {
        throw ArgumentError('A custom date range is required.');
      }
      final today = DateTime(now.year, now.month, now.day);
      next = next.copyWith(
        range: StatisticsDateRange(
          range.start.isAfter(today) ? today : range.start,
          range.end.isAfter(today) ? today : range.end,
        ),
      );
    }
    state = next;
    ref.read(statisticsSelectionProvider.notifier).clear();
  }

  void retry() {
    if (state.spaceId == 'all' || state.spaceId == 'personal') {
      ref.invalidate(rawPersonalTransactionsStreamProvider);
    }
    if (state.spaceId != 'personal') {
      final groups = ref.read(userGroupsStreamProvider).asData?.value ?? [];
      for (final group in groups) {
        if (state.spaceId == 'all' || state.spaceId == group.id) {
          ref.invalidate(groupByIdStreamProvider(group.id));
          ref.invalidate(groupTransactionsStreamByIdProvider(group.id));
        }
      }
      ref.invalidate(userGroupsStreamProvider);
    }
  }
}

/// Route-local draft. Dismissing the sheet leaves the applied filter untouched.
final statisticsDraftProvider =
    NotifierProvider.autoDispose<StatisticsDraftController, StatisticsFilter>(
      StatisticsDraftController.new,
    );

class StatisticsDraftController extends Notifier<StatisticsFilter> {
  @override
  StatisticsFilter build() => ref.read(statisticsFilterProvider);

  void update(StatisticsFilter filter) => state = filter;

  void selectSpace(String spaceId) => state = state.copyWith(spaceId: spaceId);
  void selectPeriod(StatisticsPeriod period) {
    final today = ref.read(statisticsTodayProvider);
    state = state.copyWith(
      period: period,
      range: period == StatisticsPeriod.custom
          ? state.range ??
                StatisticsDateRange(DateTime(today.year, today.month), today)
          : state.range,
    );
  }

  void selectRange(StatisticsDateRange range) =>
      state = state.copyWith(period: StatisticsPeriod.custom, range: range);
  void selectType(StatisticsType type) => state = state.copyWith(type: type);
  void selectMonth(StatisticsMonth month) =>
      state = state.copyWith(month: month);

  void reset() => state = StatisticsFilter(
    month: StatisticsMonth.fromDate(ref.read(statisticsTodayProvider)),
  );
}

final statisticsSortProvider =
    NotifierProvider<StatisticsSortController, StatisticsSort>(
      StatisticsSortController.new,
    );

class StatisticsSortController extends Notifier<StatisticsSort> {
  @override
  StatisticsSort build() => StatisticsSort.newest;

  void select(StatisticsSort sort) => state = sort;
}

final statisticsSelectionProvider =
    NotifierProvider<StatisticsSelectionController, StatisticsCategoryKey?>(
      StatisticsSelectionController.new,
    );

class StatisticsSelectionController extends Notifier<StatisticsCategoryKey?> {
  @override
  StatisticsCategoryKey? build() => null;

  void toggle(StatisticsCategoryKey category) =>
      state = state == category ? null : category;

  void clear() => state = null;
}

final statisticsRotationProvider =
    NotifierProvider.autoDispose<StatisticsRotationController, double>(
      StatisticsRotationController.new,
    );

class StatisticsRotationController extends Notifier<double> {
  @override
  double build() => 0;

  void rotate(double delta) => state = (state + delta) % 360;
}

final statisticsComparisonMonthsProvider =
    NotifierProvider<
      StatisticsComparisonController,
      StatisticsComparisonMonths
    >(StatisticsComparisonController.new);

class StatisticsComparisonController
    extends Notifier<StatisticsComparisonMonths> {
  @override
  StatisticsComparisonMonths build() {
    final month = ref.read(statisticsFilterProvider).month;
    return StatisticsComparisonMonths(baseline: month.previous, target: month);
  }

  void start(StatisticsMonth target) => state = StatisticsComparisonMonths(
    baseline: target.previous,
    target: target,
  );

  void baseline(StatisticsMonth month) =>
      state = StatisticsComparisonMonths(baseline: month, target: state.target);

  void target(StatisticsMonth month) => state = StatisticsComparisonMonths(
    baseline: state.baseline,
    target: month,
  );

  void swap() => state = StatisticsComparisonMonths(
    baseline: state.target,
    target: state.baseline,
  );
}

final statisticsCalculatorProvider = Provider<StatisticsCalculator>((ref) {
  return StatisticsCalculator(
    defaultCategoryIds: kDefaultCategories
        .map((category) => category.id)
        .toSet(),
  );
});

/// Reuses the existing streams, but waits for every required space. In particular,
/// the legacy combined stream emits partial lists and loses group stream errors.
final statisticsTransactionsProvider =
    Provider<AsyncValue<List<TransactionModel>>>((ref) {
      final space = ref.watch(
        statisticsFilterProvider.select((filter) => filter.spaceId),
      );
      if (space == 'personal') {
        return combineStatisticsSources([
          ref.watch(personalTransactionsStreamProvider),
        ]);
      }

      final groups = ref.watch(userGroupsStreamProvider);
      if (groups.hasError) return AsyncError(groups.error!, groups.stackTrace!);
      if (groups.isLoading || !groups.hasValue) return const AsyncLoading();
      final selectedGroups = groups.requireValue
          .where((group) => space == 'all' || group.id == space)
          .toList();
      if (space != 'all' && selectedGroups.isEmpty) {
        return AsyncError(
          StateError('This space is no longer available.'),
          StackTrace.current,
        );
      }

      final sources = <AsyncValue<List<TransactionModel>>>[
        if (space == 'all') ref.watch(personalTransactionsStreamProvider),
      ];
      for (final group in selectedGroups) {
        // The existing group stream substitutes [] while metadata loads/fails.
        // Watching metadata explicitly keeps those states out of real totals.
        final metadata = ref.watch(groupByIdStreamProvider(group.id));
        final transactions = ref.watch(
          groupTransactionsStreamByIdProvider(group.id),
        );
        if (metadata.hasError) {
          sources.add(AsyncError(metadata.error!, metadata.stackTrace!));
        } else if (metadata.isLoading || !metadata.hasValue) {
          sources.add(const AsyncLoading());
        } else if (metadata.requireValue == null) {
          sources.add(
            AsyncError(
              StateError('This space is no longer available.'),
              StackTrace.current,
            ),
          );
        } else {
          sources.add(transactions);
        }
      }
      return combineStatisticsSources(sources);
    });

AsyncValue<List<TransactionModel>> combineStatisticsSources(
  List<AsyncValue<List<TransactionModel>>> sources,
) {
  for (final source in sources) {
    if (source.hasError) return AsyncError(source.error!, source.stackTrace!);
  }
  if (sources.any((source) => source.isLoading || !source.hasValue)) {
    return const AsyncLoading();
  }
  return AsyncData(
    List.unmodifiable(sources.expand((source) => source.requireValue)),
  );
}

final statisticsSnapshotProvider = Provider<AsyncValue<StatisticsSnapshot>>((
  ref,
) {
  final transactions = ref.watch(statisticsTransactionsProvider);
  final filter = ref.watch(statisticsFilterProvider);
  final today = ref.watch(statisticsTodayProvider);
  final calculator = ref.watch(statisticsCalculatorProvider);
  return transactions.whenData(
    (data) => calculator.calculate(data, filter, today),
  );
});

final statisticsSelectedCategoryProvider = Provider<StatisticsCategoryTotal?>((
  ref,
) {
  final selected = ref.watch(statisticsSelectionProvider);
  final categories = ref
      .watch(statisticsSnapshotProvider)
      .asData
      ?.value
      .categories;
  return categories?.where((category) => category.key == selected).firstOrNull;
});

final statisticsSortedTransactionsProvider = Provider<List<TransactionModel>>((
  ref,
) {
  final snapshot = ref.watch(statisticsSnapshotProvider).asData?.value;
  final sort = ref.watch(statisticsSortProvider);
  final selected = ref.watch(statisticsSelectedCategoryProvider);
  if (snapshot == null) return const [];
  return ref
      .watch(statisticsCalculatorProvider)
      .sortedTransactions(snapshot, sort, category: selected?.key);
});

final statisticsMonthlyComparisonProvider =
    Provider<AsyncValue<StatisticsComparison>>((ref) {
      final filter = ref.watch(statisticsFilterProvider);
      final transactions = ref.watch(statisticsTransactionsProvider);
      final today = ref.watch(statisticsTodayProvider);
      final calculator = ref.watch(statisticsCalculatorProvider);
      return transactions.whenData(
        (data) => calculator.compare(
          data,
          filter,
          StatisticsComparisonMonths(
            baseline: filter.month.previous,
            target: filter.month,
          ),
          today,
        ),
      );
    });

final statisticsCustomComparisonProvider =
    Provider<AsyncValue<StatisticsComparison>>((ref) {
      final filter = ref.watch(statisticsFilterProvider);
      final months = ref.watch(statisticsComparisonMonthsProvider);
      final today = ref.watch(statisticsTodayProvider);
      final calculator = ref.watch(statisticsCalculatorProvider);
      return ref
          .watch(statisticsTransactionsProvider)
          .whenData((data) => calculator.compare(data, filter, months, today));
    });
