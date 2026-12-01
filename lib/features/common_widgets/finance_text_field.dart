import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common_widgets.dart';
import 'finance_widgets.dart';

/// Unframed input for finance cards; the surrounding shared card owns the surface.
class FinanceTextField extends StatelessWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? initialValue;
  final String hint;
  final String? label;
  final String? error;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextStyle? style;
  final TextStyle? hintStyle;
  final TextAlign textAlign;
  final int minLines;
  final int maxLines;
  final int? maxLength;
  final String? prefix;
  final bool isDense;
  final EdgeInsetsGeometry padding;

  const FinanceTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.initialValue,
    required this.hint,
    required this.onChanged,
    this.label,
    this.error,
    this.enabled = true,
    this.keyboardType,
    this.inputFormatters,
    this.style,
    this.hintStyle,
    this.textAlign = TextAlign.start,
    this.minLines = 1,
    this.maxLines = 1,
    this.maxLength,
    this.prefix,
    this.isDense = true,
    this.padding = const EdgeInsets.only(top: 12),
  });

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    focusNode: focusNode,
    initialValue: controller == null ? initialValue : null,
    enabled: enabled,
    onChanged: onChanged,
    keyboardType: keyboardType,
    inputFormatters: inputFormatters,
    style: style ?? financeTextStyle(13),
    textAlign: textAlign,
    minLines: minLines,
    maxLines: maxLines,
    maxLength: maxLength,
    cursorColor: style?.color ?? FinanceColors.green,
    decoration: InputDecoration(
      hintText: hint,
      labelText: label,
      errorText: error,
      hintStyle: hintStyle ?? financeTextStyle(13, color: FinanceColors.muted),
      prefixText: prefix,
      counterText: '',
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      contentPadding: padding,
      isDense: isDense,
    ),
  );
}

class FinanceMessage extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final bool error;
  const FinanceMessage(
    this.message, {
    super.key,
    this.onRetry,
    this.error = true,
  });
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(
            error ? Icons.info_outline_rounded : Icons.lock_outline_rounded,
            size: 17,
            color: error ? FinanceColors.expense : FinanceColors.muted,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: financeTextStyle(
              12,
              color: error ? FinanceColors.expense : FinanceColors.muted,
            ),
          ),
        ),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}
