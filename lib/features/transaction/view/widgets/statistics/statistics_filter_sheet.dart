import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/finance_widgets.dart';
import '../../../../constants/statistics_strings.dart';
import '../../../../home/view_model/view_model_group.dart';
import '../../../model/model_statistics.dart';
import '../../../view_model/view_model_statistics.dart';
import 'statistics_month_picker.dart';
import 'statistics_presentation.dart';

Future<void> showStatisticsFilters(
  BuildContext context,
  WidgetRef ref, {
  bool comparisonMode = false,
}) async {
  HapticFeedback.selectionClick();
  final filter = await showModalBottomSheet<StatisticsFilter>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    barrierColor: FinanceColors.ink.withValues(alpha: .32),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
    ),
    builder: (_) => Theme(
      data: financeTheme(Theme.of(context)),
      child: StatisticsFilterSheet(comparisonMode: comparisonMode),
    ),
  );
  if (filter != null && context.mounted) {
    ref.read(statisticsFilterProvider.notifier).apply(filter);
  }
}

class StatisticsFilterSheet extends ConsumerWidget {
  final bool comparisonMode;
  const StatisticsFilterSheet({super.key, this.comparisonMode = false});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(statisticsDraftProvider),
        controller = ref.read(statisticsDraftProvider.notifier);
    final groups = ref.watch(userGroupsStreamProvider);
    final names = {...ref.watch(statisticsSpaceNamesProvider)};
    names.putIfAbsent(draft.spaceId, () => 'Unavailable space');
    final today = ref.read(statisticsTodayProvider);
    Future<void> pickRange() async {
      final selected = await showDateRangePicker(
        context: context,
        firstDate: DateTime(1900),
        lastDate: DateTime(today.year, today.month, today.day),
        initialDateRange: draft.range == null
            ? null
            : DateTimeRange(start: draft.range!.start, end: draft.range!.end),
        helpText: 'Select custom range',
        saveText: 'Use range',
        confirmText: 'Use range',
        builder: (context, child) => Theme(
          data: financeTheme(Theme.of(context)).copyWith(
            colorScheme: ColorScheme.fromSeed(seedColor: statisticsGreen),
          ),
          child: child!,
        ),
      );
      if (selected != null && context.mounted) {
        controller.selectRange(
          StatisticsDateRange(selected.start, selected.end),
        );
      }
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .9,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          12,
          24,
          28 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD9E4DD),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 19),
            Row(
              children: [
                Expanded(
                  child: Text(
                    StatisticsStrings.filters,
                    style: financeTextStyle(21, weight: FontWeight.w800),
                  ),
                ),
                TextButton(
                  onPressed: controller.reset,
                  child: Text(
                    StatisticsStrings.reset,
                    style: financeTextStyle(
                      12,
                      weight: FontWeight.w700,
                      color: statisticsGreen,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Cancel filters',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: FinanceColors.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 17),
            FinanceDropdownField<String>(
              label: StatisticsStrings.space,
              value: draft.spaceId,
              icon: Icons.layers_outlined,
              items: names,
              onChanged: controller.selectSpace,
            ),
            if (groups.isLoading)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(),
              ),
            if (groups.hasError)
              TextButton.icon(
                onPressed: () => ref.invalidate(userGroupsStreamProvider),
                icon: const Icon(Icons.refresh),
                label: Text(
                  'Could not load spaces. Retry',
                  style: financeTextStyle(12, color: statisticsGreen),
                ),
              ),
            if (!comparisonMode) ...[
              const SizedBox(height: 20),
              FinanceDropdownField<StatisticsPeriod>(
                label: StatisticsStrings.timeFrame,
                value: draft.period,
                icon: Icons.date_range_rounded,
                items: const {
                  StatisticsPeriod.all: 'All time',
                  StatisticsPeriod.day: 'Today',
                  StatisticsPeriod.week: 'Last 7 days',
                  StatisticsPeriod.month: 'Month',
                  StatisticsPeriod.year: 'This year',
                  StatisticsPeriod.custom: StatisticsStrings.customRange,
                },
                onChanged: controller.selectPeriod,
              ),
              if (draft.period == StatisticsPeriod.month) ...[
                const SizedBox(height: 18),
                StatisticsMonthButton(
                  label: 'Month',
                  month: draft.month,
                  onPressed: () async {
                    final month = await showStatisticsMonthPicker(
                      context,
                      initial: draft.month,
                      today: today,
                    );
                    if (month != null && context.mounted) {
                      controller.selectMonth(month);
                    }
                  },
                ),
              ],
              if (draft.period == StatisticsPeriod.custom) ...[
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final start = FinancePickerField(
                      label: StatisticsStrings.startDate,
                      value: draft.range == null
                          ? 'Select date'
                          : DateFormat('d MMM yyyy').format(draft.range!.start),
                      icon: Icons.calendar_today_outlined,
                      onPressed: pickRange,
                    );
                    final end = FinancePickerField(
                      label: StatisticsStrings.endDate,
                      value: draft.range == null
                          ? 'Select date'
                          : DateFormat('d MMM yyyy').format(draft.range!.end),
                      icon: Icons.calendar_today_outlined,
                      onPressed: pickRange,
                    );
                    if (constraints.maxWidth < 300 ||
                        MediaQuery.textScalerOf(context).scale(14) > 19) {
                      return Column(
                        children: [start, const SizedBox(height: 12), end],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: start),
                        const SizedBox(width: 12),
                        Expanded(child: end),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: FinanceColors.muted,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '${draft.range?.inclusiveDays ?? 0} days selected · Both dates included',
                        style: financeTextStyle(11, color: FinanceColors.muted),
                      ),
                    ),
                  ],
                ),
              ],
            ],
            const SizedBox(height: 23),
            Text(
              StatisticsStrings.transactionType,
              style: financeTextStyle(12, weight: FontWeight.w700),
            ),
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F8F5),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: StatisticsType.values
                    .map(
                      (type) => Expanded(
                        child: TextButton(
                          onPressed: () => controller.selectType(type),
                          style: TextButton.styleFrom(
                            backgroundColor: draft.type == type
                                ? statisticsGreen
                                : Colors.transparent,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                          child: Text(
                            statisticsTypeLabel(type),
                            textAlign: TextAlign.center,
                            style: financeTextStyle(
                              12,
                              weight: FontWeight.w700,
                              color: draft.type == type
                                  ? Colors.white
                                  : FinanceColors.muted,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 25),
            elevatedButton(
              title: StatisticsStrings.apply,
              color: statisticsGreen,
              shadowColor: statisticsGreen.withValues(alpha: .15),
              buttonStyle: ElevatedButton.styleFrom(
                shadowColor: statisticsGreen.withValues(alpha: .15),
              ),
              onPressed: () =>
                  Navigator.pop(context, ref.read(statisticsDraftProvider)),
            ),
          ],
        ),
      ),
    );
  }
}
