import 'package:flutter/material.dart';

import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/finance_widgets.dart';
import '../../../view_model/statistics_comparison_presentation.dart';

abstract final class ComparisonStyle {
  static const baseline = Color(0xFFBBCDC0);
  static const track = Color(0xFFF0F4F1);

  static Color foreground(ComparisonTone tone) => switch (tone) {
    ComparisonTone.positive => FinanceColors.green,
    ComparisonTone.negative => FinanceColors.increase,
    ComparisonTone.neutral => const Color(0xFF52635A),
  };

  static Color background(ComparisonTone tone) => switch (tone) {
    ComparisonTone.positive => FinanceColors.pale,
    ComparisonTone.negative => const Color(0xFFFFF0E8),
    ComparisonTone.neutral => const Color(0xFFEDF2EF),
  };

  static Color bar(ComparisonTone tone) => switch (tone) {
    ComparisonTone.positive => FinanceColors.green,
    ComparisonTone.negative => const Color(0xFFC8754C),
    ComparisonTone.neutral => const Color(0xFF9CAFA2),
  };

  static IconData icon(ComparisonDirection direction) => switch (direction) {
    ComparisonDirection.same => Icons.horizontal_rule_rounded,
    ComparisonDirection.higher => Icons.north_east_rounded,
    ComparisonDirection.lower => Icons.south_east_rounded,
  };
}

/// Both rows receive fractions calculated against the same maximum.
class StatisticsComparisonBar extends StatelessWidget {
  final String label;
  final String amount;
  final double fraction;
  final Color color;
  final ComparisonMonthPresentation? month;

  const StatisticsComparisonBar({
    super.key,
    required this.label,
    required this.amount,
    required this.fraction,
    required this.color,
    this.month,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (month == null)
        FinanceValueRow(label: label, value: amount)
      else
        LayoutBuilder(
          builder: (context, constraints) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: financeTextStyle(13, weight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * .5,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    amount,
                    style: financeTextStyle(18, weight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      const SizedBox(height: 7),
      ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: month == null ? 6 : 10,
            child: ColoredBox(
              color: ComparisonStyle.track,
              child: Align(
                alignment: Alignment.centerLeft,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: fraction, end: fraction),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) => FractionallySizedBox(
                    widthFactor: value,
                    heightFactor: 1,
                    child: child,
                  ),
                  child: ColoredBox(color: color),
                ),
              ),
            ),
          ),
        ),
      ),
      if (month case final period?) ...[
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          runSpacing: 3,
          children: [
            Text(
              period.dates,
              style: financeTextStyle(11, color: FinanceColors.muted),
            ),
            Text(
              period.status,
              style: financeTextStyle(
                11,
                weight: FontWeight.w700,
                color: FinanceColors.muted,
              ),
            ),
          ],
        ),
      ],
    ],
  );
}
