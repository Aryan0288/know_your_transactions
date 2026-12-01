import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/home_navigation_icon.dart';

import 'helpers/finance_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFinanceFonts);

  Future<ui.Image> renderHome(
    WidgetTester tester,
    bool selected,
    Color color,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: const ValueKey('home-capture'),
            child: HomeNavigationIcon(selected: selected, color: color),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/png/nav_home.png'),
        tester.element(find.byType(HomeNavigationIcon)),
      ),
    );
    await tester.pumpAndSettle();
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('home-capture')),
    );
    return tester
        .runAsync(() => boundary.toImage(pixelRatio: 8))
        .then((image) => image!);
  }

  for (final brightness in Brightness.values) {
    testWidgets(
      'Same Home silhouette fills with $brightness theme color and keeps its doorway',
      (tester) async {
        final color = ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E8B57),
          brightness: brightness,
        ).primary;
        final outlineImage = await renderHome(tester, false, color);
        final outline = (await tester.runAsync(
          () => outlineImage.toByteData(format: ui.ImageByteFormat.rawRgba),
        ))!.buffer.asUint8List();
        final filledImage = await renderHome(tester, true, color);
        final filled = (await tester.runAsync(
          () => filledImage.toByteData(format: ui.ImageByteFormat.rawRgba),
        ))!.buffer.asUint8List();
        var outlinePixels = 0, filledPixels = 0, missedOutline = 0;
        for (var i = 3; i < outline.length; i += 4) {
          if (outline[i] > 127) {
            outlinePixels++;
            if (filled[i] < 100) missedOutline++;
          }
          if (filled[i] > 127) filledPixels++;
        }
        expect(
          missedOutline / outlinePixels,
          lessThan(.02),
          reason: 'The selected silhouette must cover the supplied outline.',
        );
        expect(
          filledPixels,
          greaterThan(outlinePixels * 2),
          reason:
              'Selection fills the house interior, rather than tinting its outline.',
        );
        final middle = ((12 * 8) * filledImage.width + 12 * 8) * 4;
        expect(outline[middle + 3], 0);
        expect(
          filled.sublist(middle, middle + 4),
          [
            color.r * 255,
            color.g * 255,
            color.b * 255,
            255,
          ].map((value) => value.round()),
        );
        final doorway = ((18 * 8) * filledImage.width + 12 * 8) * 4;
        expect(
          filled[doorway + 3],
          0,
          reason: 'The original doorway remains open.',
        );
        expect(
          tester.getSize(find.byType(HomeNavigationIcon)),
          const Size.square(navigationIconSize),
        );
        outlineImage.dispose();
        filledImage.dispose();
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Navigation icons share one frame in both states and themes', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: const ValueKey('navigation-review'),
            child: SizedBox(
              width: 320,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final brightness in Brightness.values)
                    for (final selected in [false, true])
                      Builder(
                        builder: (context) {
                          final scheme = ColorScheme.fromSeed(
                            seedColor: const Color(0xFF2E8B57),
                            brightness: brightness,
                          );
                          final color = selected
                              ? scheme.primary
                              : scheme.onSurfaceVariant;
                          return ColoredBox(
                            color: scheme.surface,
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  HomeNavigationIcon(
                                    selected: selected,
                                    color: color,
                                  ),
                                  Icon(
                                    selected
                                        ? Icons.bar_chart_rounded
                                        : Icons.bar_chart_outlined,
                                    size: navigationIconSize,
                                    color: color,
                                  ),
                                  Icon(
                                    selected
                                        ? Icons.group_rounded
                                        : Icons.group_outlined,
                                    size: navigationIconSize,
                                    color: color,
                                  ),
                                  Icon(
                                    selected
                                        ? Icons.person_rounded
                                        : Icons.person_outline_rounded,
                                    size: navigationIconSize,
                                    color: color,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/png/nav_home.png'),
        tester.element(find.byType(HomeNavigationIcon).first),
      ),
    );
    await tester.pumpAndSettle();
    for (final element in find.byType(HomeNavigationIcon).evaluate()) {
      expect(
        tester.getSize(find.byWidget(element.widget)),
        const Size.square(navigationIconSize),
      );
    }
    for (final icon in tester.widgetList<Icon>(find.byType(Icon))) {
      expect(icon.size, navigationIconSize);
    }
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('navigation-review')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '.dart_tool/navigation-icons-reviewed.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
    expect(tester.takeException(), isNull);
  });
}
