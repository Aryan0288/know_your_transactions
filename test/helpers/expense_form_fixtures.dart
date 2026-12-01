import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:know_your_expenses/features/home/model/group_model.dart';
import 'package:know_your_expenses/features/home/view_model/view_model_group.dart';
import 'package:know_your_expenses/features/transaction/model/model_transaction.dart';
import 'package:know_your_expenses/features/transaction/view_model/view_model_add_expenses.dart';
import 'package:know_your_expenses/features/transaction/view_model/view_model_transaction.dart';

final expenseTestNow = DateTime(2026, 11, 21, 14, 30);
GroupModel expenseTestGroup(
  String id, {
  String type = 'split',
  String admin = 'user',
}) => GroupModel(
  id: id,
  name: id == 'trip'
      ? 'Weekend trip'
      : id == 'wages'
      ? 'Staff wages'
      : 'Office',
  adminId: admin,
  admins: [admin],
  members: ['user', 'aman', 'riya'],
  memberLimits: {},
  type: type,
);
final expenseTestGroups = [
  expenseTestGroup('trip'),
  expenseTestGroup('business', type: 'business'),
  expenseTestGroup('wages', type: 'wages'),
];
final expenseTestMembers = [
  {'uid': 'user', 'name': 'You'},
  {'uid': 'aman', 'name': 'Aman'},
  {'uid': 'riya', 'name': 'Riya'},
];

TransactionModel expenseTestTransaction({
  bool shared = false,
  bool expense = true,
  String? groupId,
  Map<String, double>? amounts,
  List<String>? members,
}) => TransactionModel(
  id: 'existing-payment',
  amount: 125.75,
  description: 'Saved description',
  categoryId: 'food',
  categoryName: 'Food',
  iconCodePoint: kDefaultCategories[1].iconCodePoint,
  colorValue: kDefaultCategories[1].colorValue,
  iconKey: 'food',
  categoryGroupId: '',
  date: DateTime(2026, 8, 15, 10, 12, 13),
  userId: 'user',
  isExpense: expense,
  isShared: shared,
  groupId: shared ? groupId ?? 'trip' : null,
  splitWith: members ?? (shared ? ['user', 'riya'] : null),
  splitAmounts: amounts,
  smsHash: 'existing-hash',
  bankAccount: 'XX1234',
  refNumber: 'reference',
  rawSmsBody: 'INR 125.75 debited',
  merchantName: 'Saved merchant',
  paymentMode: 'online',
);

List<Override> expenseTestOverrides({
  ExpenseTransactionWriter? writer,
  List<Override> extra = const [],
}) {
  final overrides = <Override>[
    addExpenseNowProvider.overrideWith((ref) => expenseTestNow),
    addExpenseUserIdProvider.overrideWith((ref) => 'user'),
    userGroupsStreamProvider.overrideWith(
      (ref) => Stream.value(expenseTestGroups),
    ),
    groupMembersDetailsByIdProvider.overrideWith(
      (ref, id) => Stream.value(expenseTestMembers),
    ),
    categoriesProvider.overrideWith((ref) => Stream.value(kDefaultCategories)),
    allCategoryDefinitionsProvider.overrideWith((ref) => []),
    expenseTransactionWriterProvider.overrideWith(
      (ref) => writer ?? (_) async => true,
    ),
  ];
  return {
    for (final override in [...overrides, ...extra]) override.origin: override,
  }.values.toList();
}
