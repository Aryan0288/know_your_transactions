import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../common_widgets/common_colors.dart';
import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/finance_widgets.dart';

import '../../../model/model_statistics.dart';
import 'statistics_presentation.dart';

Future<StatisticsMonth?> showStatisticsMonthPicker(
  BuildContext context, {
  required StatisticsMonth initial,
  required DateTime today,
}) => showDialog<StatisticsMonth>(
  context: context,
  builder: (_) => Theme(
    data: Theme.of(context).copyWith(
      textTheme: Theme.of(context).textTheme.apply(fontFamily: manRope),
    ),
    child: _MonthPicker(
      initial: initial,
      latest: StatisticsMonth.fromDate(today),
    ),
  ),
);

/// A PageController owns only the year-page animation; no mutable widget state.
class _MonthPicker extends StatefulWidget {
  final StatisticsMonth initial;
  final StatisticsMonth latest;
  const _MonthPicker({required this.initial, required this.latest});

  @override
  State<_MonthPicker> createState() => _MonthPickerState();
}

class _MonthPickerState extends State<_MonthPicker> {
  static const firstYear = 1900;
  late final PageController controller;

  @override
  void initState() {
    super.initState();
    controller = PageController(
      initialPage:
          widget.initial.year.clamp(firstYear, widget.latest.year) - firstYear,
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SizedBox(
          height: math.min(
            330 * scale,
            MediaQuery.sizeOf(context).height * .75,
          ),
          child: PageView.builder(
            controller: controller,
            itemCount: widget.latest.year - firstYear + 1,
            itemBuilder: (context, index) {
              final year = firstYear + index;
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Previous year',
                          onPressed: year > firstYear
                              ? () => controller.previousPage(
                                  duration: const Duration(milliseconds: 180),
                                  curve: Curves.easeOut,
                                )
                              : null,
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Expanded(
                          child: TextButton(
                            onPressed: () async {
                              final chosen = await showDialog<int>(
                                context: context,
                                builder: (context) => Dialog(
                                  child: SizedBox(
                                    width: 320,
                                    height: math.min(
                                      360,
                                      MediaQuery.sizeOf(context).height * .75,
                                    ),
                                    child: YearPicker(
                                      firstDate: DateTime(firstYear),
                                      lastDate: widget.latest.start,
                                      selectedDate: DateTime(year),
                                      onChanged: (date) =>
                                          Navigator.pop(context, date.year),
                                    ),
                                  ),
                                ),
                              );
                              if (chosen != null && mounted) {
                                controller.jumpToPage(chosen - firstYear);
                              }
                            },
                            child: Text(
                              '$year',
                              style: financeTextStyle(
                                18,
                                weight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Next year',
                          onPressed: year < widget.latest.year
                              ? () => controller.nextPage(
                                  duration: const Duration(milliseconds: 180),
                                  curve: Curves.easeOut,
                                )
                              : null,
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LayoutBuilder(
                      builder: (context, constraints) => Wrap(
                        children: List.generate(12, (index) {
                          final month = StatisticsMonth(year, index + 1);
                          final selected = month == widget.initial;
                          return SizedBox(
                            width: constraints.maxWidth / 3,
                            child: TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: selected
                                    ? statisticsGreen
                                    : null,
                                backgroundColor: selected
                                    ? statisticsGreen.withValues(alpha: .12)
                                    : null,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                  horizontal: 2,
                                ),
                              ),
                              onPressed: month.compareTo(widget.latest) <= 0
                                  ? () => Navigator.pop(context, month)
                                  : null,
                              child: Text(
                                DateFormat('MMM').format(month.start),
                                style: financeTextStyle(
                                  13,
                                  weight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: month.compareTo(widget.latest) > 0
                                      ? FinanceColors.muted
                                      : selected
                                      ? statisticsGreen
                                      : FinanceColors.ink,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class StatisticsMonthButton extends StatelessWidget {
  final String label;
  final StatisticsMonth month;
  final VoidCallback onPressed;
  const StatisticsMonthButton({
    super.key,
    required this.label,
    required this.month,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => FinancePickerField(
    label: label,
    value: statisticsMonthLabel(month),
    icon: Icons.calendar_month_rounded,
    onPressed: onPressed,
  );
}
