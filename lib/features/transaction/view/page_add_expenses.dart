import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../common_widgets/common_widgets.dart';
import '../../common_widgets/common_widgets_scaffold.dart';
import '../../common_widgets/finance_widgets.dart';
import '../../helper/ad_helper.dart';
import '../../helper/utils.dart';
import '../../home/view_model/view_model_group.dart';
import '../model/model_expense_form.dart';
import '../model/model_transaction.dart';
import '../service/expense_form_calculator.dart';
import '../view_model/view_model_add_expenses.dart';
import 'widgets/add_expense/expense_category_actions.dart';
import 'widgets/add_expense/expense_form_body.dart';
import 'widgets/add_expense/expense_header_scroll_view.dart';
import 'widgets/add_expense/expense_form_dialogs.dart';
import 'widgets/add_expense/expense_save_bar.dart';

/// Preserve the app's existing post-save ad/navigation behavior.
final addExpenseCompletionProvider = Provider<void Function(VoidCallback)>(
  (ref) => AdHelper.show5thTransactionAd,
);

class AddExpensePage extends ConsumerStatefulWidget {
  final double? initialAmount;
  final TransactionModel? editTransaction;
  final TransactionModel? repeatTransaction;
  final String? initialGroupId;
  final String? initialRecipientId;
  final String? initialDescription;
  final String? initialPaymentMode;
  const AddExpensePage({
    super.key,
    this.initialAmount,
    this.editTransaction,
    this.repeatTransaction,
    this.initialGroupId,
    this.initialRecipientId,
    this.initialDescription,
    this.initialPaymentMode,
  });

  @override
  ConsumerState<AddExpensePage> createState() => _AddExpensePageState();
}

class _AddExpensePageState extends ConsumerState<AddExpensePage> {
  late final ExpenseFormArguments arguments;
  late final TextEditingController amount;
  late final TextEditingController description;
  final scroll = ScrollController();
  final amountFocus = FocusNode();
  ExpenseCategoryActions? categoryActions;
  bool exitDialogOpen = false;

  @override
  void initState() {
    super.initState();
    arguments = ExpenseFormArguments(
      initialAmount: widget.initialAmount,
      original: widget.editTransaction,
      repeat: widget.repeatTransaction,
      initialGroupId: widget.initialGroupId,
      initialRecipientId: widget.initialRecipientId,
      initialDescription: widget.initialDescription,
      initialPaymentMode: widget.initialPaymentMode,
    );
    final initial = ref.read(expenseFormProvider(arguments));
    amount = TextEditingController(text: initial.amount);
    description = TextEditingController(text: initial.description);
  }

  @override
  void dispose() {
    amount.dispose();
    description.dispose();
    scroll.dispose();
    amountFocus.dispose();
    super.dispose();
  }

  Future<void> leave(BuildContext themedContext) async {
    final controller = ref.read(expenseFormProvider(arguments).notifier);
    if (exitDialogOpen || ref.read(expenseFormProvider(arguments)).saving) {
      return;
    }
    if (!controller.dirty) {
      Navigator.maybePop(themedContext);
      return;
    }
    exitDialogOpen = true;
    try {
      if (await confirmExpenseExit(themedContext) && mounted) {
        controller.allowExit();
        await WidgetsBinding.instance.endOfFrame;
        if (themedContext.mounted) Navigator.pop(themedContext);
      }
    } finally {
      exitDialogOpen = false;
    }
  }

  Future<void> save(BuildContext themedContext) async {
    final controller = ref.read(expenseFormProvider(arguments).notifier);
    final success = await controller.submit(
      confirm: (submission) =>
          confirmExpenseSubmission(themedContext, submission),
    );
    if (!mounted || !themedContext.mounted) return;
    if (!success) {
      if (expenseAmountError(ref.read(expenseFormProvider(arguments)).amount) !=
              null &&
          scroll.hasClients) {
        await scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
      return;
    }
    Utils.showSuccessToast(
      themedContext,
      title: arguments.editing
          ? 'Transaction Updated Successfully!'
          : 'Transaction Saved Successfully!',
    );
    // Let PopScope observe successful submission before the existing close policy runs.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !themedContext.mounted) return;
    ref.read(addExpenseCompletionProvider)(() {
      if (themedContext.mounted) Navigator.pop(themedContext);
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.read(expenseFormProvider(arguments).notifier);
    final dirty = ref.watch(
      expenseFormProvider(arguments).select(controller.isDirty),
    );
    final nav = ref.watch(
      expenseFormProvider(
        arguments,
      ).select((draft) => (saving: draft.saving, expense: draft.isExpense)),
    );
    final title = arguments.editing
        ? 'Edit Transaction'
        : widget.repeatTransaction != null
        ? 'Repeat Transaction'
        : nav.expense
        ? 'Add Expense'
        : 'Add Income';
    return Theme(
      data: financeTheme(Theme.of(context)).copyWith(
        colorScheme: ColorScheme.fromSeed(seedColor: FinanceColors.green),
        scaffoldBackgroundColor: FinanceColors.background,
      ),
      child: Builder(
        builder: (themedContext) {
          final actions = categoryActions ??= ExpenseCategoryActions(
            context: themedContext,
            ref: ref,
            onSelected: controller.category,
            onUpdated: (category) => controller.refreshCategory([category]),
            onDeleted: controller.categoryDeleted,
          );
          return PopScope(
            canPop: !dirty && !nav.saving,
            onPopInvokedWithResult: (didPop, result) {
              if (!didPop) leave(themedContext);
            },
            child: CommonScaffold(
              backgroundColor: FinanceColors.background,
              body: ExpenseHeaderScrollView(
                arguments: arguments,
                title: title,
                scroll: scroll,
                amount: amount,
                focus: amountFocus,
                onBack: () => leave(themedContext),
                body: ExpenseFormBody(
                  arguments: arguments,
                  description: description,
                  categoryActions: actions,
                ),
              ),
              bottomNavigationBar: _SaveSection(
                arguments: arguments,
                onSave: () => save(themedContext),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SaveSection extends ConsumerWidget {
  final ExpenseFormArguments arguments;
  final VoidCallback onSave;
  const _SaveSection({required this.arguments, required this.onSave});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(
      expenseFormProvider(arguments).select(
        (s) => (
          category: s.category.name,
          space: s.spaceId,
          busy: s.busy,
          expense: s.isExpense,
          wages: s.wages,
          error: s.saveError,
        ),
      ),
    );
    final groups = ref.watch(userGroupsStreamProvider).asData?.value ?? [];
    final space = draft.space == 'personal'
        ? 'Personal'
        : groups.where((g) => g.id == draft.space).firstOrNull?.name ??
              'Unavailable space';
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ExpenseSaveBar(
        space: space,
        category: draft.category,
        title: arguments.editing
            ? 'Update Transaction'
            : draft.wages
            ? 'Save Wages'
            : draft.expense
            ? 'Save Expense'
            : 'Save Income',
        saving: draft.busy,
        error: draft.error,
        onSave: onSave,
      ),
    );
  }
}
