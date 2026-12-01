import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CategoryPressFeedback extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const CategoryPressFeedback({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
  });

  @override
  State<CategoryPressFeedback> createState() => _CategoryPressFeedbackState();
}

class _CategoryPressFeedbackState extends State<CategoryPressFeedback> {
  bool pressed = false;

  void setPressed(bool value) {
    if (pressed != value) setState(() => pressed = value);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => setPressed(true),
    onPointerUp: (_) => setPressed(false),
    onPointerCancel: (_) => setPressed(false),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapCancel: () => setPressed(false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              setPressed(false);
              HapticFeedback.lightImpact();
              widget.onLongPress!();
            },
      child: AnimatedScale(
        scale: pressed ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: pressed ? 0.75 : 1,
          duration: const Duration(milliseconds: 120),
          child: widget.child,
        ),
      ),
    ),
  );
}
