import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../common_widgets/finance_text_field.dart';
import '../../../../common_widgets/finance_widgets.dart';
import '../../../../home/view_model/view_model_group.dart';
import '../../../model/model_expense_form.dart';
import '../../../model/model_transaction.dart';
import '../../../service/expense_category_choices.dart';
import '../../../view_model/view_model_add_expenses.dart';
import '../../../view_model/view_model_transaction.dart';
import 'expense_category_actions.dart';
import 'expense_category_picker.dart';
import 'expense_category_section.dart';
import 'expense_details_card.dart';
import 'expense_type_selector.dart';
import 'expense_split_card.dart';
import 'expense_wages_card.dart';

class ExpenseFormBody extends StatelessWidget {
  final ExpenseFormArguments arguments;
  final TextEditingController description;
  final ExpenseCategoryActions categoryActions;
  const ExpenseFormBody({
    super.key,
    required this.arguments,
    required this.description,
    required this.categoryActions,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExpenseTypeSelector(arguments: arguments),
        _SpaceSection(arguments: arguments),
        const SizedBox(height: 20),
        _CategoriesSection(arguments: arguments, actions: categoryActions),
        const SizedBox(height: 14),
        _DetailsSection(arguments: arguments, description: description),
        _GroupSection(arguments: arguments),
      ],
    ),
  );
}

class _SpaceSection extends ConsumerWidget {
  final ExpenseFormArguments arguments;
  const _SpaceSection({required this.arguments});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(
      expenseFormProvider(
        arguments,
      ).select((s) => (id: s.spaceId, busy: s.busy)),
    );
    final groups = ref.watch(userGroupsStreamProvider);
    final uid = ref.watch(addExpenseUserIdProvider);
    final items = <String, String>{
      'personal': 'Personal',
      for (final group in groups.asData?.value ?? [])
        if ((group.type != 'business' && group.type != 'wages') ||
            group.adminId == uid ||
            group.admins.contains(uid))
          group.id: group.name,
    };
    items.putIfAbsent(
      draft.id,
      () => groups.isLoading ? 'Loading space…' : 'Unavailable space',
    );
    if (draft.id == 'personal' &&
        items.length == 1 &&
        groups.hasValue &&
        !groups.hasError) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IgnorePointer(
            ignoring: draft.busy || arguments.editing,
            child: FinanceDropdownField<String>(
              label: 'Post to space',
              value: draft.id,
              icon: Icons.layers_outlined,
              items: items,
              onChanged: ref
                  .read(expenseFormProvider(arguments).notifier)
                  .space,
            ),
          ),
          if (arguments.editing)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: FinanceMessage(
                'Editing keeps the transaction in its original space.',
                error: false,
              ),
            ),
          if (groups.hasError)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: FinanceMessage(
                'Could not load your spaces.',
                onRetry: () => ref.invalidate(userGroupsStreamProvider),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoriesSection extends ConsumerWidget {
  final ExpenseFormArguments arguments;
  final ExpenseCategoryActions actions;
  const _CategoriesSection({required this.arguments, required this.actions});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(
      expenseFormProvider(arguments).select(
        (s) => (
          category: s.category,
          income: !s.isExpense,
          wages: s.wages,
          busy: s.busy,
          space: s.spaceId,
        ),
      ),
    );
    if (draft.wages) return const SizedBox.shrink();
    final categoriesAsync = ref.watch(categoriesProvider);
    final definitions = ref.watch(allCategoryDefinitionsProvider);
    final groups = ref.watch(userGroupsStreamProvider).asData?.value ?? [];
    final uid = ref.watch(addExpenseUserIdProvider);
    final controller = ref.read(expenseFormProvider(arguments).notifier);
    final categories = draft.income
        ? [
            CategoryModel(
              id: 'cash',
              name: 'Cash',
              iconCodePoint: Icons.money_rounded.codePoint,
              colorValue: FinanceColors.green.toARGB32(),
            ),
            kDefaultCategories.firstWhere((c) => c.id == 'online'),
            if (!['cash', 'online'].contains(draft.category.id)) draft.category,
          ]
        : [...(categoriesAsync.asData?.value ?? kDefaultCategories)];
    if (!categories.any(
      (c) => c.id == draft.category.id && c.groupId == draft.category.groupId,
    )) {
      categories.add(draft.category);
    }
    bool canManage(CategoryModel category) =>
        !draft.busy &&
        !kDefaultCategories.any((c) => c.id == category.id) &&
        definitions.any(
          (c) => c.id == category.id && c.groupId == category.groupId,
        ) &&
        (category.groupId == null ||
            groups.any(
              (g) =>
                  g.id == category.groupId &&
                  (g.adminId == uid || g.admins.contains(uid)),
            ));
    // Recent choices reuse an already-loaded ledger, without opening a new SMS/ledger sync.
    var transactions = <TransactionModel>[];
    if (!draft.income) {
      if (draft.space == 'personal' &&
          ref.exists(personalTransactionsStreamProvider)) {
        transactions =
            ref.watch(personalTransactionsStreamProvider).asData?.value ?? [];
      } else if (draft.space != 'personal' &&
          ref.exists(groupTransactionsStreamByIdProvider(draft.space))) {
        transactions =
            ref
                .watch(groupTransactionsStreamByIdProvider(draft.space))
                .asData
                ?.value ??
            [];
      }
    }
    return ExpenseCategorySection(
      categories: draft.income
          ? categories
          : expenseCategoryChoices(categories, transactions, draft.category),
      selected: draft.category,
      income: draft.income,
      enabled: !draft.busy,
      loading: !draft.income && categoriesAsync.isLoading,
      failed: !draft.income && categoriesAsync.hasError,
      canManage: canManage,
      onSelected: (category) {
        HapticFeedback.selectionClick();
        controller.category(category);
      },
      onAdd: actions.create,
      onManage: actions.manage,
      onViewAll: () async {
        final chosen = await showExpenseCategoryPicker(
          context,
          categories: categories,
          selected: draft.category,
          canManage: canManage,
          onManage: actions.manage,
        );
        if (chosen != null && context.mounted) controller.category(chosen);
      },
      onRetry: () {
        ref.invalidate(personalCategoriesStreamProvider);
        ref.invalidate(groupCategoriesStreamProvider);
      },
    );
  }
}

class _DetailsSection extends ConsumerWidget {
  final ExpenseFormArguments arguments;
  final TextEditingController description;
  const _DetailsSection({required this.arguments, required this.description});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(
      expenseFormProvider(
        arguments,
      ).select((s) => (date: s.date, busy: s.busy)),
    );
    final controller = ref.read(expenseFormProvider(arguments).notifier);
    return ExpenseDetailsCard(
      date: draft.date,
      today: ref.watch(addExpenseNowProvider),
      enabled: !draft.busy,
      description: description,
      onDescription: controller.description,
      onDate: controller.date,
    );
  }
}

class _GroupSection extends ConsumerWidget {
  final ExpenseFormArguments arguments;
  const _GroupSection({required this.arguments});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(expenseFormProvider(arguments));
    if (!draft.split && !draft.wages) return const SizedBox.shrink();
    final controller = ref.read(expenseFormProvider(arguments).notifier);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: draft.wages
          ? ExpenseWagesCard(
              draft: draft,
              onRecipient: (id) => controller.selectMember(id, true),
              onPayment: controller.paymentMode,
              onRetry: controller.retryMembers,
            )
          : ExpenseSplitCard(
              draft: draft,
              onMode: controller.splitMode,
              onMember: controller.selectMember,
              onAmount: controller.memberAmount,
              onRetry: controller.retryMembers,
            ),
    );
  }
}
