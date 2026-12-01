import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helper/utils.dart';
import '../../home/model/group_model.dart';
import '../../home/view_model/view_model_group.dart';
import '../../home/view_model/view_model_home.dart';
import '../model/model_expense_form.dart';
import '../model/model_transaction.dart';
import '../service/expense_form_calculator.dart';
import 'view_model_transaction.dart';

final addExpenseNowProvider = Provider.autoDispose<DateTime>((ref) {
  final now = DateTime.now();
  final timer = Timer(
    DateTime(now.year, now.month, now.day + 1).difference(now),
    ref.invalidateSelf,
  );
  ref.onDispose(timer.cancel);
  return now;
});
final addExpenseUserIdProvider = Provider<String?>(
  (ref) => ref.watch(firebaseAuthProvider).currentUser?.uid,
);

typedef ExpenseTransactionWriter =
    Future<bool> Function(ExpenseSubmission submission);

/// Adapts the form to the existing write path (including category usage tracking).
final expenseTransactionWriterProvider = Provider<ExpenseTransactionWriter>(
  (ref) => (submission) {
    final writer = ref.read(transactionViewModelProvider.notifier);
    if (submission.original != null) {
      return writer.editTransaction(
        originalTransaction: submission.original!,
        amount: submission.amount,
        description: submission.description,
        category: submission.category,
        date: submission.date,
        isExpense: submission.isExpense,
        isShared: submission.groupId != null,
        targetGroupId: submission.groupId,
        splitWith: submission.splitWith,
        splitAmounts: submission.splitAmounts,
        paymentMode: submission.paymentMode,
      );
    }
    return writer.addTransaction(
      amount: submission.amount,
      description: submission.description,
      category: submission.category,
      date: submission.date,
      isExpense: submission.isExpense,
      isShared: submission.groupId != null,
      targetGroupId: submission.groupId,
      splitWith: submission.splitWith,
      splitAmounts: submission.splitAmounts,
      paymentMode: submission.paymentMode,
    );
  },
);

final expenseFormProvider = NotifierProvider.autoDispose
    .family<ExpenseFormController, ExpenseFormState, ExpenseFormArguments>(
      ExpenseFormController.new,
    );

class ExpenseFormController extends Notifier<ExpenseFormState> {
  final ExpenseFormArguments arguments;
  ExpenseFormController(this.arguments);
  ProviderSubscription<AsyncValue<List<Map<String, dynamic>>>>?
  _membersSubscription;
  String? _memberKey;
  late ExpenseFormState _baseline;

  CategoryModel get _other =>
      kDefaultCategories.firstWhere((c) => c.id == 'other');
  CategoryModel get _cash => CategoryModel(
    id: 'cash',
    name: 'Cash',
    iconCodePoint: Icons.money_rounded.codePoint,
    colorValue: const Color(0xFF2E8B57).toARGB32(),
  );
  CategoryModel get _wages => CategoryModel(
    id: 'cat_wages',
    name: 'Wages',
    iconCodePoint: Icons.payments_rounded.codePoint,
    colorValue: Colors.indigo.toARGB32(),
  );

  @override
  ExpenseFormState build() {
    ref.onDispose(() => _membersSubscription?.close());
    ref.listen(userGroupsStreamProvider, (_, value) => _groupsChanged(value));
    ref.listen(
      allCategoryDefinitionsProvider,
      (_, value) => refreshCategory(value),
    );
    final source = arguments.source;
    var category = source == null
        ? _other
        : CategoryModel(
            id: source.categoryId,
            name: source.categoryName,
            iconCodePoint: source.iconCodePoint,
            colorValue: source.colorValue,
            iconKey: source.iconKey,
            groupId: source.categoryGroupId == ''
                ? null
                : source.categoryGroupId ?? source.groupId,
          );
    category =
        ref
            .read(allCategoryDefinitionsProvider)
            .where((c) => c.id == category.id && c.groupId == category.groupId)
            .firstOrNull ??
        category;
    var initial = ExpenseFormState(
      amount: source != null
          ? expenseDecimal(source.amount)
          : arguments.initialAmount == null
          ? ''
          : expenseDecimal(arguments.initialAmount!),
      description: source?.description ?? arguments.initialDescription ?? '',
      category: category,
      expenseCategory: source?.isExpense == false ? _other : category,
      incomeCategory: source?.isExpense == false ? category : _cash,
      date: source?.date ?? ref.read(addExpenseNowProvider),
      isExpense: source?.isExpense ?? true,
      spaceId: source != null
          ? source.isShared
                ? source.groupId ?? 'personal'
                : 'personal'
          : arguments.initialGroupId ?? 'personal',
      paymentMode:
          (arguments.initialPaymentMode ?? source?.paymentMode ?? 'cash')
                  .toLowerCase() ==
              'cash'
          ? 'cash'
          : 'online',
      selectedMembers:
          source?.splitWith ??
          (arguments.initialRecipientId == null
              ? []
              : [arguments.initialRecipientId!]),
      customAmounts: {
        for (final entry
            in (source?.splitAmounts ?? <String, double>{}).entries)
          entry.key: expenseDecimal(entry.value),
      },
      customSplit: source?.splitAmounts != null,
      membersInitialized:
          source != null && source.isShared ||
          arguments.initialRecipientId != null,
    );
    initial = _configureGroup(
      initial,
      ref.read(userGroupsStreamProvider).asData?.value ?? [],
    );
    initial = _bindMembers(initial);
    return _baseline = initial;
  }

