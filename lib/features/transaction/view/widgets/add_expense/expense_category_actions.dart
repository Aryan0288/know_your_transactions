import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/finance_widgets.dart';
import '../../../../common_widgets/finance_bottom_sheet.dart';
import '../../../model/model_transaction.dart';
import '../../../service/category_usage_service.dart';
import '../../../view_model/view_model_transaction.dart';
import '../../page_show_all_expenses.dart';
import '../new_category_sheet.dart';

/// Presents category actions; the existing service remains responsible for permissions
/// and the atomic usage recheck before a category can be deleted.
class ExpenseCategoryActions {
  final BuildContext context;
  final WidgetRef ref;
  final ValueChanged<CategoryModel> onSelected;
  final ValueChanged<CategoryModel> onUpdated;
  final ValueChanged<CategoryModel> onDeleted;
  bool _busy = false;
  ExpenseCategoryActions({
    required this.context,
    required this.ref,
    required this.onSelected,
    required this.onUpdated,
    required this.onDeleted,
  });

  List<CategoryModel> get _categories =>
      ref.read(categoriesProvider).asData?.value ?? kDefaultCategories;

  Future<void> create() async {
    if (_busy) return;
    _busy = true;
    try {
      final category = await showFinanceBottomSheet<CategoryModel>(
        context: context,
        builder: (_) => NewCategorySheet(
          existingCategories: _categories,
          onSave: (name, iconKey) => ref
              .read(transactionViewModelProvider.notifier)
              .addCategory(
                name: name,
                iconKey: iconKey,
                icon: Icons.category,
                color: FinanceColors.green,
              ),
        ),
      );
      if (context.mounted && category != null) onSelected(category);
    } finally {
      _busy = false;
    }
  }

  Future<void> manage(CategoryModel category) async {
    if (_busy) return;
    _busy = true;
    HapticFeedback.lightImpact();
    try {
      final action = await showModalBottomSheet<String>(
        context: context,
        useSafeArea: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (sheetContext) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  category.name,
                  style: financeTextStyle(18, weight: FontWeight.w700),
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.edit_outlined,
                  color: FinanceColors.green,
                ),
                title: const Text('Edit'),
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.pop(sheetContext, 'edit');
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: FinanceColors.expense,
                ),
                title: Text(
                  'Delete',
                  style: financeTextStyle(14, color: FinanceColors.expense),
                ),
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.pop(sheetContext, 'delete');
                },
              ),
            ],
          ),
        ),
      );
      if (!context.mounted) return;
      if (action == 'edit') await _edit(category);
      if (action == 'delete') await _delete(category);
    } finally {
      _busy = false;
    }
  }

  Future<void> _edit(CategoryModel original) async {
    final updated = await showFinanceBottomSheet<CategoryModel>(
      context: context,
      builder: (_) => NewCategorySheet(
        initialCategory: original,
        existingCategories: _categories,
        onSave: (name, iconKey) => ref
            .read(transactionViewModelProvider.notifier)
            .updateCategory(category: original, name: name, iconKey: iconKey),
      ),
    );
    if (context.mounted && updated != null) onUpdated(updated);
  }

  Future<void> _inUse(CategoryModel category, int count) async {
    final view = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Category in use'),
        content: Text(
          'This category is used in $count ${count == 1 ? 'transaction' : 'transactions'}. '
          'Change their category or delete those transactions before deleting it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('View transactions'),
          ),
        ],
      ),
    );
    if (context.mounted && view == true) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => ShowAllExpensesPage(categoryFilter: category),
        ),
      );
      if (context.mounted) ref.invalidate(categoryUsageProvider(category));
    }
  }

  Future<void> _delete(CategoryModel category) async {
    ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? progress;
    void closeProgress() {
      if (context.mounted) progress?.close();
      progress = null;
    }

    void showProgress(String message) {
      progress = ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(minutes: 1)),
      );
    }

    try {
      showProgress('Checking category usage…');
      final rows = await ref.refresh(categoryUsageProvider(category).future);
      if (!context.mounted) return;
      closeProgress();
      if (rows.isNotEmpty) {
        await _inUse(category, rows.length);
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Delete ${category.name}?'),
          content: Text('Are you sure you want to delete “${category.name}”?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(
                'Delete',
                style: financeTextStyle(14, color: FinanceColors.expense),
              ),
            ),
          ],
        ),
      );
      if (!context.mounted || confirmed != true) return;
      showProgress('Deleting category…');
      await ref
          .read(transactionViewModelProvider.notifier)
          .deleteCategory(category);
      if (!context.mounted) return;
      closeProgress();
      onDeleted(category);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${category.name} deleted')));
    } on CategoryInUseException catch (error) {
      closeProgress();
      if (context.mounted) await _inUse(category, error.count);
    } on CategoryUpdateException catch (error) {
      closeProgress();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      closeProgress();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not verify category usage. Check your connection and access, then try again.',
            ),
          ),
        );
      }
    } finally {
      closeProgress();
    }
  }
}
