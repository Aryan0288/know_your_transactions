import 'package:flutter/material.dart';

import '../../../../common_widgets/common_widgets.dart';
import '../../../model/model_expense_form.dart';

Future<bool> confirmExpenseExit(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Discard this entry?'),
        content: const Text('Your unsaved changes will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    ) ??
    false;

Future<bool> confirmExpenseSubmission(
  BuildContext context,
  ExpenseSubmission submission,
) async {
  if (submission.groupType != 'wages') return true;
  return await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            'Confirm wages payment',
            style: financeTextStyle(19, weight: FontWeight.w700),
          ),
          content: Text(
            'Record ₹${submission.amount.toStringAsFixed(2)} to '
            '${submission.recipientName ?? 'the selected employee'} via ${submission.paymentMode?.toUpperCase()}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      ) ??
      false;
}
