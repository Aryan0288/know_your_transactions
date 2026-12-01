import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:know_your_expenses/features/transaction/model/model_transaction.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/category_icon.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/new_category_sheet.dart';
import 'package:know_your_expenses/features/transaction/view_model/view_model_transaction.dart';

void main() {
  CategoryModel category(String name, {String? iconKey}) => CategoryModel(
    id: 'custom',
    name: name,
    iconCodePoint: Icons.category.codePoint,
    colorValue: Colors.teal.toARGB32(),
    iconKey: iconKey,
  );

  test(
    'Merged picker has one Other at the end and preserves saved artwork',
    () async {
      final container = ProviderContainer(
        overrides: [
          personalCategoriesStreamProvider.overrideWith(
            (ref) => Stream.value([
              category(' other '),
              category('Gym', iconKey: 'fitness'),
            ]),
          ),
          groupCategoriesStreamProvider.overrideWith(
            (ref) => Stream.value([category('OTHER'), category(' gym ')]),
          ),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(categoriesProvider, (_, next) {});
      addTearDown(subscription.close);
      await container.read(personalCategoriesStreamProvider.future);
      await container.read(groupCategoriesStreamProvider.future);
      final merged = await container.read(categoriesProvider.future);
      expect(
        merged.where((c) => normalizedCategoryName(c.name) == 'other').length,
        1,
      );
      expect(merged.last.id, 'other');
      expect(
        merged
            .where((c) => normalizedCategoryName(c.name) == 'gym')
            .single
            .iconKey,
        'fitness',
      );
    },
  );

  test('Icon choice survives storage; older records still load', () {
    final selected = category('Training', iconKey: 'gym');
    expect(CategoryModel.fromMap(selected.toMap(), 'id').iconKey, 'gym');
    final tx = TransactionModel(
      id: 't',
      amount: 80,
      description: 'Training',
      categoryId: selected.id,
      categoryName: selected.name,
      iconCodePoint: selected.iconCodePoint,
      colorValue: selected.colorValue,
      iconKey: selected.iconKey,
      date: DateTime(2026, 11, 18),
      userId: 'u',
    );
    expect(TransactionModel.fromMap(tx.toMap(), 't').iconKey, 'gym');
    final legacy = tx.toMap()..remove('iconKey');
    expect(TransactionModel.fromMap(legacy, 't').iconKey, isNull);
    expect(CategoryIcon.assets.keys.toSet(), CategoryIcon.labels.keys.toSet());
    expect(CategoryIcon.assets.length, 59);
  });

  testWidgets('Search, reusable icon, live preview and save work on a phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final previewKey = GlobalKey();
    CategoryModel? saved;
    final fontPath = Platform.environment['CATEGORY_PREVIEW_FONT'];
    if (fontPath != null) {
      final bytes = File(fontPath).readAsBytesSync();
      final loader = FontLoader('Manrope')
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
    }
    final materialFont = Platform.environment['CATEGORY_PREVIEW_MATERIAL_FONT'];
    if (materialFont != null) {
      final bytes = File(materialFont).readAsBytesSync();
      final loader = FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
    }
    await tester.pumpWidget(
      RepaintBoundary(
        key: previewKey,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  saved = await showModalBottomSheet<CategoryModel>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => NewCategorySheet(
                      existingCategories: [
                        category('Personal training', iconKey: 'gym'),
                      ],
                      onSave: (name, icon) async =>
                          category(name, iconKey: icon),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Gym membership');
    await tester.enterText(find.byType(TextField).at(1), 'gym');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(InkWell, 'Gym'));
    await tester.pumpAndSettle();
    expect(find.text('Gym membership'), findsWidgets);
    expect(find.text('Gym icon'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), '');
    await tester.runAsync(() async {
      for (final image in tester.widgetList<Image>(find.byType(Image))) {
        await precacheImage(
          image.image,
          tester.element(find.byType(NewCategorySheet)),
        );
      }
    });
    await tester.pumpAndSettle();
    if (Platform.environment['CATEGORY_CREATION_PREVIEW'] == '1') {
      await tester.runAsync(() async {
        final boundary =
            previewKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          '.dart_tool/new_category_preview.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
    await tester.tap(find.text('Add category'));
    await tester.pumpAndSettle();
    expect(saved!.name, 'Gym membership');
    expect(saved!.iconKey, 'gym');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Blank and duplicate names stay open; failed save can be retried',
    (tester) async {
      int calls = 0;
      final pending = Completer<CategoryModel?>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NewCategorySheet(
              existingCategories: [category('Gym')],
              onSave: (name, icon) {
                calls++;
                return pending.future;
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('Add category'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a category name'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), ' GYM ');
      await tester.tap(find.text('Add category'));
      await tester.pumpAndSettle();
      expect(find.text('Category already exists'), findsOneWidget);
      expect(calls, 0);
      await tester.enterText(find.byType(TextField).at(0), 'Yoga');
      await tester.tap(find.text('Add category'));
      await tester.pump();
      expect(find.text('Saving…'), findsOneWidget);
      expect(calls, 1);
      pending.complete(null);
      await tester.pumpAndSettle();
      expect(find.textContaining('Could not save.'), findsOneWidget);
      expect(find.text('Add category'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
