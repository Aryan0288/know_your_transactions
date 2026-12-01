import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../common_widgets/closable_banner_ad.dart';
import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/common_widgets_scaffold.dart';
import '../../../../common_widgets/finance_widgets.dart';
import '../../../../constants/statistics_strings.dart';
import '../../../../home/view_model/view_model_group.dart';
import '../../../model/model_statistics.dart';
import '../../../service/statistics_formatters.dart';
import '../../../view_model/view_model_statistics.dart';

export '../../../service/statistics_formatters.dart';

const statisticsGreen = FinanceColors.green;
const statisticsDeepGreen = FinanceColors.deepGreen;
String statisticsMonthLabel(StatisticsMonth month) =>
    DateFormat('MMMM yyyy').format(month.start);
String statisticsRangeLabel(StatisticsDateRange range) =>
    '${DateFormat('d MMM yyyy').format(range.start)} – ${DateFormat('d MMM yyyy').format(range.end)}';
String statisticsPeriodLabel(StatisticsFilter filter) =>
    switch (filter.period) {
      StatisticsPeriod.all => 'All time',
      StatisticsPeriod.day => 'Today',
      StatisticsPeriod.week => 'Last 7 days',
      StatisticsPeriod.year => 'This year',
      StatisticsPeriod.month => statisticsMonthLabel(filter.month),
      StatisticsPeriod.custom =>
        filter.range == null
            ? StatisticsStrings.customRange
            : statisticsRangeLabel(filter.range!),
    };
String statisticsTypeLabel(StatisticsType type) =>
    type == StatisticsType.expense
    ? StatisticsStrings.paid
    : StatisticsStrings.received;
String statisticsSortLabel(StatisticsSort sort) => switch (sort) {
  StatisticsSort.newest => 'Newest first',
  StatisticsSort.oldest => 'Oldest first',
  StatisticsSort.highest => 'Amount: High to low',
  StatisticsSort.lowest => 'Amount: Low to high',
};
String statisticsMonthDates(StatisticsMonth month, DateTime today) {
  final current = month == StatisticsMonth.fromDate(today);
  final end = current
      ? today.day
      : DateTime(month.year, month.month + 1, 0).day;
  return '1–$end ${DateFormat('MMM yyyy').format(month.start)} · ${current ? 'in progress' : 'full month'}';
}

final statisticsSpaceNamesProvider = Provider<Map<String, String>>((ref) {
  final groups = ref.watch(userGroupsStreamProvider).asData?.value ?? [];
  return {
    'all': 'All Spaces',
    'personal': 'Personal Space',
    for (final group in groups) group.id: group.name,
  };
});
final statisticsBannerProvider = Provider<Widget>(
  (ref) => const ClosableBannerAd(),
);

class StatisticsScaffold extends ConsumerWidget {
  final String title;
  final VoidCallback onBack;
  final VoidCallback onFilters;
  final Widget body;
  const StatisticsScaffold({
    super.key,
    required this.title,
    required this.onBack,
    required this.onFilters,
    required this.body,
  });
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Theme(
      data: financeTheme(theme),
      child: CommonScaffold(
        backgroundColor: theme.brightness == Brightness.dark
            ? theme.colorScheme.surface
            : FinanceColors.background,
        body: Column(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    statisticsDeepGreen,
                    statisticsGreen,
                    Color(0xFF3EAF78),
                  ],
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(30),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 20, 10, 24),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        onPressed: onBack,
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: financeTextStyle(
                            20,
                            weight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .13),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: IconButton(
                          key: const ValueKey('statistics-filters'),
                          tooltip: StatisticsStrings.filters,
                          onPressed: onFilters,
                          icon: const Icon(
                            Icons.tune_rounded,
                            color: Colors.white,
                            size: 21,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(child: body),
            ref.watch(statisticsBannerProvider),
          ],
        ),
      ),
    );
  }
}

class StatisticsContextLine extends ConsumerWidget {
  final bool showPeriod;
  const StatisticsContextLine({super.key, this.showPeriod = true});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(statisticsFilterProvider);
    final names = ref.watch(statisticsSpaceNamesProvider);
    final identity = Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Icon(Icons.layers_outlined, size: 15, color: statisticsGreen),
        Text(
          names[filter.spaceId] ?? 'Selected space',
          style: financeTextStyle(12, weight: FontWeight.w600),
        ),
        Text(
          '· ${statisticsTypeLabel(filter.type)}',
          style: financeTextStyle(12, color: FinanceColors.muted),
        ),
      ],
    );
    if (!showPeriod) return identity;
    final period = filter.period == StatisticsPeriod.month
        ? DateFormat('MMM yyyy').format(filter.month.start)
        : statisticsPeriodLabel(filter);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (filter.period == StatisticsPeriod.custom ||
            constraints.maxWidth < 320 ||
            MediaQuery.textScalerOf(context).scale(12) > 16) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              identity,
              const SizedBox(height: 4),
              Text(
                period,
                style: financeTextStyle(12, color: FinanceColors.muted),
              ),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: identity),
            const SizedBox(width: 8),
            Text(
              period,
              style: financeTextStyle(12, color: FinanceColors.muted),
            ),
          ],
        );
      },
    );
  }
}

class StatisticsAmountText extends StatelessWidget {
  final double amount;
  final double fontSize;
  const StatisticsAmountText({
    super.key,
    required this.amount,
    this.fontSize = 40,
  });
  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(
      statisticsMoney(amount),
      style: financeTextStyle(fontSize, weight: FontWeight.w800),
    ),
  );
}

class StatisticsLoadError extends StatelessWidget {
  final VoidCallback onRetry;
  const StatisticsLoadError({super.key, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 40,
            color: FinanceColors.muted,
          ),
          const SizedBox(height: 12),
          Text(
            'Could not load statistics. Check your connection or choose another space.',
            textAlign: TextAlign.center,
            style: financeTextStyle(14),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, color: statisticsGreen),
            label: Text(
              'Retry',
              style: financeTextStyle(
                13,
                weight: FontWeight.w700,
                color: statisticsGreen,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
