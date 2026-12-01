import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:know_your_expenses/features/transaction/model/model_transaction.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/new_category_sheet.dart';
import 'package:know_your_expenses/features/transaction/view_model/view_model_transaction.dart';

void main() {
  CategoryModel category(
    String name, {
    String id = 'custom',
    String? groupId,
    String icon = 'gym',
  }) => CategoryModel(
    id: id,
    name: name,
    iconCodePoint: Icons.category.codePoint,
    colorValue: Colors.teal.toARGB32(),
    iconKey: icon,
    groupId: groupId,
  );

  TransactionModel transaction({String? scope, String? groupId}) =>
      TransactionModel(
        id: 'payment',
        amount: 1200,
        description: 'Membership renewal',
        categoryId: 'custom',
        categoryName: 'Gym',
        iconCodePoint: Icons.category.codePoint,
        colorValue: Colors.teal.toARGB32(),
        date: DateTime(2026, 11, 18),
        userId: 'owner',
        iconKey: 'gym',
        categoryGroupId: scope,
        groupId: groupId,
        isShared: groupId != null,
        smsHash: 'hash',
        bankAccount: 'XX1234',
        refNumber: '123456',
        rawSmsBody: 'INR 1200 debited',
        splitWith: groupId == null ? null : ['friend'],
        splitAmounts: groupId == null ? null : {'friend': 600},
      );

  test(
    'Personal transaction stream reacts to category edits without changing stored payments',
    () async {
      final row = transaction();
      final definitions = StateProvider<List<CategoryModel>>((ref) => []);
      final container = ProviderContainer(
        overrides: [
          rawPersonalTransactionsStreamProvider.overrideWith(
            (ref) => Stream.value([row]),
          ),
          allCategoryDefinitionsProvider.overrideWith(
            (ref) => ref.watch(definitions),
          ),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        personalTransactionsStreamProvider,
        (_, next) {},
      );
      addTearDown(subscription.close);
      expect(
        (await container.read(
          personalTransactionsStreamProvider.future,
        )).single.categoryName,
        'Gym',
      );
      container.read(definitions.notifier).state = [
        category('Fitness', icon: 'fitness'),
      ];
      final updated = (await container.read(
        personalTransactionsStreamProvider.future,
      )).single;
      expect(updated.categoryName, 'Fitness');
      expect(updated.iconKey, 'fitness');
      expect(updated.amount, 1200);
      expect(updated.id, row.id);
      expect(row.categoryName, 'Gym');
    },
  );

  test(
    'Rename resolves on historical rows while the payment and category IDs stay stable',
    () {
      final old = transaction();
      final current = resolveTransactionCategory(old, [
        category('Fitness', icon: 'fitness'),
      ]);
      expect(current.categoryName, 'Fitness');
      expect(current.iconKey, 'fitness');
      final financial = {...current.toMap()}
        ..remove('categoryName')
        ..remove('iconKey')
        ..remove('categoryGroupId');
      final before = {...old.toMap()}
        ..remove('categoryName')
        ..remove('iconKey')
        ..remove('categoryGroupId');
      expect(financial, before);
      expect(current.id, old.id);
      expect(
        resolveTransactionCategory(current, [
          category('Fitness', icon: 'fitness'),
        ]).toMap(),
        current.toMap(),
      );
    },
  );

  test('Identical IDs in personal and group categories remain independent', () {
    final definitions = [
      category('Personal fitness'),
      category('Group gym', groupId: 'family'),
    ];
    expect(
      resolveTransactionCategory(
        transaction(scope: ''),
        definitions,
      ).categoryName,
      'Personal fitness',
    );
    expect(
      resolveTransactionCategory(
        transaction(scope: 'family', groupId: 'family'),
        definitions,
      ).categoryName,
      'Group gym',
    );
    expect(
      resolveTransactionCategory(
        transaction(scope: '', groupId: 'family'),
        definitions,
      ).categoryName,
      'Personal fitness',
    );
    expect(
      resolveTransactionCategory(
        transaction(groupId: 'family'),
        definitions,
      ).categoryName,
      'Group gym',
    );
    expect(
      resolveTransactionCategory(
        transaction(scope: 'unavailable'),
        definitions,
      ).categoryName,
      'Gym',
    );
    final missing = transaction();
    expect(resolveTransactionCategory(missing, []), same(missing));
  });

  test(
    'Legacy personal payments using an unambiguous group category still resolve',
    () {
      final row = transaction();
      expect(
        resolveTransactionCategory(row, [
          category('Fitness', groupId: 'family'),
        ]).categoryName,
        'Fitness',
      );
      expect(
        TransactionModel.fromMap(
          transaction(scope: 'family').toMap(),
          'payment',
        ).categoryGroupId,
        'family',
      );
    },
  );

  testWidgets(
    'Edit pre-fills name and artwork, allows the same name, and saves the chosen icon',
    (tester) async {
      String? savedName, savedIcon;
      final original = category('Gym');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NewCategorySheet(
              initialCategory: original,
              existingCategories: [
                original,
                category('Food', id: 'food'),
              ],
              onSave: (name, icon) async {
                savedName = name;
                savedIcon = icon;
                return null;
              },
            ),
          ),
        ),
      );
      expect(find.text('Edit category'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        'Gym',
      );
      expect(find.text('Gym icon'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(1), 'fitness');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.widgetWithText(InkWell, 'Fitness'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, 'Fitness'));
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(savedName, 'Gym');
      expect(savedIcon, 'fitness');
      expect(find.text('Category already exists'), findsNothing);
      expect(find.textContaining('Could not save.'), findsOneWidget);
    },
  );

  testWidgets('Edit rejects duplicate names and displays permission errors', (
    tester,
  ) async {
    int calls = 0;
    final original = category('Gym');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NewCategorySheet(
            initialCategory: original,
            existingCategories: [
              original,
              category('Food', id: 'food'),
            ],
            onSave: (name, icon) async {
              calls++;
              throw CategoryUpdateException(
                'Only group admins can edit group categories.',
              );
            },
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField).first, ' FOOD ');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(find.text('Category already exists'), findsOneWidget);
    expect(calls, 0);
    await tester.enterText(find.byType(TextField).first, 'Fitness');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(
      find.text('Only group admins can edit group categories.'),
      findsOneWidget,
    );
    expect(find.text('Save changes'), findsOneWidget);
  });
}