  GroupModel? _group(ExpenseFormState draft, List<GroupModel> groups) =>
      groups.where((g) => g.id == draft.spaceId).firstOrNull;

  ExpenseFormState _configureGroup(
    ExpenseFormState draft,
    List<GroupModel> groups,
  ) {
    final group = _group(draft, groups);
    if (group?.type == 'wages') {
      return draft.copyWith(
        groupType: group!.type,
        category: _wages,
        isExpense: true,
      );
    }
    return draft.copyWith(
      groupType: group?.type,
      clearGroup: group == null,
      category: draft.category.id == 'cat_wages'
          ? draft.isExpense
                ? draft.expenseCategory.id == 'cat_wages'
                      ? _other
                      : draft.expenseCategory
                : draft.incomeCategory
          : draft.category,
    );
  }

  void _groupsChanged(AsyncValue<List<GroupModel>> value) {
    if (!ref.mounted || value.asData == null) return;
    final groups = value.asData!.value;
    _baseline = _configureGroup(_baseline, groups);
    final before = state;
    state = _bindMembers(_configureGroup(state, groups));
    _acceptInitialMembers(before);
  }

  ExpenseFormState _bindMembers(ExpenseFormState draft) {
    final key = draft.wages || draft.split ? draft.spaceId : null;
    if (_memberKey == key) return draft;
    _membersSubscription?.close();
    _membersSubscription = null;
    _memberKey = key;
    if (key == null) {
      return draft.copyWith(
        members: [],
        membersLoading: false,
        membersFailed: false,
      );
    }
    _membersSubscription = ref.listen(groupMembersDetailsByIdProvider(key), (
      _,
      value,
    ) {
      if (!ref.mounted || state.spaceId != key) return;
      final before = state;
      state = _withMembers(state, value);
      _acceptInitialMembers(before);
    });
    return _withMembers(draft, ref.read(groupMembersDetailsByIdProvider(key)));
  }

  ExpenseFormState _withMembers(
    ExpenseFormState draft,
    AsyncValue<List<Map<String, dynamic>>> value,
  ) {
    if (value.hasError) {
      return draft.copyWith(membersLoading: false, membersFailed: true);
    }
    if (value.asData == null) {
      return draft.copyWith(membersLoading: true, membersFailed: false);
    }
    final rows = value.asData!.value;
    final labels = Utils.getDisambiguatedNames(rows);
    final uid = ref.read(addExpenseUserIdProvider);
    final members = [
      for (final row in rows)
        ExpenseMember(
          row['uid'] as String,
          '${labels[row['uid']] ?? 'Member'}${row['uid'] == uid ? ' (You)' : ''}',
        ),
    ];
    final defaults = draft.membersInitialized || members.isEmpty
        ? draft.selectedMembers
        : draft.wages
        ? [members.first.id]
        : members.map((m) => m.id).toList();
    return draft.copyWith(
      members: members,
      selectedMembers: defaults,
      membersLoading: false,
      membersFailed: false,
      membersInitialized: draft.membersInitialized || members.isNotEmpty,
    );
  }

  void _acceptInitialMembers(ExpenseFormState before) {
    if (!before.membersInitialized && state.spaceId == _baseline.spaceId) {
      _baseline = _baseline.copyWith(
        members: state.members,
        selectedMembers: state.selectedMembers,
        membersInitialized: state.membersInitialized,
      );
    }
  }

  bool isDirty(ExpenseFormState draft) =>
      !draft.submitted &&
      !draft.leaving &&
      expenseDraftChanged(_baseline, draft);
  bool get dirty => isDirty(state);
  void allowExit() => state = state.copyWith(leaving: true);
  void amount(String value) {
    if (!state.busy) state = state.copyWith(amount: value);
  }

  void description(String value) {
    if (!state.busy) state = state.copyWith(description: value);
  }

  void category(CategoryModel category) {
    if (state.busy || state.wages) return;
    state = state.copyWith(
      category: category,
      expenseCategory: state.isExpense ? category : null,
      incomeCategory: state.isExpense ? null : category,
    );
  }

  void refreshCategory(List<CategoryModel> definitions) {
    if (state.busy) return;
    final current = definitions
        .where(
          (c) =>
              c.id == state.category.id && c.groupId == state.category.groupId,
        )
        .firstOrNull;
    if (current != null &&
        (current.name != state.category.name ||
            current.iconKey != state.category.iconKey)) {
      category(current);
    }
  }

  void categoryDeleted(CategoryModel deleted) {
    if (state.category.id == deleted.id &&
        state.category.groupId == deleted.groupId) {
      category(_other);
    }
  }

