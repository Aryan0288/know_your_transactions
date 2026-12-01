import 'package:flutter/material.dart';

import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/finance_text_field.dart';
import '../../../../common_widgets/finance_widgets.dart';

class ExpenseSaveBar extends StatelessWidget {
  final String space;
  final String category;
  final String title;
  final String? error;
  final bool saving;
  final VoidCallback onSave;
  const ExpenseSaveBar({
    super.key,
    required this.space,
    required this.category,
    required this.title,
    required this.onSave,
    this.saving = false,
    this.error,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(20, 12, 20, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null) ...[
            FinanceMessage(error!),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              const Icon(
                Icons.layers_outlined,
                size: 14,
                color: FinanceColors.muted,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  space,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: financeTextStyle(11.5, color: FinanceColors.muted),
                ),
              ),
              const SizedBox(width: 10),
              const Icon(Icons.circle, size: 3, color: FinanceColors.muted),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: financeTextStyle(11.5, color: FinanceColors.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          elevatedButton(
            onPressed: onSave,
            title: title,
            color: FinanceColors.green,
            isLoading: saving,
            isShowShadow: false,
            icon: const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(Icons.check_rounded, size: 19),
            ),
            buttonStyle: ElevatedButton.styleFrom(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
