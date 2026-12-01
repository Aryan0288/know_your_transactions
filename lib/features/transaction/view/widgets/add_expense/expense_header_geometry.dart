import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import '../../../../common_widgets/common_widgets.dart';

/// Measures using the same typeface/scaler as the header; no device-size guesses.
class ExpenseHeaderGeometry {
  final double top;
  final double toolbar;
  final double labelHeight;
  final double amountHeight;
  final double compactHeight;
  final double typeWidth;
  final double errorHeight;
  ExpenseHeaderGeometry(BuildContext context, String type, String? error)
    : top = MediaQuery.paddingOf(context).top,
      toolbar = math.max(
        56,
        _size(context, '₹0.00', 22, FontWeight.w800).height + 12,
      ),
      labelHeight = _size(
        context,
        'Amount received',
        12.5,
        FontWeight.w500,
      ).height,
      amountHeight = _size(context, '₹0.00', 46, FontWeight.w800).height + 4,
      compactHeight = math.max(
        44,
        _size(context, '₹0.00', 22, FontWeight.w800).height + 4,
      ),
      typeWidth = _size(context, type, 11, FontWeight.w600).width + 28,
      errorHeight = error == null
          ? 0
          : _size(context, 'Amount error', 12, FontWeight.w400).height * 2 + 8;

  static Size _size(
    BuildContext context,
    String text,
    double size,
    FontWeight weight,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: financeTextStyle(size, weight: weight),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final result = painter.size;
    painter.dispose();
    return result;
  }

  double get minExtent => top + toolbar;
  double get valueTop => minExtent + 14 + labelHeight + 4;
  double get maxExtent => valueTop + amountHeight + 24 + errorHeight;
  double progress(double offset) =>
      (offset / (maxExtent - minExtent)).clamp(0.0, 1.0);
  Rect valueRect(double width, double progress) => Rect.fromLTWH(
    lerpDouble(22, 64, progress)!,
    lerpDouble(valueTop, top + (toolbar - compactHeight) / 2, progress)!,
    lerpDouble(width - 44, math.max(32, width - 80 - typeWidth), progress)!,
    lerpDouble(amountHeight, compactHeight, progress)!,
  );
}
