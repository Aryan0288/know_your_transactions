import 'package:flutter/material.dart';

import '../../../common_widgets/common_widgets_png.dart';

const navigationIconSize = 24.0;

Widget buildHomeNavigationIcon(bool selected, Color color) =>
    HomeNavigationIcon(
      key: ValueKey(selected),
      selected: selected,
      color: color,
    );

/// The supplied outline and its filled silhouette share the same artwork bounds.
class HomeNavigationIcon extends StatelessWidget {
  final bool selected;
  final Color color;

  const HomeNavigationIcon({
    super.key,
    required this.selected,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: navigationIconSize,
    child: Padding(
      // Material glyphs have internal spacing; match their visible size as well.
      padding: const EdgeInsets.all(4),
      child: selected
          ? CustomPaint(painter: _FilledHomePainter(color))
          : Image.asset(
              PngImages.homeNavigation,
              color: color,
              colorBlendMode: BlendMode.srcIn,
              excludeFromSemantics: true,
            ),
    ),
  );
}

class _FilledHomePainter extends CustomPainter {
  final Color color;
  const _FilledHomePainter(this.color);

  // Exterior contour of nav_home.png, including its open doorway. Source artwork
  // stays untouched; using the same silhouette prevents a shape change on tap.
  static final _silhouette = Path()
    ..moveTo(245, 0)
    ..lineTo(269, 0)
    ..lineTo(287, 9)
    ..lineTo(503, 225)
    ..lineTo(503, 227)
    ..lineTo(505, 228)
    ..lineTo(505, 230)
    ..lineTo(507, 231)
    ..lineTo(510, 237)
    ..lineTo(511, 244)
    ..lineTo(512, 244)
    ..lineTo(512, 266)
    ..lineTo(511, 266)
    ..lineTo(510, 273)
    ..lineTo(507, 279)
    ..lineTo(505, 280)
    ..lineTo(505, 282)
    ..lineTo(503, 283)
    ..lineTo(503, 285)
    ..lineTo(492, 295)
    ..lineTo(484, 299)
    ..lineTo(473, 301)
    ..lineTo(473, 302)
    ..lineTo(458, 302)
    ..lineTo(458, 464)
    ..lineTo(457, 464)
    ..lineTo(457, 469)
    ..lineTo(454, 475)
    ..lineTo(454, 478)
    ..lineTo(451, 484)
    ..lineTo(449, 485)
    ..lineTo(449, 487)
    ..lineTo(447, 488)
    ..lineTo(447, 490)
    ..lineTo(437, 500)
    ..lineTo(435, 500)
    ..lineTo(434, 502)
    ..lineTo(432, 502)
    ..lineTo(431, 504)
    ..lineTo(425, 507)
    ..lineTo(419, 508)
    ..lineTo(416, 510)
    ..lineTo(410, 510)
    ..lineTo(410, 511)
    ..lineTo(318, 511)
    ..lineTo(318, 510)
    ..lineTo(313, 509)
    ..lineTo(308, 504)
    ..lineTo(307, 499)
    ..lineTo(306, 499)
    ..lineTo(306, 370)
    ..lineTo(305, 370)
    ..lineTo(305, 366)
    ..lineTo(298, 356)
    ..lineTo(296, 356)
    ..lineTo(295, 354)
    ..lineTo(289, 351)
    ..lineTo(268, 350)
    ..lineTo(225, 351)
    ..lineTo(219, 354)
    ..lineTo(218, 356)
    ..lineTo(216, 356)
    ..lineTo(209, 366)
    ..lineTo(209, 369)
    ..lineTo(208, 369)
    ..lineTo(208, 498)
    ..lineTo(207, 498)
    ..lineTo(206, 504)
    ..lineTo(201, 509)
    ..lineTo(196, 510)
    ..lineTo(196, 511)
    ..lineTo(104, 511)
    ..lineTo(104, 510)
    ..lineTo(98, 510)
    ..lineTo(92, 507)
    ..lineTo(89, 507)
    ..lineTo(83, 504)
    ..lineTo(82, 502)
    ..lineTo(80, 502)
    ..lineTo(79, 500)
    ..lineTo(77, 500)
    ..lineTo(67, 490)
    ..lineTo(65, 485)
    ..lineTo(63, 484)
    ..lineTo(60, 478)
    ..lineTo(60, 475)
    ..lineTo(58, 473)
    ..lineTo(58, 469)
    ..lineTo(57, 469)
    ..lineTo(57, 464)
    ..lineTo(56, 464)
    ..lineTo(56, 302)
    ..lineTo(36, 301)
    ..lineTo(36, 300)
    ..lineTo(30, 299)
    ..lineTo(22, 295)
    ..lineTo(8, 281)
    ..lineTo(4, 273)
    ..lineTo(2, 262)
    ..lineTo(1, 262)
    ..lineTo(2, 243)
    ..lineTo(11, 225)
    ..lineTo(227, 9)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 512, size.height / 512);
    canvas.drawPath(_silhouette, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FilledHomePainter oldDelegate) =>
      color != oldDelegate.color;
}
