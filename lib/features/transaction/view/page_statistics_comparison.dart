import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../common_widgets/common_widgets.dart';
import '../../common_widgets/finance_widgets.dart';
import '../../constants/statistics_strings.dart';
import '../view_model/statistics_comparison_presentation.dart';
import '../view_model/view_model_statistics.dart';
import 'widgets/statistics/statistics_comparison_category.dart';
import 'widgets/statistics/statistics_comparison_summary.dart';
import 'widgets/statistics/statistics_filter_sheet.dart';
import 'widgets/statistics/statistics_month_picker.dart';
import 'widgets/statistics/statistics_presentation.dart';

class StatisticsComparisonPage extends ConsumerWidget {
  const StatisticsComparisonPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => StatisticsScaffold(
    title: StatisticsStrings.compare,
    onBack: () => Navigator.pop(context),
    onFilters: () => showStatisticsFilters(context, ref, comparisonMode: true),
    body: const _ComparisonBody(),
  );
}

class _ComparisonBody extends ConsumerWidget {
  const _ComparisonBody();

  Future<void> pick(BuildContext context, WidgetRef ref, bool baseline) async {
    HapticFeedback.selectionClick();
    final months = ref.read(statisticsComparisonMonthsProvider);
    final month = await showStatisticsMonthPicker(
      context,
      initial: baseline ? months.baseline : months.target,
      today: ref.read(statisticsTodayProvider),
    );
    if (month == null || !context.mounted) return;
    final controller = ref.read(statisticsComparisonMonthsProvider.notifier);
    baseline ? controller.baseline(month) : controller.target(month);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final comparison = ref.watch(statisticsComparisonPresentationProvider);
    return CustomScrollView(
      key: const PageStorageKey('statistics-comparison-scroll'),
      slivers: [
        const SliverPadding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 18),
          sliver: SliverToBoxAdapter(
            child: StatisticsContextLine(showPeriod: false),
          ),
        ),
        ...comparison.when(
          loading: () => [
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
          ],
          error: (_, _) => [
            SliverToBoxAdapter(
              child: StatisticsLoadError(
                onRetry: ref.read(statisticsFilterProvider.notifier).retry,
              ),
            ),
          ],
          data: (data) => [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    StatisticsComparisonSummary(
                      presentation: data,
                      onPickBaseline: () => pick(context, ref, true),
                      onPickTarget: () => pick(context, ref, false),
                      onSwap: () {
                        HapticFeedback.selectionClick();
                        ref
                            .read(statisticsComparisonMonthsProvider.notifier)
                            .swap();
                      },
                    ),
                    if (data.inProgressNote case final note?) ...[
                      const SizedBox(height: 13),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 15,
                            color: FinanceColors.muted,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              note,
                              style: financeTextStyle(
                                11.5,
                                color: FinanceColors.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 26),
                    Text(
                      StatisticsStrings.whatChanged,
                      style: financeTextStyle(18, weight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Category differences · Largest change first',
                      style: financeTextStyle(11.5, color: FinanceColors.muted),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            if (data.categories.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No transactions in either month',
                    textAlign: TextAlign.center,
                    style: financeTextStyle(13, color: FinanceColors.muted),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList.separated(
                  itemCount: data.categories.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, index) => StatisticsComparisonCategory(
                    key: ValueKey(data.categories[index].key),
                    category: data.categories[index],
                    baseline: data.baseline,
                    target: data.target,
                  ),
                ),
              ),
          ],
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }
}
