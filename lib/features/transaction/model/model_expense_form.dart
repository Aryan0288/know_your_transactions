import 'package:flutter/foundation.dart';

import 'model_transaction.dart';

/// Route-local input; identity keeps two simultaneously open forms independent.
@immutable
class ExpenseFormArguments {
  final double? initialAmount;
  final TransactionModel? original;
  final TransactionModel? repeat;
  final String? initialGroupId;
  final String? initialRecipientId;
  final String? initialDescription;
  final String? initialPaymentMode;

  const ExpenseFormArguments({
    this.initialAmount,
    this.original,
    this.repeat,
    this.initialGroupId,
    this.initialRecipientId,
    this.initialDescription,
    this.initialPaymentMode,
  });

  TransactionModel? get source => original ?? repeat;
  bool get editing => original != null;
}

@immutable
class ExpenseMember {
  final String id;
  final String name;
  const ExpenseMember(this.id, this.name);
}

@immutable
class ExpenseFormState {
  final String amount;
  final String description;
  final CategoryModel category;
  final CategoryModel expenseCategory;
  final CategoryModel incomeCategory;
  final DateTime date;
  final bool isExpense;
  final String spaceId;
  final String paymentMode;
  final String? groupType;
  final List<ExpenseMember> members;
  final List<String> selectedMembers;
  final Map<String, String> customAmounts;
  final bool customSplit;
  final bool membersInitialized;
  final bool membersLoading;
  final bool membersFailed;
  final bool showErrors;
  final bool saving;
  final bool submitted;
  final bool leaving;
  final String? saveError;

  ExpenseFormState({
    required this.amount,
    required this.description,
    required this.category,
    required this.expenseCategory,
    required this.incomeCategory,
    required this.date,
    this.isExpense = true,
    this.spaceId = 'personal',
    this.paymentMode = 'cash',
    this.groupType,
    List<ExpenseMember> members = const [],
    List<String> selectedMembers = const [],
    Map<String, String> customAmounts = const {},
    this.customSplit = false,
    this.membersInitialized = false,
    this.membersLoading = false,
    this.membersFailed = false,
    this.showErrors = false,
    this.saving = false,
    this.submitted = false,
    this.leaving = false,
    this.saveError,
  }) : members = List.unmodifiable(members),
       selectedMembers = List.unmodifiable(selectedMembers),
       customAmounts = Map.unmodifiable(customAmounts);

  bool get shared => spaceId != 'personal';
  bool get wages => shared && groupType == 'wages';
  bool get split =>
      shared && groupType != null && groupType != 'business' && !wages;
  bool get busy => saving || submitted;

  ExpenseFormState copyWith({
    String? amount,
    String? description,
    CategoryModel? category,
    CategoryModel? expenseCategory,
    CategoryModel? incomeCategory,
    DateTime? date,
    bool? isExpense,
    String? spaceId,
    String? paymentMode,
    String? groupType,
    bool clearGroup = false,
    List<ExpenseMember>? members,
    List<String>? selectedMembers,
    Map<String, String>? customAmounts,
    bool? customSplit,
    bool? membersInitialized,
    bool? membersLoading,
    bool? membersFailed,
    bool? showErrors,
    bool? saving,
    bool? submitted,
    bool? leaving,
    String? saveError,
  }) => ExpenseFormState(
    amount: amount ?? this.amount,
    description: description ?? this.description,
    category: category ?? this.category,
    expenseCategory: expenseCategory ?? this.expenseCategory,
    incomeCategory: incomeCategory ?? this.incomeCategory,
    date: date ?? this.date,
    isExpense: isExpense ?? this.isExpense,
    spaceId: spaceId ?? this.spaceId,
    paymentMode: paymentMode ?? this.paymentMode,
    groupType: clearGroup ? null : groupType ?? this.groupType,
    members: members ?? this.members,
    selectedMembers: selectedMembers ?? this.selectedMembers,
    customAmounts: customAmounts ?? this.customAmounts,
    customSplit: customSplit ?? this.customSplit,
    membersInitialized: membersInitialized ?? this.membersInitialized,
    membersLoading: membersLoading ?? this.membersLoading,
    membersFailed: membersFailed ?? this.membersFailed,
    showErrors: showErrors ?? this.showErrors,
    saving: saving ?? this.saving,
    submitted: submitted ?? this.submitted,
    leaving: leaving ?? this.leaving,
    saveError: saveError,
  );
}

@immutable
class ExpenseSubmission {
  final TransactionModel? original;
  final double amount;
  final String description;
  final CategoryModel category;
  final DateTime date;
  final bool isExpense;
  final String? groupId;
  final String? groupType;
  final List<String>? splitWith;
  final Map<String, double>? splitAmounts;
  final String? paymentMode;
  final String? recipientName;

  const ExpenseSubmission({
    this.original,
    required this.amount,
    required this.description,
    required this.category,
    required this.date,
    required this.isExpense,
    this.groupId,
    this.groupType,
    this.splitWith,
    this.splitAmounts,
    this.paymentMode,
    this.recipientName,
  });
}
