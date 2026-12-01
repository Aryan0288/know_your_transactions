import 'package:flutter/material.dart';

import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/finance_widgets.dart';
import '../../../view_model/statistics_comparison_presentation.dart';
import '../category_icon.dart';
import 'statistics_comparison_bar.dart';

class StatisticsComparisonCategory extends StatelessWidget {
  final ComparisonCategoryPresentation category;
  final ComparisonMonthPresentation baseline, target;

  const StatisticsComparisonCategory({
    super.key,
    required this.category,
    required this.baseline,
    required this.target,
  });

  @override
  Widget build(BuildContext context) => FinanceCard(
    radius: 20,
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final name = Row(
              children: [
                Container(
                  width: 37,
                  height: 37,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: FinanceColors.pale,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: CategoryIcon(
                    categoryId: category.category.categoryId,
                    iconKey: category.category.iconKey,
                    fallback: category.category.icon,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    category.name,
                    style: financeTextStyle(14, weight: FontWeight.w800),
                  ),
                ),
              ],
            );
            final badge = FinanceBadge(
              label: category.change.categoryLabel,
              icon: ComparisonStyle.icon(category.change.direction),
              color: ComparisonStyle.foreground(category.change.tone),
              background: ComparisonStyle.background(category.change.tone),
            );
            if (constraints.maxWidth < 290 ||
                MediaQuery.textScalerOf(context).scale(14) > 19) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [name, const SizedBox(height: 10), badge],
              );
            }
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: name),
                const SizedBox(width: 10),
                Flexible(child: badge),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        StatisticsComparisonBar(
          key: const ValueKey('category-baseline'),
          label: baseline.periodLabel,
          amount: category.beforeAmount,
          fraction: category.beforeFraction,
          color: ComparisonStyle.baseline,
        ),
        const SizedBox(height: 10),
        StatisticsComparisonBar(
          key: const ValueKey('category-target'),
          label: target.periodLabel,
          amount: category.afterAmount,
          fraction: category.afterFraction,
          color: ComparisonStyle.bar(category.change.tone),
        ),
      ],
    ),
  );
}
