import 'package:flutter/material.dart';

import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/finance_text_field.dart';
import '../../../../common_widgets/finance_widgets.dart';
import '../../../model/model_expense_form.dart';

class ExpenseWagesCard extends StatelessWidget {
  final ExpenseFormState draft;
  final ValueChanged<String> onRecipient;
  final ValueChanged<String> onPayment;
  final VoidCallback onRetry;
  const ExpenseWagesCard({
    super.key,
    required this.draft,
    required this.onRecipient,
    required this.onPayment,
    required this.onRetry,
  });
  @override
  Widget build(BuildContext context) => FinanceCard(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.payments_outlined, color: FinanceColors.green),
            const SizedBox(width: 10),
            Text('Wages', style: financeTextStyle(15, weight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 16),
        if (draft.membersLoading)
          const Center(child: CircularProgressIndicator())
        else if (draft.membersFailed)
          FinanceMessage('Could not load employees.', onRetry: onRetry)
        else if (draft.members.isEmpty)
          const FinanceMessage(
            'No employees in this space. Add employees in Settings first.',
          )
        else
          FinanceDropdownField<String>(
            label: 'Employee',
            value: draft.selectedMembers.firstOrNull ?? '',
            icon: Icons.person_outline_rounded,
            items: {
              if (!draft.members.any(
                (m) => m.id == draft.selectedMembers.firstOrNull,
              ))
                draft.selectedMembers.firstOrNull ?? '':
                    'Select an available employee',
              for (final member in draft.members) member.id: member.name,
            },
            onChanged: draft.busy ? (_) {} : onRecipient,
          ),
        const SizedBox(height: 16),
        Text(
          'Payment mode',
          style: financeTextStyle(12, weight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(
              value: 'cash',
              label: Text('Cash'),
              icon: Icon(Icons.payments_outlined),
            ),
            ButtonSegment(
              value: 'online',
              label: Text('Online'),
              icon: Icon(Icons.payment_rounded),
            ),
          ],
          selected: {draft.paymentMode},
          onSelectionChanged: draft.busy
              ? null
              : (mode) => onPayment(mode.single),
        ),
      ],
    ),
  );
}
