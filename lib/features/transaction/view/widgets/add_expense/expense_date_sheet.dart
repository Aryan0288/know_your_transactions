import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/finance_widgets.dart';
import '../../../../common_widgets/finance_bottom_sheet.dart';

Future<DateTime?> showExpenseDatePicker(
  BuildContext context, {
  required DateTime selected,
  required DateTime today,
}) => showFinanceBottomSheet<DateTime>(
  context: context,
  builder: (_) => ExpenseDatePicker(selected: selected, today: today),
);

class ExpenseDatePicker extends StatefulWidget {
  final DateTime selected;
  final DateTime today;
  const ExpenseDatePicker({
    super.key,
    required this.selected,
    required this.today,
  });
  @override
  State<ExpenseDatePicker> createState() => _ExpenseDatePickerState();
}

class _ExpenseDatePickerState extends State<ExpenseDatePicker> {
  late final ValueNotifier<DateTime> selected;
  late final DateTime firstDate;
  @override
  void initState() {
    super.initState();
    selected = ValueNotifier(
      DateUtils.dateOnly(
        widget.selected.isAfter(widget.today) ? widget.today : widget.selected,
      ),
    );
    firstDate = DateTime(
      selected.value.year < 2000 ? selected.value.year : 2000,
    );
  }

  @override
  void dispose() {
    selected.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<DateTime>(
    valueListenable: selected,
    builder: (context, date, _) => FinanceBottomSheet(
      title: 'Choose date',
      subtitle: 'When did this transaction happen?',
      fraction: .87,
      maxHeight: 600,
      footer: Row(
        children: [
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(95, 52),
              foregroundColor: FinanceColors.ink,
              side: const BorderSide(color: FinanceColors.line),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: elevatedButton(
              onPressed: () => Navigator.pop(context, selected.value),
              title: 'Use date',
              color: FinanceColors.green,
              isShowShadow: false,
              buttonStyle: ElevatedButton.styleFrom(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ),
        ],
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: FinanceColors.pale,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.event_outlined,
                    color: FinanceColors.green,
                    size: 25,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Selected date',
                          style: financeTextStyle(
                            11.5,
                            color: FinanceColors.muted,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          DateFormat('EEE, dd MMM yyyy').format(date),
                          style: financeTextStyle(
                            16,
                            weight: FontWeight.w700,
                            color: FinanceColors.deepGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Theme(
              data: Theme.of(context).copyWith(
                colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: FinanceColors.green,
                  onPrimary: Colors.white,
                  surface: Colors.white,
                  onSurface: FinanceColors.ink,
                ),
                datePickerTheme: DatePickerThemeData(
                  dayStyle: financeTextStyle(13, weight: FontWeight.w600),
                  weekdayStyle: financeTextStyle(
                    11.5,
                    color: FinanceColors.muted,
                  ),
                  dayForegroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? Colors.white
                        : states.contains(WidgetState.disabled)
                        ? const Color(0xFFC4CDC7)
                        : FinanceColors.ink,
                  ),
                  dayBackgroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? FinanceColors.green
                        : Colors.transparent,
                  ),
                  todayForegroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? Colors.white
                        : FinanceColors.green,
                  ),
                  todayBorder: const BorderSide(color: FinanceColors.green),
                  yearStyle: financeTextStyle(14),
                  surfaceTintColor: Colors.transparent,
                ),
              ),
              child: CalendarDatePicker(
                initialDate: date,
                firstDate: firstDate,
                lastDate: DateUtils.dateOnly(widget.today),
                currentDate: widget.today,
                onDateChanged: (value) => selected.value = value,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
