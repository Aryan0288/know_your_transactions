import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/finance_text_field.dart';

/// Validates the entire edit, including paste and replacement selections.
class ExpenseAmountFormatter extends TextInputFormatter {
  static final _pattern = RegExp(r'^\d{0,12}(?:\.\d{0,2})?$');
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => _pattern.hasMatch(newValue.text) ? newValue : oldValue;
}

/// The field stays mounted while its display moves between the two header sizes.
class ExpenseHeaderValue extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focus;
  final double progress;
  final bool enabled;
  final VoidCallback onEdit;
  final ValueChanged<String> onChanged;
  const ExpenseHeaderValue({
    super.key,
    required this.controller,
    required this.focus,
    required this.progress,
    required this.enabled,
    required this.onEdit,
    required this.onChanged,
  });

  static final _currency = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  @override
  Widget build(BuildContext context) {
    final compact = progress > .02;
    final editing = focus.hasFocus && !compact;
    final value = double.tryParse(controller.text) ?? 0;
    final formatted = _currency.format(value);
    final style = financeTextStyle(
      46 - 24 * progress,
      weight: FontWeight.w800,
      color: Colors.white,
    );
    return Stack(
      alignment: Alignment.centerLeft,
      children: [
        ExcludeSemantics(
          excluding: !compact,
          child: IgnorePointer(
            ignoring: !compact,
            child: InkWell(
              key: const ValueKey('compact-amount'),
              onTap: compact && enabled ? onEdit : null,
              borderRadius: BorderRadius.circular(10),
              child: Semantics(
                button: true,
                label: '$formatted. Edit amount',
                excludeSemantics: true,
                child: Opacity(
                  opacity: editing ? 0 : 1,
                  child: SizedBox.expand(
                    child: FittedBox(
                      alignment: Alignment.centerLeft,
                      fit: BoxFit.scaleDown,
                      child: Text(formatted, style: style),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        IgnorePointer(
          ignoring: compact,
          child: ExcludeSemantics(
            excluding: compact,
            child: Opacity(
              opacity: editing ? 1 : 0,
              alwaysIncludeSemantics: !compact,
              child: Row(
                children: [
                  Text('₹', style: style),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FinanceTextField(
                      key: const ValueKey('expense-amount'),
                      controller: controller,
                      focusNode: focus,
                      enabled: enabled,
                      hint: '0.00',
                      padding: EdgeInsets.zero,
                      onChanged: onChanged,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [ExpenseAmountFormatter()],
                      style: style,
                      hintStyle: style.copyWith(color: Colors.white60),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
