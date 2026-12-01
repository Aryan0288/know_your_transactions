import 'package:flutter/material.dart';
import 'package:know_your_expenses/features/common_widgets/common_widgets.dart';
import 'package:know_your_expenses/features/common_widgets/finance_text_field.dart';
import 'package:know_your_expenses/features/common_widgets/finance_widgets.dart';
import 'package:know_your_expenses/features/transaction/model/model_transaction.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/add_expense/expense_category_tile.dart';
import '../../../../common_widgets/finance_bottom_sheet.dart';

Future<CategoryModel?> showExpenseCategoryPicker(
  BuildContext context, {
  required List<CategoryModel> categories,
  required CategoryModel selected,
  required bool Function(CategoryModel) canManage,
  required Future<void> Function(CategoryModel) onManage,
}) => showFinanceBottomSheet<CategoryModel>(
  context: context,
  builder: (_) => ExpenseCategoryPicker(
    categories: categories,
    selected: selected,
    canManage: canManage,
    onManage: onManage,
  ),
);

class ExpenseCategoryPicker extends StatefulWidget {
  final List<CategoryModel> categories;
  final CategoryModel selected;
  final bool Function(CategoryModel) canManage;
  final Future<void> Function(CategoryModel) onManage;
  const ExpenseCategoryPicker({
    super.key,
    required this.categories,
    required this.selected,
    required this.canManage,
    required this.onManage,
  });
  @override
  State<ExpenseCategoryPicker> createState() => _ExpenseCategoryPickerState();
}

class _ExpenseCategoryPickerState extends State<ExpenseCategoryPicker> {
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FinanceBottomSheet(
    title: 'Choose category',
    subtitle: '${widget.categories.length} categories available',
    fraction: .84,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F8F5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: FinanceColors.line),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: FinanceColors.muted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FinanceTextField(
                    controller: search,
                    hint: 'Search categories',
                    padding: EdgeInsets.zero,
                    onChanged: (_) {},
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: search,
            builder: (context, query, _) {
              final categories = widget.categories
                  .where(
                    (c) => c.name.toLowerCase().contains(
                      query.text.trim().toLowerCase(),
                    ),
                  )
                  .toList();
              if (categories.isEmpty) {
                return Center(
                  child: Text(
                    'No matching categories',
                    style: financeTextStyle(13),
                  ),
                );
              }
              return GridView.builder(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                itemCount: categories.length,
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 112,
                  mainAxisExtent:
                      108 +
                      (MediaQuery.textScalerOf(context).scale(11) - 11) * 2,
                  crossAxisSpacing: 11,
                  mainAxisSpacing: 11,
                ),
                itemBuilder: (context, index) {
                  final category = categories[index];
                  return ExpenseCategoryTile(
                    category: category,
                    selected:
                        category.id == widget.selected.id &&
                        category.groupId == widget.selected.groupId,
                    locked: !widget.canManage(category),
                    onTap: () => Navigator.pop(context, category),
                    onManage: widget.canManage(category)
                        ? () async {
                            Navigator.pop(context);
                            await widget.onManage(category);
                          }
                        : null,
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}
