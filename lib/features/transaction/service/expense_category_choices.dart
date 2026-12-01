import '../model/model_transaction.dart';

/// Prefer recent usage within the selected space, retaining Other as the fallback.
List<CategoryModel> expenseCategoryChoices(
  List<CategoryModel> categories,
  List<TransactionModel> transactions,
  CategoryModel selected,
) {
  final latest = <(String?, String), DateTime>{};
  for (final transaction in transactions.where((t) => t.isExpense)) {
    final scope = transaction.categoryGroupId == ''
        ? null
        : transaction.categoryGroupId ?? transaction.groupId;
    final key = (scope, transaction.categoryId);
    if (latest[key] == null || transaction.date.isAfter(latest[key]!)) {
      latest[key] = transaction.date;
    }
  }
  final recent =
      categories.where((c) => latest.containsKey((c.groupId, c.id))).toList()
        ..sort(
          (a, b) =>
              latest[(b.groupId, b.id)]!.compareTo(latest[(a.groupId, a.id)]!),
        );
  final fallback = ['other', 'food', 'transport', 'groceries', 'shopping'];
  final result = <CategoryModel>[];
  void add(CategoryModel? category) {
    if (category != null &&
        !result.any(
          (c) => c.id == category.id && c.groupId == category.groupId,
        )) {
      result.add(category);
    }
  }

  add(categories.where((c) => c.id == 'other').firstOrNull);
  for (final category in recent) {
    add(category);
  }
  for (final id in fallback) {
    add(categories.where((c) => c.id == id).firstOrNull);
  }
  for (final category in categories) {
    add(category);
  }
  final visible = result.take(5).toList();
  if (!visible.any(
    (c) => c.id == selected.id && c.groupId == selected.groupId,
  )) {
    visible.insert(visible.isEmpty ? 0 : 1, selected);
    if (visible.length > 5) visible.removeLast();
  }
  return visible;
}
