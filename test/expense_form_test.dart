import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:know_your_expenses/features/home/model/group_model.dart';
import 'package:know_your_expenses/features/home/view_model/view_model_group.dart';
import 'package:know_your_expenses/features/transaction/model/model_expense_form.dart';
import 'package:know_your_expenses/features/transaction/service/expense_form_calculator.dart';
import 'package:know_your_expenses/features/transaction/view_model/view_model_add_expenses.dart';

import 'helpers/expense_form_fixtures.dart';

void main() {
  test(
    'Amounts retain paise and reject invalid or unsupported decimal values',
    () {
      expect(expenseAmountInPaise('1299.50'), 129950);
      expect(expenseAmountInPaise('0.01'), 1);
      expect(expenseAmountInPaise('100.'), 10000);
      for (final invalid in [
        '',
        '-5',
        'NaN',
        'Infinity',
        '1e5',
        '12.345',
        '1..2',
      ]) {
        expect(expenseAmountError(invalid), isNotNull, reason: invalid);
      }
      expect(expenseAmountError('0.00'), isNotNull);
      expect(expenseDecimal(125.75), '125.75');
    },
  );

  Future<ProviderContainer> open(
    ExpenseFormArguments arguments, {
    ExpenseTransactionWriter? writer,
    List<Override> extra = const [],
  }) async {
    final container = ProviderContainer(
      overrides: expenseTestOverrides(writer: writer, extra: extra),
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      expenseFormProvider(arguments),
      (_, next) {},
    );
    addTearDown(subscription.close);
    await container.read(userGroupsStreamProvider.future);
    final draft = container.read(expenseFormProvider(arguments));
    if (draft.split || draft.wages) {
      await container.read(
        groupMembersDetailsByIdProvider(
          arguments.initialGroupId ?? arguments.source!.groupId!,
        ).future,
      );
    }
    await container.pump();
    return container;
  }

  test(
    'Fresh forms use Other/Personal, preserve prefilled decimals, and are independent',
    () async {
      final arguments = ExpenseFormArguments(initialAmount: 80.25);
      final container = await open(arguments);
      expect(
        container.read(expenseFormProvider(arguments)).category.id,
        'other',
      );
      expect(container.read(expenseFormProvider(arguments)).amount, '80.25');
      expect(
        container.read(expenseFormProvider(arguments)).spaceId,
        'personal',
      );
      final controller = container.read(
        expenseFormProvider(arguments).notifier,
      );
      expect(controller.dirty, isFalse);
      controller.amount('90.50');
      expect(controller.dirty, isTrue);
      final another = ExpenseFormArguments();
      final otherSubscription = container.listen(
        expenseFormProvider(another),
        (_, next) {},
      );
      addTearDown(otherSubscription.close);
      expect(container.read(expenseFormProvider(another)).amount, isEmpty);
    },
  );

  test(
    'Equal splits distribute remaining paise exactly; custom splits must balance',
    () async {
      final arguments = ExpenseFormArguments(
        initialGroupId: 'trip',
        initialAmount: 10,
      );
      final container = await open(arguments);
      final controller = container.read(
        expenseFormProvider(arguments).notifier,
      );
      var draft = container.read(expenseFormProvider(arguments));
      expect(expenseSplitInPaise(draft).values, [334, 333, 333]);
      expect(
        controller.dirty,
        isFalse,
        reason: 'Loading default members is not a user edit.',
      );
      controller.splitMode(true);
      controller.memberAmount('user', '0');
      draft = container.read(expenseFormProvider(arguments));
      expect(expenseSplitError(draft), contains('add up'));
      controller.memberAmount('user', '3.34');
      expect(
        expenseSplitError(container.read(expenseFormProvider(arguments))),
        isNull,
      );
      controller.splitMode(false);
      controller.selectMember('aman', false);
      expect(
        expenseSplitInPaise(
          container.read(expenseFormProvider(arguments)),
        ).values,
        [500, 500],
      );
    },
  );

  test(
    'Editing retains selected people, custom amounts, date and original SMS metadata',
    () async {
      ExpenseSubmission? saved;
      final source = expenseTestTransaction(
        shared: true,
        amounts: {'user': 25.25, 'riya': 100.50},
      );
      final arguments = ExpenseFormArguments(original: source);
      final container = await open(
        arguments,
        writer: (submission) async {
          saved = submission;
          return true;
        },
      );
      final controller = container.read(
        expenseFormProvider(arguments).notifier,
      );
      final draft = container.read(expenseFormProvider(arguments));
      expect(draft.selectedMembers, ['user', 'riya']);
      expect(draft.customAmounts, {'user': '25.25', 'riya': '100.50'});
      expect(draft.date, source.date);
      expect(controller.dirty, isFalse);
      controller.space('personal');
      expect(container.read(expenseFormProvider(arguments)).spaceId, 'trip');
      expect(await controller.submit(confirm: (_) async => true), isTrue);
      expect(saved!.original, same(source));
      expect(saved!.original!.smsHash, 'existing-hash');
      expect(saved!.splitWith, ['user', 'riya']);
      expect(saved!.splitAmounts, {'user': 25.25, 'riya': 100.50});
      expect(saved!.amount, 125.75);
    },
  );

  test(
    'Switching spaces discards previous participant scope; late results cannot overwrite it',
    () async {
      final lateMembers = StreamController<List<Map<String, dynamic>>>();
      addTearDown(lateMembers.close);
      final arguments = ExpenseFormArguments();
      final container = await open(
        arguments,
        extra: [
          groupMembersDetailsByIdProvider.overrideWith(
            (ref, id) => id == 'trip'
                ? lateMembers.stream
                : Stream.value(expenseTestMembers),
          ),
        ],
      );
      final controller = container.read(
        expenseFormProvider(arguments).notifier,
      );
      controller.space('trip');
      controller.space('wages');
      await container.read(groupMembersDetailsByIdProvider('wages').future);
      lateMembers.add([
        {'uid': 'old', 'name': 'Old space member'},
      ]);
      await container.pump();
      final draft = container.read(expenseFormProvider(arguments));
      expect(draft.spaceId, 'wages');
      expect(draft.category.id, 'cat_wages');
      expect(draft.selectedMembers.length, 1);
      expect(draft.members.map((m) => m.id), isNot(contains('old')));
    },
  );

  test(
    'Wages preserve the selected recipient/mode and cancelled confirmation writes nothing',
    () async {
      final writes = <ExpenseSubmission>[];
      final arguments = ExpenseFormArguments(
        initialGroupId: 'wages',
        initialAmount: 250.50,
        initialRecipientId: 'riya',
        initialPaymentMode: 'online',
      );
      final container = await open(
        arguments,
        writer: (s) async {
          writes.add(s);
          return true;
        },
      );
      final controller = container.read(
        expenseFormProvider(arguments).notifier,
      );
      controller.type(false);
      expect(await controller.submit(confirm: (_) async => false), isFalse);
      expect(writes, isEmpty);
      expect(
        await controller.submit(
          confirm: (s) async {
            expect(s.recipientName, 'Riya');
            return true;
          },
        ),
        isTrue,
      );
      expect(writes.single.category.id, 'cat_wages');
      expect(writes.single.isExpense, isTrue);
      expect(writes.single.splitWith, ['riya']);
      expect(writes.single.splitAmounts, {'riya': 250.50});
      expect(writes.single.paymentMode, 'online');
    },
  );

  test(
    'Missing spaces never fall back to a different group or to Personal',
    () async {
      var count = 0;
      final arguments = ExpenseFormArguments(
        initialAmount: 100,
        initialGroupId: 'missing',
      );
      final container = await open(
        arguments,
        writer: (_) async {
          count++;
          return true;
        },
        extra: [
          userGroupsStreamProvider.overrideWith((ref) => Stream.value([])),
        ],
      );
      final controller = container.read(
        expenseFormProvider(arguments).notifier,
      );
      expect(await controller.submit(confirm: (_) async => true), isFalse);
      expect(count, 0);
      expect(container.read(expenseFormProvider(arguments)).spaceId, 'missing');
      expect(
        container.read(expenseFormProvider(arguments)).saveError,
        contains('no longer available'),
      );
    },
  );

  test(
    'Duplicate submissions share one write; failure retains input and allows retry',
    () async {
      final pending = Completer<bool>();
      var calls = 0;
      final arguments = ExpenseFormArguments(initialAmount: 80.25);
      final container = await open(
        arguments,
        writer: (_) {
          calls++;
          return calls == 1 ? pending.future : Future.value(true);
        },
      );
      final controller = container.read(
        expenseFormProvider(arguments).notifier,
      );
      final first = controller.submit(confirm: (_) async => true);
      await Future<void>.delayed(Duration.zero);
      expect(await controller.submit(confirm: (_) async => true), isFalse);
      expect(calls, 1);
      pending.complete(false);
      expect(await first, isFalse);
      expect(container.read(expenseFormProvider(arguments)).amount, '80.25');
      expect(
        container.read(expenseFormProvider(arguments)).saveError,
        isNotNull,
      );
      expect(await controller.submit(confirm: (_) async => true), isTrue);
      expect(calls, 2);
      expect(controller.dirty, isFalse);
    },
  );

  test('Lost access during wages confirmation prevents the write', () async {
    final stream = StreamController<List<GroupModel>>.broadcast();
    addTearDown(stream.close);
    var writes = 0;
    final arguments = ExpenseFormArguments(
      initialGroupId: 'wages',
      initialAmount: 100,
    );
    final container = ProviderContainer(
      overrides: expenseTestOverrides(
        writer: (_) async {
          writes++;
          return true;
        },
        extra: [userGroupsStreamProvider.overrideWith((ref) => stream.stream)],
      ),
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      expenseFormProvider(arguments),
      (_, next) {},
    );
    addTearDown(subscription.close);
    stream.add(expenseTestGroups);
    await container.read(userGroupsStreamProvider.future);
    await container.read(groupMembersDetailsByIdProvider('wages').future);
    await container.pump();
    final controller = container.read(expenseFormProvider(arguments).notifier);
    expect(
      await controller.submit(
        confirm: (_) async {
          stream.add([
            expenseTestGroup('wages', type: 'wages', admin: 'someone-else'),
          ]);
          await container.pump();
          return true;
        },
      ),
      isFalse,
    );
    expect(writes, 0);
    expect(
      container.read(expenseFormProvider(arguments)).saveError,
      contains('Only admins'),
    );
  });
}
