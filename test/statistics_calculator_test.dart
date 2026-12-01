import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:know_your_expenses/features/transaction/model/model_statistics.dart';
import 'package:know_your_expenses/features/transaction/model/model_transaction.dart';
import 'package:know_your_expenses/features/transaction/service/statistics_calculator.dart';

TransactionModel statsTransaction(
  String id, {
  double amount = 100,
  DateTime? date,
  String category = 'food',
  String name = 'Food',
  String? group,
  String? categoryScope,
  bool expense = true,
}) => TransactionModel(
  id: id,
  amount: amount,
  description: id,
  categoryId: category,
  categoryName: name,
  iconCodePoint: Icons.category.codePoint,
  colorValue: Colors.green.toARGB32(),
  date: date ?? DateTime(2026, 11, 19),
  userId: 'owner',
  isExpense: expense,
  isShared: group != null,
  groupId: group,
  categoryGroupId: categoryScope,
);

void main() {
  final now = DateTime(2026, 11, 19, 12);
  final calculator = StatisticsCalculator(
    defaultCategoryIds: {'food', 'self_transfer'},
  );
  const november = StatisticsFilter(month: StatisticsMonth(2026, 11));

  test(
    'Current calendar month includes midnight and today, excludes adjacent and future days',
    () {
      final result = calculator.calculate(
        [
          statsTransaction('previous', date: DateTime(2026, 10, 31, 23, 59)),
          statsTransaction('start', date: DateTime(2026, 11)),
          statsTransaction('today', date: DateTime(2026, 11, 19, 23, 59)),
          statsTransaction('future', date: DateTime(2026, 11, 20)),
          statsTransaction('next', date: DateTime(2026, 12)),
        ],
        november,
        now,
      );
      expect(result.transactions.map((t) => t.id), ['start', 'today']);
      expect(result.total, 200);
    },
  );

  test(
    'Previous full month includes its last day, even after the current day number',
    () {
      final result = calculator.compare(
        [
          statsTransaction(
            'october',
            amount: 1000,
            date: DateTime(2026, 10, 31, 23, 59),
          ),
          statsTransaction('november', amount: 1200),
        ],
        november,
        const StatisticsComparisonMonths(
          baseline: StatisticsMonth(2026, 10),
          target: StatisticsMonth(2026, 11),
        ),
        now,
      );
      expect(result.baseline.total, 1000);
      expect(result.target.total, 1200);
      expect(result.percentage, 20);
    },
  );

  test(
    'Leap February, January rollover and different years use calendar boundaries',
    () {
      expect(
        const StatisticsMonth(2026, 1).previous,
        const StatisticsMonth(2025, 12),
      );
      final filter = november.copyWith(month: const StatisticsMonth(2024, 2));
      final result = calculator.calculate(
        [
          statsTransaction('jan', date: DateTime(2024, 1, 31)),
          statsTransaction('leap', date: DateTime(2024, 2, 29, 23, 59)),
          statsTransaction('march', date: DateTime(2024, 3)),
          statsTransaction('other-year', date: DateTime(2025, 2, 10)),
        ],
        filter,
        now,
      );
      expect(result.transactions.single.id, 'leap');
    },
  );

  test(
    'Today, last seven calendar days, year and all time exclude tomorrow',
    () {
      final rows = [
        statsTransaction('old', date: DateTime(2025, 12, 31)),
        statsTransaction('outside-week', date: DateTime(2026, 11, 12, 23, 59)),
        statsTransaction('week-start', date: DateTime(2026, 11, 13)),
        statsTransaction('today', date: DateTime(2026, 11, 19)),
        statsTransaction('tomorrow', date: DateTime(2026, 11, 20)),
      ];
      List<String> ids(StatisticsPeriod period) => calculator
          .calculate(rows, november.copyWith(period: period), now)
          .transactions
          .map((t) => t.id)
          .toList();
      expect(ids(StatisticsPeriod.day), ['today']);
      expect(ids(StatisticsPeriod.week), ['week-start', 'today']);
      expect(ids(StatisticsPeriod.year), [
        'outside-week',
        'week-start',
        'today',
      ]);
      expect(ids(StatisticsPeriod.all), [
        'old',
        'outside-week',
        'week-start',
        'today',
      ]);
    },
  );

  test(
    'All spaces retains full group amounts; space, type and self-transfer filters agree',
    () {
      final rows = [
        statsTransaction('personal'),
        statsTransaction('home', group: 'home', amount: 200),
        statsTransaction('trip', group: 'trip', amount: 300),
        statsTransaction('salary', expense: false, amount: 1000),
        statsTransaction('self', category: 'self_transfer', amount: 900),
      ];
      expect(calculator.calculate(rows, november, now).total, 600);
      expect(
        calculator
            .calculate(rows, november.copyWith(spaceId: 'personal'), now)
            .total,
        100,
      );
      expect(
        calculator
            .calculate(rows, november.copyWith(spaceId: 'home'), now)
            .total,
        200,
      );
      expect(
        calculator
            .calculate(
              rows,
              november.copyWith(type: StatisticsType.income),
              now,
            )
            .total,
        1000,
      );
    },
  );

  test(
    'Custom category identity survives rename and separates same-name scopes',
    () {
      final result = calculator.calculate(
        [
          statsTransaction(
            'renamed-old',
            category: 'custom',
            name: 'Old name',
            date: DateTime(2026, 11, 1),
          ),
          statsTransaction('renamed-new', category: 'custom', name: 'New name'),
          statsTransaction(
            'group-a',
            category: 'custom',
            name: 'New name',
            group: 'a',
            categoryScope: 'a',
          ),
          statsTransaction(
            'group-b',
            category: 'custom',
            name: 'New name',
            group: 'b',
            categoryScope: 'b',
          ),
          statsTransaction(
            'personal-in-group',
            category: 'custom',
            name: 'New name',
            group: 'a',
            categoryScope: '',
          ),
          statsTransaction(
            'different-id',
            category: 'another',
            name: 'New name',
          ),
        ],
        november,
        now,
      );
      expect(result.categories.length, 4);
      final personal = result.categories.singleWhere(
        (c) => c.key == const StatisticsCategoryKey('custom'),
      );
      expect(personal.amount, 300);
      expect(personal.name, 'New name');
    },
  );

  test(
    'Built-in categories combine across spaces and slices retain exact totals',
    () {
      final result = calculator.calculate(
        [
          statsTransaction('large', amount: 9999),
          statsTransaction('tiny', category: 'custom', amount: 1),
          statsTransaction('group', group: 'a', categoryScope: 'a', amount: 10),
        ],
        november,
        now,
      );
      expect(result.categories.length, 2);
      expect(result.categories.last.amount, 1);
      expect(
        result.categories.fold<double>(0, (sum, c) => sum + c.amount),
        result.total,
      );
    },
  );

  test(
    'Currency aggregation rounds each entry to cents without floating drift',
    () {
      expect(
        calculator
            .calculate(
              [
                statsTransaction('a', amount: .1),
                statsTransaction('b', amount: .2),
              ],
              november,
              now,
            )
            .total,
        .3,
      );
    },
  );

  test(
    'Four sort orders are deterministic and never mutate the source snapshot',
    () {
      final input = [
        statsTransaction('b', amount: 300, date: DateTime(2026, 11, 1)),
        statsTransaction('a', amount: 300, date: DateTime(2026, 11, 1)),
        statsTransaction('c', amount: 50, date: DateTime(2026, 11, 19)),
      ];
      final snapshot = calculator.calculate(input, november, now);
      List<String> ids(StatisticsSort sort) => calculator
          .sortedTransactions(snapshot, sort)
          .map((t) => t.id)
          .toList();
      expect(ids(StatisticsSort.newest), ['c', 'a', 'b']);
      expect(ids(StatisticsSort.oldest), ['a', 'b', 'c']);
      expect(ids(StatisticsSort.highest), ['a', 'b', 'c']);
      expect(ids(StatisticsSort.lowest), ['c', 'a', 'b']);
      expect(snapshot.transactions.map((t) => t.id), ['b', 'a', 'c']);
    },
  );

  test(
    'Custom August vs November comparison includes category arrivals and removals',
    () {
      final result = calculator.compare(
        [
          statsTransaction(
            'aug-food',
            amount: 1000,
            date: DateTime(2026, 8, 31),
          ),
          statsTransaction(
            'aug-only',
            amount: 300,
            category: 'old',
            date: DateTime(2026, 8, 20),
          ),
          statsTransaction('nov-food', amount: 1200),
          statsTransaction('nov-only', amount: 500, category: 'new'),
        ],
        november,
        const StatisticsComparisonMonths(
          baseline: StatisticsMonth(2026, 8),
          target: StatisticsMonth(2026, 11),
        ),
        now,
      );
      expect(result.baseline.total, 1300);
      expect(result.target.total, 1700);
      expect(result.changes.map((c) => c.difference), [500, -300, 200]);
      expect(result.changes.map((c) => c.category.key.id), [
        'new',
        'old',
        'food',
      ]);
    },
  );

  test(
    'Zero baseline and same-month comparisons never produce invalid percentages',
    () {
      final row = statsTransaction('payment');
      final missing = calculator.compare(
        [row],
        november,
        const StatisticsComparisonMonths(
          baseline: StatisticsMonth(2026, 8),
          target: StatisticsMonth(2026, 11),
        ),
        now,
      );
      expect(missing.percentage, isNull);
      final same = calculator.compare(
        [row],
        november,
        const StatisticsComparisonMonths(
          baseline: StatisticsMonth(2026, 11),
          target: StatisticsMonth(2026, 11),
        ),
        now,
      );
      expect(same.difference, 0);
      expect(same.percentage, 0);
    },
  );
}
