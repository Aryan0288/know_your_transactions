import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:know_your_expenses/features/common_widgets/common_widgets.dart';
import 'package:know_your_expenses/features/common_widgets/finance_bottom_sheet.dart';
import 'helpers/finance_fonts.dart';

void main() {
  setUpAll(loadFinanceFonts);
  String? selection;
  Future<void> pump(WidgetTester tester, {bool reducedMotion = false}) async {
    tester.view.physicalSize = const Size(430, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    selection = null;
    await tester.pumpWidget(
      MaterialApp(
        theme: financeTheme(ThemeData(useMaterial3: true)),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reducedMotion),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                selection = await showFinanceBottomSheet<String>(
                  context: context,
                  builder: (sheetContext) => FinanceBottomSheet(
                    title: 'Choose category',
                    subtitle: 'Select a category',
                    fraction: .65,
                    child: ListView(
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(sheetContext, 'food'),
                          child: const Text('Food'),
                        ),
                      ],
                    ),
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Sheet moves over multiple frames and returns the selected value after closing',
    (tester) async {
      await pump(tester);
      await tester.tap(find.text('Open'));
      await tester.pump();
      final initialTop = tester.getTopLeft(find.byType(BottomSheet)).dy;
      await tester.pump(const Duration(milliseconds: 80));
      final movingTop = tester.getTopLeft(find.byType(BottomSheet)).dy;
      expect(movingTop, lessThan(initialTop));
      await tester.pumpAndSettle();
      final settledTop = tester.getTopLeft(find.byType(BottomSheet)).dy;
      expect(settledTop, lessThan(movingTop));
      await tester.tap(find.text('Food'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(
        tester.getTopLeft(find.byType(BottomSheet)).dy,
        greaterThan(settledTop),
      );
      await tester.pumpAndSettle();
      expect(selection, 'food');
      expect(find.byType(BottomSheet), findsNothing);
    },
  );

  testWidgets(
    'Reduced motion opens immediately and keeps barrier dismissal available',
    (tester) async {
      await pump(tester, reducedMotion: true);
      await tester.tap(find.text('Open'));
      await tester.pump();
      final route = ModalRoute.of(
        tester.element(find.byType(FinanceBottomSheet)),
      )!;
      expect(route.animation!.value, 1);
      expect(
        find.byKey(const ValueKey('finance-bottom-sheet-content-fade')),
        findsNothing,
      );
      await tester.tapAt(const Offset(12, 12));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
    },
  );

  testWidgets('Dragging the handle dismisses the native sheet', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final sheet = tester.getRect(find.byType(BottomSheet));
    await tester.flingFrom(
      Offset(sheet.center.dx, sheet.top + 16),
      const Offset(0, 500),
      1200,
    );
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
  });
}
