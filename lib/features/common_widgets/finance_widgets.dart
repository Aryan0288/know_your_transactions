import 'package:flutter/material.dart';

import 'common_widgets.dart';

abstract final class FinanceColors {
  static const green = Color(0xFF2E8B57);
  static const deepGreen = Color(0xFF1A5C3A);
  static const background = Color(0xFFF0FAF4);
  static const ink = Color(0xFF1E2D2C);
  static const muted = Color(0xFF74837C);
  static const line = Color(0xFFE7EEE9);
  static const pale = Color(0xFFEAF5EE);
  static const expense = Color(0xFFEA3636);
  static const increase = Color(0xFFB35930);
}

class FinanceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  const FinanceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).colorScheme.surfaceContainer
          : Colors.white,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF173D25).withValues(alpha: .045),
          blurRadius: 20,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: child,
  );
}

class FinanceBadge extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color color;
  final Color background;
  const FinanceBadge({
    super.key,
    required this.label,
    this.icon,
    this.color = FinanceColors.green,
    this.background = FinanceColors.pale,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(9),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            label,
            style: financeTextStyle(
              11.5,
              weight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    ),
  );
}

class FinancePickerField extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onPressed;
  final bool showIcon;
  const FinancePickerField({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.onPressed,
    this.showIcon = true,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: financeTextStyle(12, weight: FontWeight.w700)),
      const SizedBox(height: 8),
      TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: FinanceColors.ink,
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? Theme.of(context).colorScheme.surfaceContainerHigh
              : const Color(0xFFF3F8F5),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: FinanceColors.line),
          ),
        ),
        child: Row(
          children: [
            if (showIcon) ...[
              Icon(icon, size: 17, color: FinanceColors.green),
              const SizedBox(width: 9),
            ],
            Expanded(
              child: Text(
                value,
                style: financeTextStyle(13, weight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: FinanceColors.green,
            ),
          ],
        ),
      ),
    ],
  );
}

class FinanceDropdownField<T> extends StatelessWidget {
  final String label;
  final T value;
  final IconData icon;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;
  const FinanceDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.items,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: financeTextStyle(12, weight: FontWeight.w700)),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F8F5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: FinanceColors.line),
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: FinanceColors.green),
            const SizedBox(width: 9),
            Expanded(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<T>(
                  value: value,
                  isExpanded: true,
                  dropdownColor: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  style: financeTextStyle(13, weight: FontWeight.w600),
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: FinanceColors.green,
                  ),
                  items: items.entries
                      .map(
                        (e) => DropdownMenuItem<T>(
                          value: e.key,
                          child: Text(
                            e.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (next) {
                    if (next != null) onChanged(next);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class FinanceValueRow extends StatelessWidget {
  final String label;
  final String value;
  const FinanceValueRow({super.key, required this.label, required this.value});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: financeTextStyle(11.5, color: FinanceColors.muted),
          ),
        ),
        const SizedBox(width: 10),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: constraints.maxWidth * .45),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              style: financeTextStyle(12.5, weight: FontWeight.w700),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Shared presentation; callers retain transaction loading and navigation.
class FinanceTransactionCard extends StatelessWidget {
  final String title;
  final String metadata;
  final String category;
  final String amount;
  final Color categoryColor;
  final Color amountColor;
  final Widget icon;
  final VoidCallback onTap;
  const FinanceTransactionCard({
    super.key,
    required this.title,
    required this.metadata,
    required this.category,
    required this.amount,
    required this.categoryColor,
    required this.amountColor,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => FinanceCard(
    radius: 19,
    padding: EdgeInsets.zero,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(19),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final largeText = MediaQuery.textScalerOf(context).scale(14) > 21;
              final details = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: financeTextStyle(13.5, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    metadata,
                    style: financeTextStyle(10.5, color: FinanceColors.muted),
                  ),
                ],
              );
              final trailing = Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: amountColor.withValues(alpha: .07),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        amount,
                        style: financeTextStyle(
                          12.5,
                          weight: FontWeight.w800,
                          color: amountColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: financeTextStyle(
                      10,
                      weight: FontWeight.w600,
                      color: categoryColor,
                    ),
                  ),
                ],
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: categoryColor.withValues(alpha: .10),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: icon,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: details),
                      if (!largeText) ...[
                        const SizedBox(width: 9),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: constraints.maxWidth * .34,
                          ),
                          child: trailing,
                        ),
                      ],
                    ],
                  ),
                  if (largeText) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        width: constraints.maxWidth * .7,
                        child: trailing,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}
