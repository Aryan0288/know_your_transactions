import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:know_your_expenses/features/common_widgets/finance_widgets.dart';
import 'package:know_your_expenses/features/transaction/model/model_expense_form.dart';
import 'package:know_your_expenses/features/transaction/model/model_transaction.dart';
import 'package:know_your_expenses/features/transaction/view/page_add_expenses.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/add_expense/expense_category_tile.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/add_expense/expense_header_value.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/new_category_sheet.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/category_icon.dart';
import 'package:know_your_expenses/features/transaction/view_model/view_model_add_expenses.dart';
import 'package:know_your_expenses/features/transaction/view_model/view_model_transaction.dart';

import 'helpers/expense_form_fixtures.dart';
import 'helpers/finance_fonts.dart';

CategoryModel customCategory(String name, {String icon = 'gym'}) =>
    CategoryModel(
      id: 'custom-gym',
      name: name,
      iconCodePoint: Icons.fitness_center.codePoint,
      colorValue: FinanceColors.green.toARGB32(),
      iconKey: icon,
    );
final _customs = NotifierProvider<_Customs, List<CategoryModel>>(_Customs.new);

class _Customs extends Notifier<List<CategoryModel>> {
  @override
  List<CategoryModel> build() => [customCategory('Gym')];
  void set(List<CategoryModel> value) => state = value;
}

class _CategoryWriter extends TransactionViewModel {
  _CategoryWriter(super.ref);
  @override
  Future<CategoryModel?> addCategory({
    required String name,
    required IconData icon,
    required Color color,
    required String iconKey,
  }) async {
    final category = CategoryModel(
      id: 'new-category',
      name: name,
      iconCodePoint: icon.codePoint,
      colorValue: color.toARGB32(),
      iconKey: iconKey,
    );
    ref.read(_customs.notifier).set([...ref.read(_customs), category]);
    return category;
  }

  @override
  Future<CategoryModel?> updateCategory({
    required CategoryModel category,
    required String name,
    required String iconKey,
  }) async {
    final updated = customCategory(name, icon: iconKey);
    ref.read(_customs.notifier).set([updated]);
    return updated;
  }

