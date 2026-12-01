import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/finance_widgets.dart';
import '../../../../constants/statistics_strings.dart';
import '../../../model/model_statistics.dart';
import '../../../view_model/view_model_statistics.dart';
import 'statistics_presentation.dart';

class StatisticsSortPopup extends ConsumerWidget {
  const StatisticsSortPopup({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(statisticsSortProvider);
    const icons = {
      StatisticsSort.newest: Icons.schedule_rounded,
      StatisticsSort.oldest: Icons.history_rounded,
      StatisticsSort.highest: Icons.south_rounded,
      StatisticsSort.lowest: Icons.north_rounded,
    };
    return PopupMenuButton<StatisticsSort>(
      key: const ValueKey('statistics-sort'),
      tooltip: StatisticsStrings.sort,
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 12,
      shadowColor: FinanceColors.ink.withValues(alpha: .15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: FinanceColors.line),
      ),
      onSelected: (sort) {
        HapticFeedback.selectionClick();
        ref.read(statisticsSortProvider.notifier).select(sort);
      },
      itemBuilder: (_) => StatisticsSort.values
          .map(
            (sort) => PopupMenuItem(
              value: sort,
              height: 54,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: sort == selected
                      ? FinanceColors.pale
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Semantics(
                  selected: sort == selected,
                  child: Row(
                    children: [
                      Icon(
                        icons[sort],
                        size: 19,
                        color: sort == selected
                            ? statisticsGreen
                            : FinanceColors.muted,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          statisticsSortLabel(sort),
                          style: financeTextStyle(
                            12.5,
                            weight: sort == selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: sort == selected
                                ? statisticsGreen
                                : FinanceColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (sort == selected)
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 18,
                          color: statisticsGreen,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          )
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          color: FinanceColors.pale,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sort_rounded, size: 16, color: statisticsGreen),
            const SizedBox(width: 5),
            Text(
              statisticsSortLabel(selected),
              style: financeTextStyle(
                11.5,
                weight: FontWeight.w600,
                color: statisticsGreen,
              ),
            ),
            const SizedBox(width: 3),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: statisticsGreen,
            ),
          ],
        ),
      ),
    );
  }
}
