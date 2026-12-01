import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/finance_widgets.dart';
import '../../../../constants/statistics_strings.dart';
import '../../../model/model_statistics.dart';
import 'statistics_presentation.dart';

String statisticsChangeHeadline(
  StatisticsComparison comparison, {
  required bool inProgress,
}) {
  if (comparison.difference.abs() < .005) {
    return 'No change${inProgress ? ' so far' : ''}';
  }
  if (comparison.percentage == null) return 'No previous amount';
  return '${statisticsPercentage(comparison.percentage!)} ${comparison.difference > 0 ? 'higher' : 'less'}${inProgress ? ' so far' : ''}';
}

class StatisticsDifference extends StatelessWidget {
  final StatisticsComparison comparison;
  final bool inProgress;
  const StatisticsDifference({
    super.key,
    required this.comparison,
    required this.inProgress,
  });
  @override
  Widget build(BuildContext context) => Text(
    statisticsChangeHeadline(comparison, inProgress: inProgress),
    style: financeTextStyle(15, weight: FontWeight.w800),
  );
}

class StatisticsSummary extends StatelessWidget {
  final StatisticsFilter filter;
  final StatisticsSnapshot snapshot;
  final StatisticsComparison? comparison;
  final DateTime today;
  final VoidCallback onCompare;
  const StatisticsSummary({
    super.key,
    required this.filter,
    required this.snapshot,
    required this.comparison,
    required this.today,
    required this.onCompare,
  });
  @override
  Widget build(BuildContext context) {
    final monthly = filter.period == StatisticsPeriod.month;
    final inProgress =
        monthly && filter.month == StatisticsMonth.fromDate(today);
    String monthDayRange(StatisticsMonth month) =>
        '1–${month == StatisticsMonth.fromDate(today) ? today.day : DateTime(month.year, month.month + 1, 0).day} ${DateFormat('MMM').format(month.start)}';
    final range = monthly
        ? monthDayRange(filter.month)
        : statisticsPeriodLabel(filter);
    final change = comparison;
    final favorable =
        change == null ||
        change.difference == 0 ||
        (filter.type == StatisticsType.expense
            ? change.difference < 0
            : change.difference > 0);
    return FinanceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              Text(
                filter.type == StatisticsType.expense
                    ? StatisticsStrings.totalSpent
                    : StatisticsStrings.totalReceived,
                style: financeTextStyle(
                  13,
                  weight: FontWeight.w600,
                  color: FinanceColors.muted,
                ),
              ),
              FinanceBadge(
                label: range,
                icon: Icons.calendar_today_outlined,
                color: FinanceColors.muted,
                background: const Color(0xFFF4F7F5),
              ),
            ],
          ),
          const SizedBox(height: 5),
          StatisticsAmountText(amount: snapshot.total),
          if (monthly && change != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 9,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FinanceBadge(
                  label: statisticsChangeHeadline(
                    change,
                    inProgress: inProgress,
                  ),
                  icon: change.difference == 0
                      ? Icons.horizontal_rule_rounded
                      : change.difference < 0
                      ? Icons.south_east_rounded
                      : Icons.north_east_rounded,
                  color: favorable ? statisticsGreen : FinanceColors.increase,
                  background: favorable
                      ? FinanceColors.pale
                      : const Color(0xFFFFF0EA),
                ),
                Text(
                  change.difference.abs() < .005
                      ? 'Same amount'
                      : '${statisticsMoney(change.difference.abs())} ${change.difference > 0 ? 'higher' : 'lower'}',
                  style: financeTextStyle(12, color: FinanceColors.muted),
                ),
              ],
            ),
            const SizedBox(height: 15),
            FinanceValueRow(
              label:
                  '${DateFormat(change.baselineMonth.year == filter.month.year ? 'MMMM' : 'MMM yyyy').format(change.baselineMonth.start)} total',
              value: statisticsMoney(change.baseline.total),
            ),
            const SizedBox(height: 5),
            Text(
              '${monthDayRange(filter.month)} vs ${monthDayRange(change.baselineMonth)}${inProgress ? ' · ${DateFormat('MMMM').format(filter.month.start)} in progress' : ''}',
              style: financeTextStyle(11, color: FinanceColors.muted),
            ),
          ],
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: onCompare,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              foregroundColor: statisticsGreen,
              minimumSize: const Size(0, 44),
              side: const BorderSide(color: Color(0xFFCCE3D4)),
              backgroundColor: const Color(0xFFF8FCF9),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      StatisticsStrings.compare,
                      style: financeTextStyle(
                        13,
                        weight: FontWeight.w700,
                        color: statisticsGreen,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
