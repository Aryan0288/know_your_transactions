import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:know_your_expenses/features/common_widgets/common_widgets.dart';
import 'package:know_your_expenses/features/common_widgets/finance_widgets.dart';
import 'package:know_your_expenses/features/transaction/model/model_expense_form.dart';
import 'package:know_your_expenses/features/transaction/view_model/view_model_add_expenses.dart';

class ExpenseTypeSelector extends ConsumerWidget {
  final ExpenseFormArguments arguments;
  const ExpenseTypeSelector({super.key, required this.arguments});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(
      expenseFormProvider(
        arguments,
      ).select((s) => (expense: s.isExpense, busy: s.busy, wages: s.wages)),
    );
    if (draft.wages) return const SizedBox.shrink();
    return FinanceCard(
      padding: const EdgeInsets.all(5),
      radius: 17,
      child: Row(
        children: [
          for (final expense in [true, false])
            Expanded(
              child: TextButton(
                key: ValueKey(expense ? 'expense-paid' : 'expense-received'),
                onPressed: draft.busy
                    ? null
                    : () => ref
                          .read(expenseFormProvider(arguments).notifier)
                          .type(expense),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  backgroundColor: draft.expense == expense
                      ? FinanceColors.green
                      : Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      expense
                          ? Icons.north_east_rounded
                          : Icons.south_west_rounded,
                      size: 17,
                      color: draft.expense == expense
                          ? Colors.white
                          : FinanceColors.muted,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        expense ? 'You Paid' : 'You Received',
                        style: financeTextStyle(
                          13,
                          weight: FontWeight.w700,
                          color: draft.expense == expense
                              ? Colors.white
                              : FinanceColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
