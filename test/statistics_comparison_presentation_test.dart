import 'package:flutter_test/flutter_test.dart';
import 'package:know_your_expenses/features/transaction/model/model_statistics.dart';
import 'package:know_your_expenses/features/transaction/service/statistics_calculator.dart';
import 'package:know_your_expenses/features/transaction/view_model/statistics_comparison_presentation.dart';

import 'statistics_calculator_test.dart' show statsTransaction;

void main() {
  for (final type in StatisticsType.values) {
    test(
      '$type uses correct direction and meaning for increases and decreases',
      () {
        final higher = ComparisonChangePresentation(
          before: 12000,
          after: 15000,
          type: type,
        );
        final lower = ComparisonChangePresentation(
          before: 15000,
          after: 12000,
          type: type,
        );
        expect(higher.direction, ComparisonDirection.higher);
        expect(
          higher.tone,
          type == StatisticsType.expense
              ? ComparisonTone.negative
              : ComparisonTone.positive,
        );
        expect(higher.amount, '₹3,000');
        expect(higher.status, startsWith('25% higher'));
        expect(lower.status, startsWith('20% lower'));
        expect(lower.direction, ComparisonDirection.lower);
        expect(
          lower.tone,
          type == StatisticsType.expense
              ? ComparisonTone.positive
              : ComparisonTone.negative,
        );
        expect(lower.categoryLabel, '₹3,000 less');
      },
    );
  }

  test(
    'Zero baseline, equal totals and fractional amounts have explicit labels',
    () {
      for (final type in StatisticsType.values) {
        final fresh = ComparisonChangePresentation(
          before: 0,
          after: 80.25,
          type: type,
        );
        expect(fresh.amount, '₹80.25');
        expect(
          fresh.status,
          type == StatisticsType.expense ? 'New spending' : 'New income',
        );
        for (final amount in [0.0, 12000.0]) {
          final same = ComparisonChangePresentation(
            before: amount,
            after: amount,
            type: type,
          );
          expect(same.tone, ComparisonTone.neutral);
          expect(same.categoryLabel, 'No change');
          expect(same.qualifier, 'each month');
        }
      }
      final rounding = ComparisonChangePresentation(
        before: .1 + .2,
        after: .3,
        type: StatisticsType.expense,
      );
      expect(rounding.direction, ComparisonDirection.same);
    },
  );

  test('Month bars share a scale and completed months keep all days', () {
    final calculator = StatisticsCalculator(defaultCategoryIds: {'food'});
    final comparison = calculator.compare(
      [
        statsTransaction('old', amount: 12000, date: DateTime(2026, 10, 31)),
        statsTransaction('new', amount: 15000, date: DateTime(2026, 11, 22)),
      ],
      const StatisticsFilter(month: StatisticsMonth(2026, 11)),
      const StatisticsComparisonMonths(
        baseline: StatisticsMonth(2026, 10),
        target: StatisticsMonth(2026, 11),
      ),
      DateTime(2026, 11, 22),
    );
    final view = StatisticsComparisonPresentation(
      comparison: comparison,
      type: StatisticsType.expense,
      today: DateTime(2026, 11, 22),
    );
    expect(view.baseline.fraction, .8);
    expect(view.target.fraction, 1);
    expect(view.baseline.dates, '1–31 Oct 2026');
    expect(view.target.dates, '1–22 Nov 2026');
    expect(view.target.periodLabel, 'November 2026 · so far');
    expect(view.inProgressNote, contains('1–22 Nov only'));
    expect(view.categories.single.beforeFraction, .8);
    expect(view.categories.single.afterFraction, 1);
  });

  test('Empty months have no bars and never divide by zero', () {
    final view = StatisticsComparisonPresentation(
      comparison: StatisticsComparison(
        baselineMonth: const StatisticsMonth(2025, 12),
        targetMonth: const StatisticsMonth(2026, 1),
        baseline: StatisticsSnapshot(
          transactions: [],
          categories: [],
          total: 0,
        ),
        target: StatisticsSnapshot(transactions: [], categories: [], total: 0),
        changes: [],
      ),
      type: StatisticsType.expense,
      today: DateTime(2026, 11, 22),
    );
    expect(view.baseline.fraction, 0);
    expect(view.target.fraction, 0);
    expect(view.change.status, 'Same spending');
    expect(view.contextLabel, 'January 2026 vs December 2025');
    expect(view.inProgressNote, isNull);
  });

  test(
    'Categories with matching names preserve scope labels and change ordering',
    () {
      final calculator = StatisticsCalculator(defaultCategoryIds: {});
      final comparison = calculator.compare(
        [
          statsTransaction(
            'one',
            amount: 100,
            category: 'custom',
            name: 'Gym',
            categoryScope: 'family',
          ),
          statsTransaction(
            'two',
            amount: 200,
            category: 'custom',
            name: 'Gym',
            categoryScope: 'work',
          ),
        ],
        const StatisticsFilter(month: StatisticsMonth(2026, 11)),
        const StatisticsComparisonMonths(
          baseline: StatisticsMonth(2026, 10),
          target: StatisticsMonth(2026, 11),
        ),
        DateTime(2026, 11, 22),
      );
      final view = StatisticsComparisonPresentation(
        comparison: comparison,
        type: StatisticsType.expense,
        today: DateTime(2026, 11, 22),
        spaceNames: {'family': 'Family', 'work': 'Work'},
      );
      expect(view.categories.map((row) => row.name), [
        'Gym · Work',
        'Gym · Family',
      ]);
      expect(view.categories.map((row) => row.change.categoryLabel), [
        '₹200 more',
        '₹100 more',
      ]);
    },
  );
}
