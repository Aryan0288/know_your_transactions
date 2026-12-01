import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:know_your_expenses/features/common_widgets/finance_widgets.dart';
import 'package:know_your_expenses/features/home/view_model/view_model_group.dart';
import 'package:know_your_expenses/features/transaction/model/model_statistics.dart';
import 'package:know_your_expenses/features/transaction/view/page_statistics_comparison.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/statistics/statistics_comparison_bar.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/statistics/statistics_comparison_category.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/statistics/statistics_presentation.dart';
import 'package:know_your_expenses/features/transaction/view_model/view_model_statistics.dart';

import 'helpers/finance_fonts.dart';
import 'statistics_calculator_test.dart' show statsTransaction;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFinanceFonts);
  const captureKey = ValueKey('comparison-capture');
  final rows = [
    for (final entry in [
      (9, 5000.0, 4000.0, 3000.0),
      (10, 6500.0, 6000.0, 2500.0),
    ]) ...[
      statsTransaction(
        'food-${entry.$1}',
        amount: entry.$2,
        date: DateTime(2026, entry.$1, 15),
      ),
      statsTransaction(
        'shopping-${entry.$1}',
        amount: entry.$3,
        category: 'shopping',
        name: 'Shopping',
        date: DateTime(2026, entry.$1, 15),
      ),
      statsTransaction(
        'transport-${entry.$1}',
        amount: entry.$4,
        category: 'transport',
        name: 'Transport',
        date: DateTime(2026, entry.$1, 15),
      ),
    ],
    statsTransaction(
      'income-sep',
      amount: 25000,
      expense: false,
      date: DateTime(2026, 9, 1),
    ),
    statsTransaction(
      'income-oct',
      amount: 30000,
      expense: false,
      date: DateTime(2026, 10, 1),
    ),
  ];

  Future<ProviderContainer> pumpComparison(
    WidgetTester tester, {
    double width = 430,
    double scale = 1,
    bool large = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 1100);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final container = ProviderContainer(
      overrides: [
        statisticsTodayProvider.overrideWith((ref) => DateTime(2026, 11, 22)),
        statisticsTransactionsProvider.overrideWith(
          (ref) => AsyncData([
            ...rows,
            if (large)
              statsTransaction(
                'long',
                amount: 1234567890123.45,
                name: 'Electronics & Accessories for Work and Personal Devices',
                category: 'electronics',
                date: DateTime(2026, 10, 15),
              ),
          ]),
        ),
        userGroupsStreamProvider.overrideWith((ref) => Stream.value([])),
        statisticsBannerProvider.overrideWith((ref) => const SizedBox.shrink()),
      ],
    );
    addTearDown(container.dispose);
    container
        .read(statisticsComparisonMonthsProvider.notifier)
        .start(const StatisticsMonth(2026, 10));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: captureKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(seedColor: FinanceColors.green),
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const StatisticsComparisonPage(),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      final context = tester.element(find.byType(StatisticsComparisonPage));
      await Future.wait([
        for (final icon in [
          'food',
          'shopping',
          'transport',
          if (large) 'electronics',
        ])
          precacheImage(AssetImage('assets/png/category_$icon.png'), context),
      ]);
    });
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> capture(WidgetTester tester, String name) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(captureKey),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '.dart_tool/$name.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  testWidgets(
    'Approved comparison highlights higher spending and swap animates to less',
    (tester) async {
      final container = await pumpComparison(tester);
      expect(find.text('more spent'), findsOneWidget);
      expect(find.text('25% higher spending'), findsOneWidget);
      expect(find.text('₹2,000 more'), findsOneWidget);
      await capture(tester, 'comparison-approved-implemented');
      final baseline = find.byKey(const ValueKey('comparison-baseline-total'));
      expect(tester.widget<StatisticsComparisonBar>(baseline).fraction, .8);
      await tester.tap(find.byTooltip('Swap comparison months'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final animatedBar = find.descendant(
        of: baseline,
        matching: find.byType(FractionallySizedBox),
      );
      expect(
        tester.widget<FractionallySizedBox>(animatedBar).widthFactor,
        greaterThan(.8),
      );
      expect(
        tester.widget<FractionallySizedBox>(animatedBar).widthFactor,
        lessThan(1),
      );
      await tester.pumpAndSettle();
      expect(
        container.read(statisticsComparisonMonthsProvider).baseline,
        const StatisticsMonth(2026, 10),
      );
      expect(
        container.read(statisticsComparisonMonthsProvider).target,
        const StatisticsMonth(2026, 9),
      );
      expect(find.text('less spent'), findsOneWidget);
      expect(find.text('20% lower spending'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Comparison filters apply income and use positive increase styling',
    (tester) async {
      await pumpComparison(tester);
      await tester.tap(find.byKey(const ValueKey('statistics-filters')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('You Received'));
      await tester.tap(find.text('Apply filters'));
      await tester.pumpAndSettle();
      expect(find.text('more received'), findsOneWidget);
      expect(find.text('20% higher income'), findsOneWidget);
      final badge = tester.widget<FinanceBadge>(
        find.widgetWithText(FinanceBadge, '20% higher income'),
      );
      expect(badge.color, FinanceColors.green);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Empty month and current month retain clear zero and so-far labels',
    (tester) async {
      final container = await pumpComparison(tester);
      container
          .read(statisticsComparisonMonthsProvider.notifier)
          .baseline(const StatisticsMonth(2026, 8));
      await tester.pumpAndSettle();
      expect(find.text('New spending'), findsOneWidget);
      expect(find.text('No recorded expenses in August 2026.'), findsOneWidget);
      container
          .read(statisticsComparisonMonthsProvider.notifier)
          .target(const StatisticsMonth(2026, 11));
      await tester.pumpAndSettle();
      expect(find.text('Same spending'), findsOneWidget);
      expect(find.textContaining('1–22 Nov only'), findsOneWidget);
      expect(find.text('November 2026 · so far'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final width in [320.0, 430.0]) {
    testWidgets(
      'Comparison wraps long labels and large amounts at $width with enlarged text',
      (tester) async {
        await pumpComparison(tester, width: width, scale: 1.7, large: true);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey(StatisticsCategoryKey('electronics'))),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Electronics & Accessories for Work and Personal Devices'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        final category = find.byType(StatisticsComparisonCategory).first;
        final valueRows = find.descendant(
          of: category,
          matching: find.byType(FinanceValueRow),
        );
        final row = tester.getRect(valueRows.last);
        final amount = tester.getRect(
          find.descendant(
            of: valueRows.last,
            matching: find.text('₹12,34,56,78,90,123.45'),
          ),
        );
        expect(amount.right, closeTo(row.right, .1));
      },
    );
  }
}
