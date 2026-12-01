import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:know_your_expenses/features/transaction/view/widgets/category_press_feedback.dart';

void main() {
  testWidgets(
    'Press changes opacity and scale; release restores and selects once',
    (tester) async {
      int taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: CategoryPressFeedback(
              onTap: () => taps++,
              child: const SizedBox(width: 90, height: 104, child: Text('Gym')),
            ),
          ),
        ),
      );
      final touch = await tester.startGesture(
        tester.getCenter(find.text('Gym')),
      );
      await tester.pump();
      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
        0.97,
      );
      expect(
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
        0.75,
      );
      await touch.up();
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
      expect(
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
        1,
      );
    },
  );

  testWidgets(
    'Long press produces one light haptic and opens actions; fixed tile has no actions',
    (tester) async {
      int taps = 0, actions = 0;
      final haptics = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate')
            haptics.add(call.arguments);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: CategoryPressFeedback(
              onTap: () => taps++,
              onLongPress: () => actions++,
              child: const SizedBox(width: 90, height: 104, child: Text('Gym')),
            ),
          ),
        ),
      );
      await tester.longPress(find.text('Gym'));
      await tester.pumpAndSettle();
      expect(actions, 1);
      expect(taps, 0);
      expect(haptics, ['HapticFeedbackType.lightImpact']);
      expect(
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
        1,
      );
      haptics.clear();
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: CategoryPressFeedback(
              onTap: () {},
              child: const SizedBox(
                width: 90,
                height: 104,
                child: Text('Food'),
              ),
            ),
          ),
        ),
      );
      await tester.longPress(find.text('Food'));
      await tester.pumpAndSettle();
      expect(haptics, isEmpty);
      expect(actions, 1);
    },
  );

  testWidgets('Horizontal scrolling cancels the pressed appearance', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          height: 104,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              CategoryPressFeedback(
                onTap: () {},
                child: const SizedBox(width: 100, child: Text('Gym')),
              ),
              const SizedBox(width: 1400),
            ],
          ),
        ),
      ),
    );
    await tester.drag(find.text('Gym'), const Offset(-30, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
  });
}