  @override
  Future<void> deleteCategory(CategoryModel category) async =>
      ref.read(_customs.notifier).set([]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFinanceFonts);

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    AddExpensePage page = const AddExpensePage(),
    ExpenseTransactionWriter? writer,
    bool used = false,
    double width = 390,
    double height = 980,
    double scale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, height);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    if (Platform.environment['EXPENSE_SCREEN_CAPTURE'] == '1') {
      await tester.runAsync(() async {
        for (final asset in CategoryIcon.assets.values) {
          final codec = await ui.instantiateImageCodec(
            await File(asset).readAsBytes(),
            targetWidth: 34,
          );
          final frame = await codec.getNextFrame();
          final key = await ResizeImage(
            AssetImage(asset),
            width: 34,
          ).obtainKey(ImageConfiguration.empty);
          PaintingBinding.instance.imageCache.putIfAbsent(
            key,
            () => OneFrameImageStreamCompleter(
              SynchronousFuture(ImageInfo(image: frame.image)),
            ),
          );
          codec.dispose();
        }
      });
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: expenseTestOverrides(
          writer: writer,
          extra: [
            categoriesProvider.overrideWith(
              (ref) =>
                  Stream.value([...kDefaultCategories, ...ref.watch(_customs)]),
            ),
            allCategoryDefinitionsProvider.overrideWith(
              (ref) => ref.watch(_customs),
            ),
            transactionViewModelProvider.overrideWith(
              (ref) => _CategoryWriter(ref),
            ),
            categoryUsageProvider.overrideWith(
              (ref, category) async => used ? [expenseTestTransaction()] : [],
            ),
            addExpenseCompletionProvider.overrideWith(
              (ref) =>
                  (close) => close(),
            ),
          ],
        ),
        child: MaterialApp(
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: FinanceColors.green),
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: RepaintBoundary(
              key: const ValueKey('expense-screen-capture'),
              child: child!,
            ),
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(builder: (_) => page),
                ),
                child: const Text('Open entry'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open entry'));
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(AddExpensePage)),
    );
  }

  Future<void> choose(WidgetTester tester, String query) async {
    await tester.tap(find.text('View all'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Search categories'),
      query,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ExpenseCategoryTile).last);
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, String name) async {
    if (Platform.environment['EXPENSE_SCREEN_CAPTURE'] != '1') return;
    final previous = debugDisableShadows;
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('expense-screen-capture')),
    );
    try {
      debugDisableShadows = false;
      boundary.markNeedsPaint();
      await tester.pump();
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1.5);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'C:/Users/91975/.codex/visualizations/2026/11/17/01a1e855-37fb-7fb1-9203-e134ff3ccac7/add-expense-implemented-$name.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    } finally {
      debugDisableShadows = previous;
    }
  }

  testWidgets(
    'Amount moves continuously into the toolbar and reverses without losing input',
    (tester) async {
      await pump(
        tester,
        height: 760,
        page: const AddExpensePage(initialAmount: 1299.50),
      );
      final scroll = tester
          .widget<CustomScrollView>(
            find.byKey(const ValueKey('expense-header-scroll')),
          )
          .controller!;
      final value = find.byType(ExpenseHeaderValue);
      final header = tester.widget<SliverPersistentHeader>(
        find.byType(SliverPersistentHeader),
      );
      final collapseRange =
          header.delegate.maxExtent - header.delegate.minExtent;
      final expanded = tester.getRect(value);
      final back = tester.getRect(find.byTooltip('Back'));
      Future<void> checkBackPaint() async {
        final icon = tester.getRect(find.byIcon(Icons.arrow_back_rounded));
        await tester.runAsync(() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('expense-screen-capture')),
          );
          final image = await boundary.toImage();
          final data = await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          final pixels = data!.buffer.asUint8List();
          var visible = 0;
          for (var y = icon.top.ceil(); y < icon.bottom.floor(); y++) {
            for (var x = icon.left.ceil(); x < icon.right.floor(); x++) {
              final index = (y * image.width + x) * 4;
              if (pixels[index] > 245 &&
                  pixels[index + 1] > 245 &&
                  pixels[index + 2] > 245) {
                visible++;
              }
            }
          }
          image.dispose();
          expect(
            visible,
            greaterThan(0),
            reason: 'Back arrow must remain painted during collapse',
          );
        });
      }

      await checkBackPaint();
      var previous = expanded;
      for (final fraction in [.25, .5, .75, 1.0]) {
        scroll.jumpTo(collapseRange * fraction);
        await tester.pump();
        final current = tester.getRect(value);
        expect(current.top, lessThan(previous.top));
        expect(current.height, lessThanOrEqualTo(previous.height));
        expect(find.text('₹1,299.50'), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(tester.getRect(find.byTooltip('Back')), back);
        await checkBackPaint();
        previous = current;
      }
      expect(previous.bottom, lessThanOrEqualTo(56));
      scroll.jumpTo(0);
      await tester.pump();
      expect(tester.getRect(value), expanded);
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pump();
      final end = scroll.offset;
      await tester.tap(find.byKey(const ValueKey('compact-amount')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 160));
      expect(scroll.offset, inExclusiveRange(0, end));
      await tester.pumpAndSettle();
      expect(scroll.offset, 0);
      final editable = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(const ValueKey('expense-amount')),
          matching: find.byType(EditableText),
        ),
      );
      expect(editable.focusNode.hasFocus, isTrue);
      expect(editable.controller.text, '1299.50');
    },
  );

  testWidgets(
    'Manual expense validates inline, searches categories, preserves paise and closes after save',
    (tester) async {
      final previousShadows = debugDisableShadows;
      try {
        if (Platform.environment['EXPENSE_SCREEN_CAPTURE'] == '1') {
          debugDisableShadows = false;
        }
        ExpenseSubmission? saved;
        await pump(
          tester,
          width: 430,
          writer: (submission) async {
            saved = submission;
            return true;
          },
        );
        await tester.tap(find.text('Save Expense'));
        await tester.pumpAndSettle();
        expect(find.textContaining('valid amount'), findsWidgets);
        await tester.enterText(
          find
              .byKey(const ValueKey('expense-amount'))
              .findDescendantTextFormField,
          '1299.50',
        );
        await choose(tester, 'electronics');
        expect(find.text('Electronics & Accessories'), findsWidgets);
        await tester.enterText(
          find
              .byKey(const ValueKey('expense-description'))
              .findDescendantTextFormField,
          'Wireless mouse',
        );
        await tester.pumpAndSettle();
        await capture(tester, 'main');
        await tester.tap(find.text('Yesterday'));
        await tester.tap(find.text('Save Expense'));
        await tester.pumpAndSettle();
        expect(saved!.amount, 1299.50);
        expect(saved!.category.id, 'electronics');
        expect(saved!.description, 'Wireless mouse');
        expect(saved!.date.day, 20);
        expect(find.text('Open entry'), findsOneWidget);
        expect(find.byType(AddExpensePage), findsNothing);
        expect(tester.takeException(), isNull);
      } finally {
        debugDisableShadows = previousShadows;
      }
    },
  );

  testWidgets(
    'New category can choose a supplied icon and immediately be used in an expense',
    (tester) async {
      ExpenseSubmission? saved;
      await pump(
        tester,
        page: const AddExpensePage(initialAmount: 120),
        writer: (submission) async {
          saved = submission;
          return true;
        },
      );
      await tester.tap(find.byTooltip('Add category'));
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(NewCategorySheet),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.first, 'Movie nights');
      await tester.enterText(fields.at(1), 'cinema');
      await tester.pumpAndSettle();
      final cinema = find.widgetWithText(InkWell, 'Cinema');
      await tester.ensureVisible(cinema);
      await tester.tap(cinema);
      await tester.tap(find.text('Add category'));
      await tester.pumpAndSettle();
      expect(find.text('Movie nights'), findsWidgets);
      expect(find.byTooltip('Manage Movie nights'), findsOneWidget);
      await tester.tap(find.text('Save Expense'));
      await tester.pumpAndSettle();
      expect(saved!.category.iconKey, 'cinema');
      expect(saved!.category.name, 'Movie nights');
    },
  );

  testWidgets(
    'A custom group split blocks an unbalanced save and writes exact shares after correction',
    (tester) async {
      ExpenseSubmission? saved;
      await pump(
        tester,
        page: const AddExpensePage(initialAmount: 10, initialGroupId: 'trip'),
        writer: (submission) async {
          saved = submission;
          return true;
        },
      );
      await tester.ensureVisible(find.text('Custom'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Custom'));
      await tester.pumpAndSettle();
      final share = find
          .byKey(const ValueKey('expense-share-user-true'))
          .findDescendantTextFormField;
      await tester.ensureVisible(share);
      await tester.enterText(share, '0');
      await tester.tap(find.text('Save Expense'));
      await tester.pumpAndSettle();
      expect(saved, isNull);
      expect(find.textContaining('add up'), findsWidgets);
      await tester.ensureVisible(share);
      await tester.enterText(share, '3.34');
      await tester.tap(find.text('Save Expense'));
      await tester.pumpAndSettle();
      expect(saved!.splitAmounts, {'user': 3.34, 'aman': 3.33, 'riya': 3.33});
      expect(saved!.groupId, 'trip');
    },
  );

  testWidgets(
    'Discard exits without writing and income keeps the existing Cash/Online flow',
    (tester) async {
      ExpenseSubmission? saved;
      await pump(
        tester,
        writer: (submission) async {
          saved = submission;
          return true;
        },
      );
      await tester.enterText(
        find
            .byKey(const ValueKey('expense-amount'))
            .findDescendantTextFormField,
        '35.50',
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(AddExpensePage), findsNothing);
      expect(saved, isNull);
      await tester.tap(find.text('Open entry'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('expense-received')));
      await tester.pumpAndSettle();
      expect(find.text('Add Income'), findsOneWidget);
      expect(find.text('Cash'), findsWidgets);
      await tester.enterText(
        find
            .byKey(const ValueKey('expense-amount'))
            .findDescendantTextFormField,
        '75.25',
      );
      await tester.tap(find.text('Save Income'));
      await tester.pumpAndSettle();
      expect(saved!.isExpense, isFalse);
      expect(saved!.category.id, 'cash');
      expect(saved!.amount, 75.25);
    },
  );

  testWidgets(
    'Save stays reachable above the keyboard while entering a description',
    (tester) async {
      await pump(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final note = find
          .byKey(const ValueKey('expense-description'))
          .findDescendantTextFormField;
      await tester.ensureVisible(note);
      await tester.enterText(note, 'A note while the keyboard is open');
      await tester.pumpAndSettle();
      final button = find.byType(ElevatedButton);
      expect(tester.getBottomLeft(button).dy, lessThanOrEqualTo(660));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Custom category edit/delete remain discoverable; used-category deletion is blocked',
    (tester) async {
      await pump(tester, used: true);
      await choose(tester, 'gym');
      await tester.tap(find.byTooltip('Manage Gym'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit', skipOffstage: false).last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find
            .descendant(
              of: find.byType(NewCategorySheet),
              matching: find.byType(TextField),
            )
            .first,
        'Training',
      );
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('Training'), findsWidgets);
      await tester.tap(find.byTooltip('Manage Training'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(find.text('Category in use'), findsOneWidget);
      expect(find.text('View transactions'), findsOneWidget);
      expect(find.textContaining('Change their category'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Training'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Unused custom category confirms deletion and resets selected category to Other',
    (tester) async {
      await pump(tester);
      await choose(tester, 'gym');
      await tester.tap(find.byTooltip('Manage Gym'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(find.text('Delete Gym?'), findsOneWidget);
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(find.text('Gym deleted'), findsOneWidget);
      expect(find.byTooltip('Manage Gym'), findsNothing);
      expect(find.text('Other'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Back protects a draft and duplicate save taps cannot send two writes',
    (tester) async {
      final pending = Completer<bool>();
      var writes = 0;
      await pump(
        tester,
        writer: (_) {
          writes++;
          return pending.future;
        },
      );
      await tester.enterText(
        find
            .byKey(const ValueKey('expense-amount'))
            .findDescendantTextFormField,
        '25.75',
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Discard this entry?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Expense'));
      await tester.pump();
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(writes, 1);
      pending.complete(false);
      await tester.pumpAndSettle();
      expect(find.textContaining('Could not save.'), findsOneWidget);
      final field = tester.widget<TextFormField>(
        find
            .byKey(const ValueKey('expense-amount'))
            .findDescendantTextFormField,
      );
      expect(field.controller!.text, '25.75');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Wages retain recipient/payment mode and require confirmation', (
    tester,
  ) async {
    ExpenseSubmission? saved;
    await pump(
      tester,
      page: const AddExpensePage(
        initialAmount: 450.25,
        initialGroupId: 'wages',
        initialRecipientId: 'riya',
        initialPaymentMode: 'online',
      ),
      writer: (submission) async {
        saved = submission;
        return true;
      },
    );
    await tester.tap(find.text('Save Wages'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Confirm wages payment'), findsOneWidget);
    expect(saved, isNull);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(saved!.splitWith, ['riya']);
    expect(saved!.paymentMode, 'online');
    expect(saved!.groupId, 'wages');
    expect(find.byType(AddExpensePage), findsNothing);
  });

  testWidgets(
    'Custom calendar commits only on Use date and preserves the edited timestamp',
    (tester) async {
      final source = expenseTestTransaction();
      ExpenseSubmission? saved;
      await pump(
        tester,
        width: 430,
        page: AddExpensePage(editTransaction: source),
        writer: (submission) async {
          saved = submission;
          return true;
        },
      );
      final chooseDate = find.byKey(const ValueKey('date-Choose date'));
      Future<void> openCalendar() async {
        await tester.ensureVisible(chooseDate);
        await tester.pumpAndSettle();
        await tester.tap(chooseDate);
        await tester.pumpAndSettle();
      }

      Finder day(int value) => find.descendant(
        of: find.byType(CalendarDatePicker),
        matching: find.text('$value'),
      );
      await openCalendar();
      final calendar = tester.widget<CalendarDatePicker>(
        find.byType(CalendarDatePicker),
      );
      expect(calendar.initialDate, DateUtils.dateOnly(source.date));
      expect(calendar.lastDate, DateUtils.dateOnly(expenseTestNow));
      await capture(tester, 'calendar');
      await tester.tap(day(14));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('15 Aug 2026'), findsOneWidget);
      await openCalendar();
      await tester.tap(day(14));
      // Confirm before the selected-date summary has rebuilt.
      await tester.tap(find.text('Use date'));
      await tester.pumpAndSettle();
      expect(find.text('14 Aug 2026'), findsOneWidget);
      expect(find.text('14 Aug'), findsOneWidget);
      expect(
        tester
            .widget<TextButton>(chooseDate)
            .style!
            .backgroundColor!
            .resolve({}),
        FinanceColors.green,
      );
      await capture(tester, 'custom-date');
      await tester.tap(find.text('Update Transaction'));
      await tester.pumpAndSettle();
      expect(
        saved!.date,
        DateTime(
          2026,
          8,
          14,
          source.date.hour,
          source.date.minute,
          source.date.second,
        ),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Calendar retains access to older saved dates after changing the selection',
    (tester) async {
      final original = expenseTestTransaction();
      final source = TransactionModel.fromMap({
        ...original.toMap(),
        'date': DateTime(1999, 8, 15, 10, 12).toIso8601String(),
      }, original.id);
      await pump(tester, page: AddExpensePage(editTransaction: source));
      final chooseDate = find.byKey(const ValueKey('date-Choose date'));
      await tester.ensureVisible(chooseDate);
      await tester.pumpAndSettle();
      await tester.tap(chooseDate);
      await tester.pumpAndSettle();
      var calendar = tester.widget<CalendarDatePicker>(
        find.byType(CalendarDatePicker),
      );
      expect(calendar.firstDate, DateTime(1999));
      await tester.tap(
        find.descendant(
          of: find.byType(CalendarDatePicker),
          matching: find.text('14'),
        ),
      );
      await tester.pumpAndSettle();
      calendar = tester.widget<CalendarDatePicker>(
        find.byType(CalendarDatePicker),
      );
      expect(calendar.firstDate, DateTime(1999));
      await tester.tap(
        find.descendant(
          of: find.byType(CalendarDatePicker),
          matching: find.byIcon(Icons.arrow_drop_down),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('2001'));
      await tester.pumpAndSettle();
      calendar = tester.widget<CalendarDatePicker>(
        find.byType(CalendarDatePicker),
      );
      expect(calendar.initialDate?.year, 2001);
      expect(calendar.firstDate, DateTime(1999));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('15 Aug 1999'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Long labels fit a narrow screen with large text and still allow date/group interaction',
    (tester) async {
      final source = expenseTestTransaction();
      await pump(
        tester,
        width: 320,
        scale: 1.6,
        page: AddExpensePage(editTransaction: source),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Update Transaction'), findsOneWidget);
      final chooseDate = find.byKey(const ValueKey('date-Choose date'));
      await tester.ensureVisible(chooseDate);
      await tester.pumpAndSettle();
      await tester.tap(chooseDate);
      await tester.pumpAndSettle();
      expect(find.byType(CalendarDatePicker), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}

extension on Finder {
  Finder get findDescendantTextFormField =>
      find.descendant(of: this, matching: find.byType(TextFormField));
}
