import 'package:flutter/material.dart';

import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/finance_widgets.dart';
import '../../../model/model_transaction.dart';
import '../category_icon.dart';
import '../category_press_feedback.dart';

class ExpenseCategoryTile extends StatelessWidget {
  final CategoryModel category;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onManage;
  final bool locked;
  const ExpenseCategoryTile({
    super.key,
    required this.category,
    required this.selected,
    required this.onTap,
    this.onManage,
    this.locked = false,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: CategoryPressFeedback(
      onTap: onTap,
      onLongPress: onManage,
      child: Stack(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(5, 11, 5, 8),
            decoration: BoxDecoration(
              color: selected ? FinanceColors.pale : Colors.white,
              border: Border.all(
                color: selected ? FinanceColors.green : FinanceColors.line,
                width: selected ? 1.5 : 1,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                CategoryIcon(
                  categoryId: category.id,
                  iconKey: category.iconKey,
                  fallback: category.icon,
                  color: FinanceColors.green,
                  size: 34,
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Center(
                    child: Text(
                      category.name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: financeTextStyle(
                        11,
                        weight: FontWeight.w600,
                        color: selected
                            ? FinanceColors.deepGreen
                            : FinanceColors.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (onManage != null)
            Positioned(
              top: 0,
              right: 0,
              child: SizedBox(
                width: 32,
                height: 32,
                child: IconButton(
                  tooltip: 'Manage ${category.name}',
                  onPressed: onManage,
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    color: FinanceColors.green,
                    size: 17,
                  ),
                ),
              ),
            )
          else if (locked)
            const Positioned(
              top: 5,
              right: 5,
              child: Icon(
                Icons.lock_outline_rounded,
                size: 10,
                color: FinanceColors.muted,
              ),
            ),
        ],
      ),
    ),
  );
}
