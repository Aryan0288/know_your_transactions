import 'package:flutter/material.dart';

import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/finance_widgets.dart';
import '../../../view_model/statistics_comparison_presentation.dart';
import 'statistics_comparison_bar.dart';

class StatisticsComparisonSummary extends StatelessWidget {
  final StatisticsComparisonPresentation presentation;
  final VoidCallback onPickBaseline;
  final VoidCallback onPickTarget;
  final VoidCallback onSwap;

  const StatisticsComparisonSummary({
    super.key,
    required this.presentation,
    required this.onPickBaseline,
    required this.onPickTarget,
    required this.onSwap,
  });

  @override
  Widget build(BuildContext context) => FinanceCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ComparisonMonthPickers(
          presentation: presentation,
          onPickBaseline: onPickBaseline,
          onPickTarget: onPickTarget,
          onSwap: onSwap,
        ),
        const SizedBox(height: 22),
        _ComparisonResult(presentation: presentation),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 18),
          child: Divider(height: 1, color: FinanceColors.line),
        ),
        StatisticsComparisonBar(
          key: const ValueKey('comparison-baseline-total'),
          label: presentation.baseline.periodLabel,
          amount: presentation.baseline.amount,
          fraction: presentation.baseline.fraction,
          color: ComparisonStyle.baseline,
          month: presentation.baseline,
        ),
        const SizedBox(height: 17),
        StatisticsComparisonBar(
          key: const ValueKey('comparison-target-total'),
          label: presentation.target.periodLabel,
          amount: presentation.target.amount,
          fraction: presentation.target.fraction,
          color: ComparisonStyle.bar(presentation.change.tone),
          month: presentation.target,
        ),
      ],
    ),
  );
}

class _ComparisonMonthPickers extends StatelessWidget {
  final StatisticsComparisonPresentation presentation;
  final VoidCallback onPickBaseline, onPickTarget, onSwap;
  const _ComparisonMonthPickers({
    required this.presentation,
    required this.onPickBaseline,
    required this.onPickTarget,
    required this.onSwap,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final before = FinancePickerField(
        key: const ValueKey('Compare from'),
        label: 'Compare from',
        value: presentation.baseline.pickerLabel,
        icon: Icons.calendar_month_rounded,
        showIcon: false,
        onPressed: onPickBaseline,
      );
      final after = FinancePickerField(
        key: const ValueKey('Compare with'),
        label: 'Compare with',
        value: presentation.target.pickerLabel,
        icon: Icons.calendar_month_rounded,
        showIcon: false,
        onPressed: onPickTarget,
      );
      final swap = IconButton(
        tooltip: 'Swap comparison months',
        onPressed: onSwap,
        color: FinanceColors.green,
        iconSize: 19,
        icon: const Icon(Icons.swap_horiz_rounded),
      );
      if (constraints.maxWidth < 280 ||
          MediaQuery.textScalerOf(context).scale(14) > 19) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            before,
            Align(alignment: Alignment.centerRight, child: swap),
            after,
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: before),
          swap,
          Expanded(child: after),
        ],
      );
    },
  );
}

class _ComparisonResult extends StatelessWidget {
  final StatisticsComparisonPresentation presentation;
  const _ComparisonResult({required this.presentation});

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          presentation.contextLabel,
          style: financeTextStyle(12, color: FinanceColors.muted),
        ),
        const SizedBox(height: 7),
        LayoutBuilder(
          builder: (context, constraints) => Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 8,
            runSpacing: 2,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    presentation.change.amount,
                    style: financeTextStyle(33, weight: FontWeight.w800),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  presentation.change.qualifier,
                  style: financeTextStyle(18, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FinanceBadge(
          label: presentation.change.status,
          icon: ComparisonStyle.icon(presentation.change.direction),
          color: ComparisonStyle.foreground(presentation.change.tone),
          background: ComparisonStyle.background(presentation.change.tone),
        ),
        const SizedBox(height: 9),
        Text(
          presentation.note,
          style: financeTextStyle(12, color: FinanceColors.muted),
        ),
      ],
    ),
  );
}
