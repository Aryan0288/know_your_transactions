import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:know_your_expenses/features/transaction/model/model_transaction.dart';
import 'package:know_your_expenses/features/transaction/view/page_show_all_expenses.dart';
import 'package:know_your_expenses/features/transaction/view_model/view_model_transaction.dart';

void main() {
  final category = CategoryModel(
    id: 'custom',
    name: 'Gym',
    iconCodePoint: Icons.category.codePoint,
    colorValue: Colors.teal.toARGB32(),
  );

  testWidgets(
    'Category view has its own title, empty state and back navigation',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            allCategoryDefinitionsProvider.overrideWith((ref) => []),
            categoryUsageProvider(category).overrideWith((ref) async => []),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ShowAllExpensesPage(categoryFilter: category),
                    ),
                  ),
                  child: const Text('Categories'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Categories'));
      await tester.pumpAndSettle();
      expect(find.text('Gym transactions'), findsOneWidget);
      expect(find.text('No transactions in this category'), findsOneWidget);
      expect(find.text('Back to categories'), findsOneWidget);
      await tester.tap(find.text('Back to categories'));
      await tester.pumpAndSettle();
      expect(find.text('Categories'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'A failed usage check shows Retry instead of claiming zero usage',
    (tester) async {
      int attempts = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            allCategoryDefinitionsProvider.overrideWith((ref) => []),
            categoryUsageProvider(category).overrideWith((ref) async {
              attempts++;
              throw StateError('Offline');
            }),
          ],
          child: MaterialApp(
            home: ShowAllExpensesPage(categoryFilter: category),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Could not verify category transactions.'),
        findsOneWidget,
      );
      expect(find.text('No transactions in this category'), findsNothing);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(tester.takeException(), isNull);
    },
  );
}
