import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/finance_text_field.dart';
import '../../../../common_widgets/finance_widgets.dart';
import 'expense_date_sheet.dart';

class ExpenseDetailsCard extends StatelessWidget {
  final DateTime date;
  final DateTime today;
  final TextEditingController description;
  final bool enabled;
  final ValueChanged<DateTime> onDate;
  final ValueChanged<String> onDescription;
  const ExpenseDetailsCard({
    super.key,
    required this.date,
    required this.today,
    required this.description,
    required this.onDate,
    required this.onDescription,
    this.enabled = true,
  });
  @override
  Widget build(BuildContext context) {
    final isToday = DateUtils.isSameDay(date, today);
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final isYesterday = DateUtils.isSameDay(date, yesterday);
    return FinanceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 17,
                color: FinanceColors.green,
              ),
              const SizedBox(width: 9),
              Text(
                'Date',
                style: financeTextStyle(14, weight: FontWeight.w700),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  DateFormat('dd MMM yyyy').format(date),
                  textAlign: TextAlign.end,
                  style: financeTextStyle(12, color: FinanceColors.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _DateChoice(
                  label: 'Today',
                  selected: isToday,
                  enabled: enabled,
                  onPressed: () => onDate(today),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: _DateChoice(
                  label: 'Yesterday',
                  selected: isYesterday,
                  enabled: enabled,
                  onPressed: () => onDate(yesterday),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: _DateChoice(
                  label: !isToday && !isYesterday
                      ? DateFormat('dd MMM').format(date)
                      : 'Choose date',
                  accessibilityLabel: 'Choose date',
                  selected: !isToday && !isYesterday,
                  enabled: enabled,
                  onPressed: () async {
                    final chosen = await showExpenseDatePicker(
                      context,
                      selected: date,
                      today: today,
                    );
                    if (chosen != null && context.mounted) onDate(chosen);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(color: FinanceColors.line, height: 1),
          const SizedBox(height: 16),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              const Icon(
                Icons.notes_rounded,
                color: FinanceColors.green,
                size: 18,
              ),
              Text(
                'Description',
                style: financeTextStyle(14, weight: FontWeight.w700),
              ),
              Text(
                'Optional',
                style: financeTextStyle(11.5, color: FinanceColors.muted),
              ),
            ],
          ),
          FinanceTextField(
            key: const ValueKey('expense-description'),
            controller: description,
            enabled: enabled,
            hint: 'What was this for?',
            isDense: false,
            minLines: 1,
            maxLines: 3,
            maxLength: 500,
            onChanged: onDescription,
          ),
        ],
      ),
    );
  }
}

class _DateChoice extends StatelessWidget {
  final String label;
  final String? accessibilityLabel;
  final bool selected;
  final bool enabled;
  final VoidCallback onPressed;
  const _DateChoice({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onPressed,
    this.accessibilityLabel,
  });
  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    label: accessibilityLabel,
    child: SizedBox(
      width: double.infinity,
      child: TextButton(
        key: ValueKey('date-${accessibilityLabel ?? label}'),
        onPressed: enabled
            ? () {
                HapticFeedback.selectionClick();
                onPressed();
              }
            : null,
        style:
            TextButton.styleFrom(
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              backgroundColor: selected
                  ? FinanceColors.green
                  : const Color(0xFFF4F8F5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: selected ? FinanceColors.green : FinanceColors.line,
                ),
              ),
            ).copyWith(
              animationDuration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 160),
            ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: financeTextStyle(
            11.5,
            weight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? Colors.white : FinanceColors.ink,
          ),
        ),
      ),
    ),
  );
}
