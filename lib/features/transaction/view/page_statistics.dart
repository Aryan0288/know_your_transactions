import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../common_widgets/common_widgets.dart';
import '../../common_widgets/finance_widgets.dart';
import '../../constants/statistics_strings.dart';
import '../model/model_statistics.dart';
import '../view_model/view_model_statistics.dart';
import '../view_model/view_model_transaction.dart';
import 'page_statistics_comparison.dart';
import 'widgets/statistics/statistics_chart.dart';
import 'widgets/statistics/statistics_filter_sheet.dart';
import 'widgets/statistics/statistics_presentation.dart';
import 'widgets/statistics/statistics_summary.dart';
import 'widgets/statistics/statistics_sort_popup.dart';
import 'widgets/statistics/statistics_transaction_tile.dart';

class StatisticsPage extends ConsumerStatefulWidget {
  const StatisticsPage({super.key});
  @override
  ConsumerState<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends ConsumerState<StatisticsPage> {
  late final AppLifecycleListener lifecycle;
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(statisticsTodayProvider),
    );
  }

  @override
  void dispose() {
    lifecycle.dispose();
    super.dispose();
  }

  void compare() {
    HapticFeedback.selectionClick();
    final filter = ref.read(statisticsFilterProvider);
    final target =
        filter.period == StatisticsPeriod.custom && filter.range != null
        ? StatisticsMonth.fromDate(filter.range!.end)
        : filter.month;
    ref.read(statisticsComparisonMonthsProvider.notifier).start(target);
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const StatisticsComparisonPage()),
    );
  }

  @override
  Widget build(BuildContext context) => StatisticsScaffold(
    title: StatisticsStrings.title,
    onBack: () => ref.read(bottomNavIndexProvider.notifier).state = 0,
    onFilters: () => showStatisticsFilters(context, ref),
    body: _StatisticsOverview(onCompare: compare),
  );
}

class _StatisticsOverview extends ConsumerWidget {
  final VoidCallback onCompare;
  const _StatisticsOverview({required this.onCompare});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(statisticsSnapshotProvider),
        filter = ref.watch(statisticsFilterProvider);
    final today = ref.watch(statisticsTodayProvider);
    final comparison = filter.period == StatisticsPeriod.month
        ? ref.watch(statisticsMonthlyComparisonProvider).asData?.value
        : null;
    return snapshot.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => StatisticsLoadError(
        onRetry: ref.read(statisticsFilterProvider.notifier).retry,
      ),
      data: (data) => CustomScrollView(
        key: const PageStorageKey('statistics-scroll'),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const StatisticsContextLine(),
                  const SizedBox(height: 16),
                  StatisticsSummary(
                    filter: filter,
                    snapshot: data,
                    comparison: comparison,
                    today: today,
                    onCompare: onCompare,
                  ),
                  const SizedBox(height: 20),
                  StatisticsChart(snapshot: data, type: filter.type),
                  const SizedBox(height: 23),
                ],
              ),
            ),
          ),
          const _StatisticsTransactionSlivers(),
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }
}

class _StatisticsTransactionSlivers extends ConsumerWidget {
  const _StatisticsTransactionSlivers();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactions = ref.watch(statisticsSortedTransactionsProvider);
    final names = ref.watch(statisticsSpaceNamesProvider);
    final period = ref.watch(
      statisticsFilterProvider.select((filter) => filter.period),
    );
    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
          sliver: SliverToBoxAdapter(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 8,
              spacing: 12,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      StatisticsStrings.transactions,
                      style: financeTextStyle(17, weight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${transactions.length} ${transactions.length == 1 ? 'transaction' : 'transactions'}',
                      style: financeTextStyle(11.5, color: FinanceColors.muted),
                    ),
                  ],
                ),
                const StatisticsSortPopup(),
              ],
            ),
          ),
        ),
        if (transactions.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'No transactions in this selection',
                textAlign: TextAlign.center,
                style: financeTextStyle(13, color: FinanceColors.muted),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList.separated(
              itemCount: transactions.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, index) {
                final transaction = transactions[index];
                return StatisticsTransactionTile(
                  key: ValueKey(
                    '${transaction.groupId ?? 'personal'}/${transaction.id}',
                  ),
                  transaction: transaction,
                  showYear: period != StatisticsPeriod.month,
                  spaceName: transaction.isShared && transaction.groupId != null
                      ? names[transaction.groupId] ?? 'Group'
                      : 'Personal',
                );
              },
            ),
          ),
      ],
    );
  }
}
