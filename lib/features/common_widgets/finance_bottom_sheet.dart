import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'common_widgets.dart';
import 'finance_widgets.dart';

Future<T?> showFinanceBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final reducedMotion = MediaQuery.disableAnimationsOf(context);
  final navigator = Navigator.of(context);
  return navigator.push<T>(
    _FinanceBottomSheetRoute<T>(
      capturedThemes: InheritedTheme.capture(
        from: context,
        to: navigator.context,
      ),
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 430),
      modalBarrierColor: FinanceColors.ink.withValues(alpha: .32),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      clipBehavior: Clip.antiAlias,
      sheetAnimationStyle: AnimationStyle(
        curve: Curves.easeInOutCubic,
        reverseCurve: Curves.easeInOutCubic,
        duration: reducedMotion
            ? Duration.zero
            : const Duration(milliseconds: 320),
        reverseDuration: reducedMotion
            ? Duration.zero
            : const Duration(milliseconds: 220),
      ),
      builder: (sheetContext) {
        final content = Theme(
          data: financeTheme(Theme.of(context)),
          child: builder(sheetContext),
        );
        if (reducedMotion) return content;
        // The native Material surface stays opaque while its content fades.
        return FadeTransition(
          key: const ValueKey('finance-bottom-sheet-content-fade'),
          opacity: ModalRoute.of(sheetContext)!.animation!.drive(
            CurveTween(
              curve: const Interval(0, .75, curve: Curves.easeOutCubic),
            ),
          ),
          child: content,
        );
      },
    ),
  );
}

/// Native drag/focus/dismissal, with barrier easing matching the sheet's slide.
class _FinanceBottomSheetRoute<T> extends ModalBottomSheetRoute<T> {
  _FinanceBottomSheetRoute({
    required super.builder,
    required super.capturedThemes,
    required super.barrierLabel,
    required super.isScrollControlled,
    super.useSafeArea,
    super.backgroundColor,
    super.showDragHandle,
    super.constraints,
    super.modalBarrierColor,
    super.shape,
    super.clipBehavior,
    super.sheetAnimationStyle,
  });

  @override
  Curve get barrierCurve => Curves.easeInOutCubic;
}

class FinanceBottomSheet extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? footer;
  final double fraction;
  final double? maxHeight;
  const FinanceBottomSheet({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.footer,
    this.fraction = .86,
    this.maxHeight,
  });
  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final available =
        media.size.height - media.viewInsets.bottom - media.padding.top - 40;
    return AnimatedPadding(
      duration: media.disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: AnimatedContainer(
        duration: media.disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        height: math
            .min(
              math.min(
                media.size.height * fraction,
                maxHeight ?? double.infinity,
              ),
              available,
            )
            .clamp(240.0, double.infinity),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 8, 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: financeTextStyle(21, weight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: financeTextStyle(
                            12,
                            color: FinanceColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close $title',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 21,
                      color: FinanceColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: child),
            if (footer != null)
              DecoratedBox(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: FinanceColors.line)),
                ),
                child: SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                  child: footer!,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
