import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:know_your_expenses/features/common_widgets/common_widgets.dart';
import 'package:know_your_expenses/features/common_widgets/finance_widgets.dart';
import 'package:know_your_expenses/features/common_widgets/finance_text_field.dart';
import 'package:know_your_expenses/features/transaction/model/model_transaction.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/add_expense/expense_category_tile.dart';

class ExpenseCategorySection extends StatelessWidget {
  final List<CategoryModel> categories;
  final CategoryModel selected;
  final ValueChanged<CategoryModel> onSelected;
  final VoidCallback onViewAll;
  final VoidCallback onAdd;
  final ValueChanged<CategoryModel> onManage;
  final bool Function(CategoryModel) canManage;
  final bool income;
  final bool enabled;
  final bool loading;
  final bool failed;
  final VoidCallback onRetry;
  const ExpenseCategorySection({
    super.key,
    required this.categories,
    required this.selected,
    required this.onSelected,
    required this.onViewAll,
    required this.onAdd,
    required this.onManage,
    required this.canManage,
    required this.onRetry,
    this.income = false,
    this.enabled = true,
    this.loading = false,
    this.failed = false,
  });

  @override
  Widget build(BuildContext context) => FinanceCard(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          type: MaterialType.transparency,
          child: Row(
            children: [
              Text(
                'Category',
                style: financeTextStyle(15, weight: FontWeight.w700),
              ),
              const Spacer(),
              if (!income) ...[
                TextButton(
                  onPressed: enabled
                      ? () {
                          HapticFeedback.selectionClick();
                          onViewAll();
                        }
                      : null,
                  style: TextButton.styleFrom(
                    foregroundColor: FinanceColors.green,
                    overlayColor: FinanceColors.green.withValues(alpha: .12),
                  ),
                  child: Text(
                    'View all',
                    style: financeTextStyle(12, weight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  tooltip: 'Add category',
                  onPressed: enabled
                      ? () {
                          HapticFeedback.selectionClick();
                          onAdd();
                        }
                      : null,
                  style: ButtonStyle(
                    overlayColor: WidgetStatePropertyAll(
                      FinanceColors.green.withValues(alpha: .12),
                    ),
                  ),
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 21),
                  color: FinanceColors.green,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: income ? 14 : 4),
        if (failed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FinanceMessage(
              'Could not load custom categories.',
              onRetry: onRetry,
            ),
          ),
        if (loading)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        SizedBox(
          height: 95 + (MediaQuery.textScalerOf(context).scale(11) - 11) * 2,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = categories[index];
              return SizedBox(
                width: 78,
                child: IgnorePointer(
                  ignoring: !enabled,
                  child: ExpenseCategoryTile(
                    key: ValueKey(
                      'expense-category-${category.groupId ?? ''}:${category.id}',
                    ),
                    category: category,
                    selected:
                        selected.id == category.id &&
                        selected.groupId == category.groupId,
                    onTap: () => onSelected(category),
                    locked: !income && !canManage(category),
                    onManage: canManage(category)
                        ? () => onManage(category)
                        : null,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 11),
        Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: FinanceColors.green,
              size: 15,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                selected.name,
                style: financeTextStyle(
                  12,
                  weight: FontWeight.w600,
                  color: FinanceColors.deepGreen,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
