import '../model/model_expense_form.dart';

/// Parse the entered decimal directly; split arithmetic never uses binary fractions.
int? expenseAmountInPaise(String input) {
  final value = input.trim();
  if (!RegExp(r'^\d{1,12}(?:\.\d{0,2})?$').hasMatch(value)) return null;
  final parts = value.split('.');
  final whole = int.parse(parts.first);
  final fraction = parts.length == 1
      ? 0
      : int.parse(parts.last.padRight(2, '0'));
  return whole * 100 + fraction;
}

String expenseDecimal(double value) =>
    value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(2);

String? expenseAmountError(String value) {
  final paise = expenseAmountInPaise(value);
  if (paise == null) return 'Enter a valid amount with up to 2 decimal places.';
  if (paise <= 0) return 'Enter an amount greater than ₹0.';
  return null;
}

Map<String, int> expenseSplitInPaise(ExpenseFormState draft) {
  final amount = expenseAmountInPaise(draft.amount) ?? 0;
  final selected = draft.selectedMembers;
  if (selected.isEmpty) return {};
  if (draft.wages) return {selected.first: amount};
  if (draft.customSplit) {
    return {
      for (final id in selected)
        id: expenseAmountInPaise(draft.customAmounts[id] ?? '') ?? 0,
    };
  }
  return {
    for (var i = 0; i < selected.length; i++)
      selected[i]:
          amount ~/ selected.length + (i < amount % selected.length ? 1 : 0),
  };
}

String? expenseSplitError(ExpenseFormState draft) {
  if (!draft.split && !draft.wages) return null;
  if (draft.membersLoading) return 'Wait for the members to finish loading.';
  if (draft.membersFailed) {
    return 'Could not load members. Retry before saving.';
  }
  if (draft.members.isEmpty) {
    return draft.wages
        ? 'No employees in this space. Add employees in Settings first.'
        : 'No members in this space.';
  }
  if (draft.selectedMembers.isEmpty) {
    return draft.wages ? 'Select an employee.' : 'Choose at least one person.';
  }
  if (draft.selectedMembers.any(
    (id) => !draft.members.any((m) => m.id == id),
  )) {
    return 'Some selected members are no longer in this space. Review participants.';
  }
  if (draft.wages) {
    return draft.selectedMembers.length == 1 ? null : 'Select one employee.';
  }
  if (draft.customSplit) {
    if (draft.selectedMembers.any(
      (id) => expenseAmountInPaise(draft.customAmounts[id] ?? '') == null,
    )) {
      return 'Enter a valid amount for each selected member.';
    }
    final sum = expenseSplitInPaise(
      draft,
    ).values.fold(0, (sum, value) => sum + value);
    if (sum != expenseAmountInPaise(draft.amount)) {
      return 'Member shares must add up to the total amount.';
    }
  }
  return null;
}

/// Compare meaningful input only, excluding loading and validation state.
bool expenseDraftChanged(ExpenseFormState before, ExpenseFormState after) =>
    before.amount != after.amount ||
    before.description != after.description ||
    before.category.id != after.category.id ||
    before.category.groupId != after.category.groupId ||
    before.date != after.date ||
    before.isExpense != after.isExpense ||
    before.spaceId != after.spaceId ||
    before.paymentMode != after.paymentMode ||
    before.customSplit != after.customSplit ||
    before.selectedMembers.join('\u0000') !=
        after.selectedMembers.join('\u0000') ||
    before.customAmounts.length != after.customAmounts.length ||
    before.customAmounts.entries.any(
      (e) => after.customAmounts[e.key] != e.value,
    );
