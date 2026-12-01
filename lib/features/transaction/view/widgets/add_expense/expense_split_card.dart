import 'package:flutter/material.dart';

import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/finance_text_field.dart';
import '../../../../common_widgets/finance_widgets.dart';
import '../../../model/model_expense_form.dart';
import '../../../service/expense_form_calculator.dart';
import 'expense_amount_header.dart';

class ExpenseSplitCard extends StatelessWidget {
  final ExpenseFormState draft;
  final ValueChanged<bool> onMode;
  final void Function(String, bool) onMember;
  final void Function(String, String) onAmount;
  final VoidCallback onRetry;
  const ExpenseSplitCard({
    super.key,
    required this.draft,
    required this.onMode,
    required this.onMember,
    required this.onAmount,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final allocations = expenseSplitInPaise(draft);
    final error = expenseSplitError(draft);
    return FinanceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Split with',
                style: financeTextStyle(15, weight: FontWeight.w700),
              ),
              const Spacer(),
              Text(
                '${draft.selectedMembers.length} people',
                style: financeTextStyle(12, color: FinanceColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Equal')),
              ButtonSegment(value: true, label: Text('Custom')),
            ],
            selected: {draft.customSplit},
            onSelectionChanged: draft.busy
                ? null
                : (value) => onMode(value.single),
          ),
          const SizedBox(height: 12),
          if (draft.membersLoading)
            const Center(child: CircularProgressIndicator())
          else if (draft.membersFailed)
            FinanceMessage('Could not load members.', onRetry: onRetry)
          else ...[
            for (final member in draft.members)
              _ExpenseMemberRow(
                key: ValueKey('expense-member-${member.id}'),
                member: member,
                selected: draft.selectedMembers.contains(member.id),
                amount: draft.customAmounts[member.id] ?? '',
                paise: allocations[member.id] ?? 0,
                custom: draft.customSplit,
                enabled: !draft.busy,
                onMember: (checked) => onMember(member.id, checked),
                onAmount: (amount) => onAmount(member.id, amount),
              ),
            for (final id in draft.selectedMembers.where(
              (id) => !draft.members.any((m) => m.id == id),
            ))
              CheckboxListTile(
                value: true,
                title: const Text('Member no longer in this space'),
                onChanged: draft.busy ? null : (_) => onMember(id, false),
              ),
            if (error != null &&
                (draft.showErrors ||
                    draft.customSplit ||
                    draft.members.isEmpty))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: FinanceMessage(error),
              ),
          ],
        ],
      ),
    );
  }
}

class _ExpenseMemberRow extends StatelessWidget {
  final ExpenseMember member;
  final bool selected;
  final String amount;
  final int paise;
  final bool custom;
  final bool enabled;
  final ValueChanged<bool> onMember;
  final ValueChanged<String> onAmount;
  const _ExpenseMemberRow({
    super.key,
    required this.member,
    required this.selected,
    required this.amount,
    required this.paise,
    required this.custom,
    required this.enabled,
    required this.onMember,
    required this.onAmount,
  });
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Checkbox(
        value: selected,
        onChanged: enabled ? (value) => onMember(value ?? false) : null,
      ),
      Expanded(child: Text(member.name, style: financeTextStyle(13))),
      const SizedBox(width: 8),
      if (custom && selected)
        SizedBox(
          width: 100,
          child: FinanceTextField(
            key: ValueKey('expense-share-${member.id}-$custom'),
            initialValue: amount,
            hint: '0.00',
            label: 'Share',
            prefix: '₹ ',
            enabled: enabled,
            padding: const EdgeInsets.symmetric(vertical: 10),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [ExpenseAmountFormatter()],
            textAlign: TextAlign.end,
            onChanged: onAmount,
          ),
        )
      else
        Flexible(
          child: Text(
            '₹${(paise / 100).toStringAsFixed(2)}',
            textAlign: TextAlign.end,
            style: financeTextStyle(13, weight: FontWeight.w600),
          ),
        ),
    ],
  );
}
