import '../model/model_statistics.dart';
import '../model/model_transaction.dart';

/// Pure read-only calculations. No database calls or presentation state.
class StatisticsCalculator {
  final Set<String> defaultCategoryIds;

  StatisticsCalculator({required Set<String> defaultCategoryIds})
    : defaultCategoryIds = Set.unmodifiable(defaultCategoryIds);

  StatisticsCategoryKey categoryKey(TransactionModel transaction) {
    final scope = defaultCategoryIds.contains(transaction.categoryId)
        ? null
        : transaction.categoryGroupId == ''
        ? null
        : transaction.categoryGroupId ?? transaction.groupId;
    return StatisticsCategoryKey(transaction.categoryId, scope: scope);
  }

  StatisticsSnapshot calculate(
    Iterable<TransactionModel> transactions,
    StatisticsFilter filter,
    DateTime now,
  ) {
    final localNow = now.toLocal();
    final tomorrow = DateTime(localNow.year, localNow.month, localNow.day + 1);
    final DateTime? start = switch (filter.period) {
      StatisticsPeriod.all => null,
      StatisticsPeriod.day => DateTime(
        localNow.year,
        localNow.month,
        localNow.day,
      ),
      StatisticsPeriod.week => DateTime(
        localNow.year,
        localNow.month,
        localNow.day - 6,
      ),
      StatisticsPeriod.month => filter.month.start,
      StatisticsPeriod.year => DateTime(localNow.year),
      StatisticsPeriod.custom =>
        filter.range?.start ??
            (throw ArgumentError('A custom date range is required.')),
    };
    final requestedEnd = switch (filter.period) {
      StatisticsPeriod.month => filter.month.nextStart,
      StatisticsPeriod.custom => filter.range!.endExclusive,
      _ => tomorrow,
    };
    final end = requestedEnd.isBefore(tomorrow) ? requestedEnd : tomorrow;
    final filtered = <TransactionModel>[];
    final cents = <StatisticsCategoryKey, int>{};
    final representatives = <StatisticsCategoryKey, TransactionModel>{};
    var totalCents = 0;

    for (final transaction in transactions) {
      final date = transaction.date.toLocal();
      if (transaction.isExpense != (filter.type == StatisticsType.expense) ||
          transaction.categoryId == 'self_transfer' ||
          !matchesSpace(transaction, filter.spaceId) ||
          (start != null && date.isBefore(start)) ||
          !date.isBefore(end)) {
        continue;
      }
      filtered.add(transaction);
      final key = categoryKey(transaction);
      final amountCents = (transaction.amount * 100).round();
      totalCents += amountCents;
      cents.update(
        key,
        (value) => value + amountCents,
        ifAbsent: () => amountCents,
      );
      final previous = representatives[key];
      if (previous == null || transaction.date.isAfter(previous.date)) {
        representatives[key] = transaction;
      }
    }

    final categories =
        cents.entries
            .map(
              (entry) => StatisticsCategoryTotal(
                key: entry.key,
                representative: representatives[entry.key]!,
                amount: entry.value / 100,
              ),
            )
            .toList()
          ..sort((a, b) {
            final amountOrder = b.amount.compareTo(a.amount);
            return amountOrder != 0
                ? amountOrder
                : a.key.stableId.compareTo(b.key.stableId);
          });
    return StatisticsSnapshot(
      transactions: filtered,
      categories: categories,
      total: totalCents / 100,
    );
  }

  StatisticsComparison compare(
    Iterable<TransactionModel> transactions,
    StatisticsFilter filter,
    StatisticsComparisonMonths months,
    DateTime now,
  ) {
    final baseline = calculate(
      transactions,
      filter.copyWith(period: StatisticsPeriod.month, month: months.baseline),
      now,
    );
    final target = calculate(
      transactions,
      filter.copyWith(period: StatisticsPeriod.month, month: months.target),
      now,
    );
    final before = {for (final item in baseline.categories) item.key: item};
    final after = {for (final item in target.categories) item.key: item};
    final changes =
        {...before.keys, ...after.keys}.map((key) {
          return StatisticsCategoryChange(
            category: after[key] ?? before[key]!,
            before: before[key]?.amount ?? 0,
            after: after[key]?.amount ?? 0,
          );
        }).toList()..sort((a, b) {
          final differenceOrder = b.difference.abs().compareTo(
            a.difference.abs(),
          );
          return differenceOrder != 0
              ? differenceOrder
              : a.category.key.stableId.compareTo(b.category.key.stableId);
        });
    return StatisticsComparison(
      baselineMonth: months.baseline,
      targetMonth: months.target,
      baseline: baseline,
      target: target,
      changes: changes,
    );
  }

  List<TransactionModel> sortedTransactions(
    StatisticsSnapshot snapshot,
    StatisticsSort sort, {
    StatisticsCategoryKey? category,
  }) {
    final result = snapshot.transactions
        .where(
          (transaction) =>
              category == null || categoryKey(transaction) == category,
        )
        .toList();
    result.sort((a, b) {
      final order = switch (sort) {
        StatisticsSort.newest => b.date.compareTo(a.date),
        StatisticsSort.oldest => a.date.compareTo(b.date),
        StatisticsSort.highest => b.amount.compareTo(a.amount),
        StatisticsSort.lowest => a.amount.compareTo(b.amount),
      };
      if (order != 0) return order;
      final dateOrder = b.date.compareTo(a.date);
      if (dateOrder != 0) return dateOrder;
      final scopeOrder = (a.groupId ?? '').compareTo(b.groupId ?? '');
      return scopeOrder != 0 ? scopeOrder : a.id.compareTo(b.id);
    });
    return List.unmodifiable(result);
  }

  static bool matchesSpace(TransactionModel transaction, String spaceId) =>
      switch (spaceId) {
        'all' => true,
        'personal' => !transaction.isShared || transaction.groupId == null,
        _ => transaction.isShared && transaction.groupId == spaceId,
      };
}
