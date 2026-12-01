import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/category_icon.dart';

void main() {
  testWidgets('Bundled category images load at the requested size', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RepaintBoundary(
            key: key,
            child: ColoredBox(
              color: Colors.white,
              child: Wrap(
                children: [
                  for (final id in CategoryIcon.assets.keys)
                    SizedBox(
                      width: 130,
                      height: 100,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CategoryIcon(
                            categoryId: id,
                            fallback: Icons.category,
                            size: 42,
                          ),
                          const SizedBox(height: 6),
                          Text(id),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      for (final asset in CategoryIcon.assets.values) {
        await precacheImage(
          AssetImage(asset),
          tester.element(find.byType(Wrap)),
        );
      }
    });
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(Image), findsNWidgets(CategoryIcon.assets.length));
    expect(find.byType(Icon), findsNothing);
    expect(tester.getSize(find.byType(Image).first), const Size(42, 42));
    // A preview is written only when explicitly requested during local QA.
    if (Platform.environment['CATEGORY_ICON_PREVIEW'] == '1') {
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          '.dart_tool/category_icons_preview.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
  });

  testWidgets('Custom categories keep their saved Material icon', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CategoryIcon(
          categoryId: 'custom',
          fallback: Icons.pets,
          color: Colors.pink,
        ),
      ),
    );
    expect(find.byIcon(Icons.pets), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}
