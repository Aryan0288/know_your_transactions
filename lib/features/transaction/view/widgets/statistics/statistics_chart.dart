import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/finance_widgets.dart';
import '../../../../constants/statistics_strings.dart';
import '../../../model/model_statistics.dart';
import '../../../view_model/view_model_statistics.dart';
import 'statistics_presentation.dart';

const _colors = {
  'food': Color(0xFF3E7C78),
  'groceries': Color(0xFF66BB6A),
  'shopping': Color(0xFFFFA726),
  'transport': Color(0xFF5C6BC0),
  'health': Color(0xFFEC407A),
  'electronics': Color(0xFFAB47BC),
};
const _palette = [
  Color(0xFF3E7C78),
  Color(0xFFFFA726),
  Color(0xFF66BB6A),
  Color(0xFFAB47BC),
  Color(0xFFEC407A),
  Color(0xFF26C6DA),
  Color(0xFF5C6BC0),
];
Color statisticsCategoryColor(StatisticsCategoryKey key) {
  if (key.scope == null && _colors.containsKey(key.id)) return _colors[key.id]!;
  var hash = 0;
  for (final unit in key.stableId.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return _palette[hash % _palette.length];
}

class StatisticsChart extends ConsumerWidget {
  final StatisticsSnapshot snapshot;
  final StatisticsType type;
  const StatisticsChart({
    super.key,
    required this.snapshot,
    required this.type,
  });
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(statisticsSelectedCategoryProvider);
    final rotation = ref.watch(statisticsRotationProvider);
    final filter = ref.watch(statisticsFilterProvider);
    final names = ref.watch(statisticsSpaceNamesProvider);
    final categories = snapshot.categories.where((c) => c.amount > 0).toList();
    final order = _colors.keys.toList();
    int priority(StatisticsCategoryTotal c) {
      final index = order.indexOf(c.key.id);
      return index < 0 ? order.length : index;
    }

    categories.sort((a, b) {
      final rank = priority(a).compareTo(priority(b));
      return rank != 0 ? rank : a.key.stableId.compareTo(b.key.stableId);
    });
    final nameCounts = <String, int>{};
    for (final c in categories) {
      nameCounts.update(c.name, (count) => count + 1, ifAbsent: () => 1);
    }
    String name(StatisticsCategoryTotal c) => (nameCounts[c.name] ?? 0) > 1
        ? '${c.name} · ${c.key.scope == null ? 'Personal' : names[c.key.scope] ?? 'Group'}'
        : c.name;
    void select(StatisticsCategoryKey key) {
      HapticFeedback.selectionClick();
      ref.read(statisticsSelectionProvider.notifier).toggle(key);
    }

    final total = snapshot.total;
    return FinanceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  type == StatisticsType.expense
                      ? StatisticsStrings.breakdown
                      : StatisticsStrings.incomeBreakdown,
                  style: financeTextStyle(16, weight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.donut_large_rounded,
                size: 19,
                color: statisticsGreen,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Tap a slice to explore your ${type == StatisticsType.expense ? 'spending' : 'income'}',
            style: financeTextStyle(11.5, color: FinanceColors.muted),
          ),
          if (total <= 0 || categories.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 44),
              child: Text(
                'No transactions in this period',
                textAlign: TextAlign.center,
                style: financeTextStyle(13, color: FinanceColors.muted),
              ),
            )
          else ...[
            const SizedBox(height: 15),
            LayoutBuilder(
              builder: (context, constraints) {
                final diameter = math.min(constraints.maxWidth, 268.0),
                    scale = diameter / 268;
                final centerRadius = 65 * scale;
                return Center(
                  child: SizedBox.square(
                    dimension: diameter,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Semantics(
                          label:
                              'Category breakdown. Select a category for its amount and percentage.',
                          child: PieChart(
                            PieChartData(
                              centerSpaceRadius: centerRadius,
                              sectionsSpace: categories.length > 1 ? 4 : 0,
                              startDegreeOffset: 225 + rotation,
                              pieTouchData: PieTouchData(
                                touchCallback: (event, response) {
                                  if (event is FlPanUpdateEvent) {
                                    ref
                                        .read(
                                          statisticsRotationProvider.notifier,
                                        )
                                        .rotate(event.details.delta.dx);
                                  }
                                  if (event is! FlTapUpEvent) return;
                                  final index =
                                      response
                                          ?.touchedSection
                                          ?.touchedSectionIndex ??
                                      -1;
                                  if (index >= 0 && index < categories.length) {
                                    select(categories[index].key);
                                  }
                                },
                              ),
                              sections: categories.map((c) {
                                final percent = c.amount / total * 100;
                                return PieChartSectionData(
                                  value: c.amount,
                                  color: statisticsCategoryColor(c.key),
                                  radius:
                                      (selected?.key == c.key ? 67 : 59) *
                                      scale,
                                  showTitle:
                                      percent >= 8 &&
                                      MediaQuery.textScalerOf(
                                            context,
                                          ).scale(11) <=
                                          16.5,
                                  title: statisticsPercentage(percent),
                                  titleStyle: financeTextStyle(
                                    11,
                                    weight: FontWeight.w800,
                                    color: c.key.id == 'shopping'
                                        ? const Color(0xFF5F3B00)
                                        : Colors.white,
                                  ),
                                );
                              }).toList(),
                            ),
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 200),
                          ),
                        ),
                        SizedBox(
                          width: centerRadius * 2 - 8,
                          height: centerRadius * 2 - 8,
                          child: TextButton(
                            key: const ValueKey('statistics-chart-centre'),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              ref
                                  .read(statisticsSelectionProvider.notifier)
                                  .clear();
                            },
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              shape: const CircleBorder(),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  selected == null
                                      ? (type == StatisticsType.expense
                                            ? 'Total expense'
                                            : 'Total income')
                                      : 'Selected',
                                  style: financeTextStyle(
                                    11.5,
                                    color: FinanceColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    statisticsMoney(selected?.amount ?? total),
                                    style: financeTextStyle(
                                      23,
                                      weight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                if (MediaQuery.textScalerOf(
                                      context,
                                    ).scale(11) <=
                                    14.3)
                                  Text(
                                    selected == null
                                        ? (filter.period ==
                                                  StatisticsPeriod.month
                                              ? statisticsMonthLabel(
                                                  filter.month,
                                                )
                                              : 'Selected period')
                                        : '${statisticsPercentage(selected.amount / total * 100)} · ${StatisticsStrings.tapReset}',
                                    textAlign: TextAlign.center,
                                    style: financeTextStyle(
                                      10.5,
                                      color: selected == null
                                          ? FinanceColors.muted
                                          : statisticsGreen,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            if (selected != null) ...[
              const SizedBox(height: 5),
              Text(
                name(selected),
                textAlign: TextAlign.center,
                style: financeTextStyle(
                  13,
                  weight: FontWeight.w700,
                  color: statisticsGreen,
                ),
              ),
            ],
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) => Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 4,
                children: categories
                    .map(
                      (c) => Tooltip(
                        message:
                            '${name(c)} · ${statisticsMoney(c.amount)} · ${statisticsPercentage(c.amount / total * 100)}',
                        child: TextButton(
                          key: ValueKey(c.key),
                          onPressed: () => select(c.key),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(44, 30),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 5,
                            ),
                            backgroundColor: selected?.key == c.key
                                ? FinanceColors.pale
                                : null,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Semantics(
                            selected: selected?.key == c.key,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: statisticsCategoryColor(c.key),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: math.max(
                                      1,
                                      math.min(190, constraints.maxWidth - 42),
                                    ),
                                  ),
                                  child: Text(
                                    name(c),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: financeTextStyle(
                                      11,
                                      weight: FontWeight.w600,
                                      color: selected?.key == c.key
                                          ? statisticsGreen
                                          : FinanceColors.muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