  void type(bool expense) {
    if (state.busy || state.wages || state.isExpense == expense) return;
    state = state.copyWith(
      isExpense: expense,
      category: expense ? state.expenseCategory : state.incomeCategory,
    );
  }

  void date(DateTime date) {
    if (state.busy) return;
    final now = ref.read(addExpenseNowProvider);
    if (DateTime(
      date.year,
      date.month,
      date.day,
    ).isAfter(DateUtils.dateOnly(now))) {
      return;
    }
    state = state.copyWith(
      date: DateTime(
        date.year,
        date.month,
        date.day,
        state.date.hour,
        state.date.minute,
        state.date.second,
        state.date.millisecond,
        state.date.microsecond,
      ),
    );
  }

  void space(String id) {
    if (state.busy || state.spaceId == id || arguments.editing) return;
    var next = state.copyWith(
      spaceId: id,
      selectedMembers: [],
      customAmounts: {},
      customSplit: false,
      membersInitialized: false,
      members: [],
    );
    next = _configureGroup(
      next,
      ref.read(userGroupsStreamProvider).asData?.value ?? [],
    );
    state = _bindMembers(next);
  }

  void selectMember(String id, bool selected) {
    if (state.busy) return;
    if (state.wages) {
      state = state.copyWith(selectedMembers: [id], membersInitialized: true);
      return;
    }
    final members = [...state.selectedMembers]..remove(id);
    if (selected) members.add(id);
    state = state.copyWith(selectedMembers: members, membersInitialized: true);
  }

  void splitMode(bool custom) {
    if (state.busy || state.customSplit == custom) return;
    state = state.copyWith(
      customSplit: custom,
      customAmounts: custom
          ? {
              for (final entry in expenseSplitInPaise(state).entries)
                entry.key: (entry.value / 100).toStringAsFixed(2),
            }
          : {},
    );
  }

  void memberAmount(String id, String amount) {
    if (!state.busy) {
      state = state.copyWith(
        customAmounts: {...state.customAmounts, id: amount},
      );
    }
  }

  void paymentMode(String mode) {
    if (!state.busy) state = state.copyWith(paymentMode: mode);
  }

  void retryMembers() {
    if (state.shared) {
      ref.invalidate(groupMembersDetailsByIdProvider(state.spaceId));
    }
  }

  String? _contextError() {
    final uid = ref.read(addExpenseUserIdProvider);
    if (uid == null) return 'Sign in before saving a transaction.';
    if (!state.shared) return null;
    final source = ref.read(userGroupsStreamProvider);
    if (source.hasError) {
      return 'Could not verify this space. Retry before saving.';
    }
    if (source.asData == null) return 'Wait for your spaces to finish loading.';
    final group = _group(state, source.asData!.value);
    if (group == null) {
      return 'This space is no longer available. Choose another space.';
    }
    if ((group.type == 'wages' || group.type == 'business') &&
        group.adminId != uid &&
        !group.admins.contains(uid)) {
      return 'Only admins can add or edit transactions in this space.';
    }
    return null;
  }

  Future<bool> submit({
    required Future<bool> Function(ExpenseSubmission) confirm,
  }) async {
    if (state.busy) return false;
    state = state.copyWith(showErrors: true);
    final error =
        expenseAmountError(state.amount) ??
        _contextError() ??
        expenseSplitError(state);
    if (error != null) {
      state = state.copyWith(saveError: error);
      return false;
    }
    final draft = state;
    final allocations = expenseSplitInPaise(draft);
    final submission = ExpenseSubmission(
      original: arguments.original,
      amount: expenseAmountInPaise(draft.amount)! / 100,
      description: draft.description.trim(),
      category: draft.category,
      date: draft.date,
      isExpense: draft.isExpense,
      groupId: draft.shared ? draft.spaceId : null,
      groupType: draft.groupType,
      splitWith: draft.split || draft.wages ? draft.selectedMembers : null,
      splitAmounts: draft.split || draft.wages
          ? {for (final e in allocations.entries) e.key: e.value / 100}
          : null,
      paymentMode: draft.wages ? draft.paymentMode : null,
      recipientName: draft.members
          .where((m) => m.id == draft.selectedMembers.firstOrNull)
          .firstOrNull
          ?.name,
    );
    state = state.copyWith(saving: true);
    try {
      if (!await confirm(submission)) {
        if (ref.mounted) state = state.copyWith(saving: false);
        return false;
      }
      if (!ref.mounted) return false;
      final latestContextError = _contextError() ?? expenseSplitError(state);
      if (latestContextError != null) {
        state = state.copyWith(saving: false, saveError: latestContextError);
        return false;
      }
      final success = await ref.read(expenseTransactionWriterProvider)(
        submission,
      );
      if (ref.mounted) {
        state = state.copyWith(
          saving: false,
          submitted: success,
          saveError: success
              ? null
              : 'Could not save. Check your connection and access, then try again.',
        );
      }
      return success;
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(
          saving: false,
          saveError:
              'Could not save. Check your connection and access, then try again.',
        );
      }
      return false;
    }
  }
}
