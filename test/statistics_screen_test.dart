import 'dart:io';
import 'dart:ui' as ui;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:know_your_expenses/features/home/view_model/view_model_group.dart';
import 'package:know_your_expenses/features/transaction/model/model_statistics.dart';
import 'package:know_your_expenses/features/transaction/model/model_transaction.dart';
import 'package:know_your_expenses/features/transaction/view/page_statistics.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/statistics/statistics_month_picker.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/statistics/statistics_presentation.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/statistics/statistics_transaction_tile.dart';
import 'package:know_your_expenses/features/transaction/view_model/view_model_statistics.dart';
import 'package:know_your_expenses/features/common_widgets/finance_widgets.dart';

import 'statistics_calculator_test.dart' show statsTransaction;
import 'helpers/finance_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFinanceFonts);
  final today = DateTime(2026, 11, 19);
  const longName = 'Electronics & Accessories for Work and Personal Devices';
  final rows = [
    statsTransaction(
      'oldest',
      amount: 200,
      category: 'electronics',
      name: longName,
      date: DateTime(2026, 11, 1),
    ),
    statsTransaction('newest', amount: 1000),
    statsTransaction('last-month', amount: 1500, date: DateTime(2026, 10, 31)),
  ];

  Future<void> pumpScreen(
    WidgetTester tester, {
    double width = 390,
    double scale = 1,
    AsyncValue<List<TransactionModel>>? source,
  }) async {
    tester.view.resetPhysicalSize();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          statisticsTodayProvider.overrideWith((ref) => today),
          statisticsTransactionsProvider.overrideWith(
            (ref) => source ?? AsyncData(rows),
          ),
          userGroupsStreamProvider.overrideWith((ref) => Stream.value([])),
          statisticsBannerProvider.overrideWith(
            (ref) => const SizedBox.shrink(),
          ),
        ],
        child: RepaintBoundary(
          key: const ValueKey('statistics-preview-capture'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(seedColor: statisticsGreen),
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const StatisticsPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, String name) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('statistics-preview-capture')),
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
    'Filter sheet drafts can cancel, reopen cleanly, and apply atomically',
    (tester) async {
      await pumpScreen(tester);
      await capture(tester, 'statistics-overview');
      expect(find.text('· You Paid'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('statistics-filters')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('You Received'));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(StatisticsPage));
      final container = ProviderScope.containerOf(context);
      expect(
        container.read(statisticsFilterProvider).type,
        StatisticsType.expense,
      );
      await tester.tap(find.byTooltip('Cancel filters'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('statistics-filters')));
      await tester.pumpAndSettle();
      expect(
        container.read(statisticsDraftProvider).type,
        StatisticsType.expense,
      );
      await tester.tap(find.text('You Received'));
      await tester.tap(find.text('Apply filters'));
      await tester.pumpAndSettle();
      expect(
        container.read(statisticsFilterProvider).type,
        StatisticsType.income,
      );
      expect(find.text('· You Received'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Monthly summary uses full previous month and custom compare navigation works',
    (tester) async {
      await pumpScreen(tester);
      expect(find.text('October total'), findsOneWidget);
      expect(find.text('₹1,500'), findsOneWidget);
      expect(find.textContaining('20% less so far'), findsOneWidget);
      expect(find.textContaining('1–31 Oct'), findsOneWidget);
      await tester.tap(find.text('Compare months'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('Compare from')), findsOneWidget);
      expect(find.byKey(const ValueKey('Compare with')), findsOneWidget);
      final bars = find.byWidgetPredicate(
        (widget) =>
            widget is FractionallySizedBox && widget.child is ColoredBox,
      );
      expect(bars, findsWidgets);
      expect(tester.getSize(bars.first).height, greaterThan(0));
      await capture(tester, 'statistics-comparison');
      expect(find.text('Full month'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('Compare from')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Aug'));
      await tester.pumpAndSettle();
      expect(find.text('August 2026'), findsWidgets);
      expect(find.text('No recorded expenses in August 2026.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final width in [320.0, 430.0]) {
    testWidgets(
      'Long categories, amounts, selection and sort fit at width $width',
      (tester) async {
        await pumpScreen(tester, width: width, scale: width == 320 ? 1.7 : 1);
        expect(tester.takeException(), isNull);
        final chart = tester.widget<PieChart>(find.byType(PieChart));
        expect(chart.data.sections.map((section) => section.value), [
          1000,
          200,
        ]);
        final category = find.byKey(
          const ValueKey(StatisticsCategoryKey('electronics')),
        );
        await tester.ensureVisible(category);
        await tester.pumpAndSettle();
        await tester.tap(category);
        await tester.pumpAndSettle();
        expect(find.text(longName), findsWidgets);
        expect(tester.takeException(), isNull);
        final clear = find.byKey(const ValueKey('statistics-chart-centre'));
        await tester.ensureVisible(clear);
        await tester.pumpAndSettle();
        await tester.tap(clear);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Newest first'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Newest first'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(PopupMenuItem<StatisticsSort>, 'Oldest first'),
        );
        await tester.pumpAndSettle();
        final container = ProviderScope.containerOf(
          tester.element(find.byType(StatisticsPage)),
        );
        expect(
          container.read(statisticsSortedTransactionsProvider).first.id,
          'oldest',
        );
        expect(container.read(statisticsSelectionProvider), isNull);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Loading and failures stay distinct from an empty data set', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      source: AsyncError(StateError('offline'), StackTrace.current),
    );
    expect(find.textContaining('Could not load statistics.'), findsOneWidget);
    expect(find.text('No transactions in this period'), findsNothing);
    expect(find.text('₹0'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Large amounts and long labels fit the transaction tile with large text',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 280,
                  child: StatisticsTransactionTile(
                    transaction: statsTransaction(
                      'A long description that wraps',
                      name: longName,
                      amount: 1234567890123.45,
                    ),
                    spaceName: 'A very long shared family space name',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Custom range input applies both full endpoint days without a monthly delta',
    (tester) async {
      await pumpScreen(
        tester,
        source: AsyncData([
          ...rows,
          statsTransaction(
            'range-start',
            amount: 450,
            date: DateTime(2026, 8, 15),
          ),
          statsTransaction(
            'range-end',
            amount: 900,
            date: DateTime(2026, 10, 15, 23, 59),
          ),
          statsTransaction(
            'range-outside',
            amount: 999,
            date: DateTime(2026, 10, 16),
          ),
        ]),
      );
      await tester.tap(find.byKey(const ValueKey('statistics-filters')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButton<StatisticsPeriod>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Custom range').last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FinancePickerField, 'Start date'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Switch to input'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '08/15/2026');
      await tester.enterText(fields.at(1), '10/15/2026');
      await tester.tap(find.text('Use range').last);
      await tester.pumpAndSettle();
      expect(
        find.text('62 days selected · Both dates included'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Apply filters'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply filters'));
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(StatisticsPage)),
      );
      expect(
        container.read(statisticsFilterProvider).period,
        StatisticsPeriod.custom,
      );
      expect(
        container.read(statisticsSnapshotProvider).requireValue.total,
        1350,
      );
      expect(find.textContaining('20% less so far'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Comparison values reach the right edge of the full row', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 340,
              child: FinanceValueRow(label: 'Aug 2026', value: '₹12,345'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final row = tester.getRect(find.byType(FinanceValueRow));
    final amount = tester.getRect(find.text('₹12,345'));
    expect(amount.right, closeTo(row.right, .1));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Month picker supports previous year and disabled future months',
    (tester) async {
      StatisticsMonth? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  selected = await showStatisticsMonthPicker(
                    context,
                    initial: const StatisticsMonth(2026, 11),
                    today: today,
                  );
                },
                child: const Text('Pick month'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Pick month'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Dec'))
            .onPressed,
        isNull,
      );
      await tester.tap(find.byTooltip('Previous year'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dec'));
      await tester.pumpAndSettle();
      expect(selected, const StatisticsMonth(2025, 12));
      expect(tester.takeException(), isNull);
    },
  );
}
