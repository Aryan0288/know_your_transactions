import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../common_widgets/common_widgets.dart';
import '../../../../common_widgets/finance_widgets.dart';
import 'expense_header_geometry.dart';
import 'expense_header_value.dart';

/// One pinned surface and one moving amount, driven directly by scrolling.
class ExpenseMotionHeader extends SliverPersistentHeaderDelegate {
  final ExpenseHeaderGeometry geometry;
  final String title;
  final String type;
  final String label;
  final String? error;
  final TextEditingController amount;
  final FocusNode focus;
  final bool enabled;
  final VoidCallback onEdit;
  final ValueChanged<String> onAmount;
  ExpenseMotionHeader({
    required this.geometry,
    required this.title,
    required this.type,
    required this.label,
    required this.amount,
    required this.focus,
    required this.enabled,
    required this.onEdit,
    required this.onAmount,
    this.error,
  });
  @override
  double get minExtent => geometry.minExtent;
  @override
  double get maxExtent => geometry.maxExtent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final progress = geometry.progress(shrinkOffset);
    final titleOpacity = 1 - (progress / .35).clamp(0.0, 1.0);
    final detailOpacity = ((progress - .6) / .4).clamp(0.0, 1.0);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(30 * (1 - progress)),
        ),
        child: Material(
          color: FinanceColors.green,
          child: LayoutBuilder(
            builder: (context, constraints) => AnimatedBuilder(
              animation: Listenable.merge([amount, focus]),
              builder: (context, child) => Stack(
                children: [
                  Positioned(
                    left: 56,
                    right: 56,
                    top: geometry.top,
                    height: geometry.toolbar,
                    child: ExcludeSemantics(
                      excluding: titleOpacity == 0,
                      child: Opacity(
                        opacity: titleOpacity,
                        child: Center(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: financeTextStyle(
                              19,
                              weight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 22,
                    right: 22,
                    top: geometry.minExtent + 14,
                    child: ExcludeSemantics(
                      excluding: progress > .4,
                      child: Opacity(
                        opacity: 1 - (progress / .4).clamp(0.0, 1.0),
                        child: Text(
                          label,
                          style: financeTextStyle(
                            12.5,
                            weight: FontWeight.w500,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fromRect(
                    rect: geometry.valueRect(constraints.maxWidth, progress),
                    child: ExpenseHeaderValue(
                      controller: amount,
                      focus: focus,
                      progress: progress,
                      enabled: enabled,
                      onEdit: onEdit,
                      onChanged: onAmount,
                    ),
                  ),
                  Positioned(
                    right: 16,
                    top: geometry.top,
                    height: geometry.toolbar,
                    width: geometry.typeWidth,
                    child: IgnorePointer(
                      ignoring: detailOpacity < 1 || !enabled,
                      child: ExcludeSemantics(
                        excluding: detailOpacity < 1,
                        child: Opacity(
                          opacity: detailOpacity,
                          child: InkWell(
                            onTap: enabled ? onEdit : null,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Flexible(
                                  child: Text(
                                    type,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: financeTextStyle(
                                      11,
                                      weight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.edit_outlined,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (error != null)
                    Positioned(
                      left: 22,
                      right: 22,
                      top: geometry.valueTop + geometry.amountHeight + 8,
                      child: Opacity(
                        opacity: 1 - progress,
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            error!,
                            maxLines: 2,
                            style: financeTextStyle(12, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant ExpenseMotionHeader oldDelegate) => true;
}
