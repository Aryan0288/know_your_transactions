import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../model/model_expense_form.dart';
import '../../../service/expense_form_calculator.dart';
import '../../../view_model/view_model_add_expenses.dart';
import 'expense_motion_header.dart';
import 'expense_header_geometry.dart';

class ExpenseHeaderScrollView extends ConsumerWidget {
  final ExpenseFormArguments arguments;
  final String title;
  final ScrollController scroll;
  final TextEditingController amount;
  final FocusNode focus;
  final VoidCallback onBack;
  final Widget body;
  const ExpenseHeaderScrollView({
    super.key,
    required this.arguments,
    required this.title,
    required this.scroll,
    required this.amount,
    required this.focus,
    required this.onBack,
    required this.body,
  });

  Future<void> _edit(BuildContext context) async {
    if (!scroll.hasClients || !context.mounted) return;
    FocusManager.instance.primaryFocus?.unfocus();
    await scroll.animateTo(
      0,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 320),
      curve: Curves.easeInOutCubic,
    );
    if (context.mounted && scroll.hasClients && scroll.offset.abs() < .5) {
      focus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(
      expenseFormProvider(arguments).select(
        (s) => (
          expense: s.isExpense,
          wages: s.wages,
          busy: s.busy,
          error: s.showErrors ? expenseAmountError(s.amount) : null,
        ),
      ),
    );
    final type = state.wages
        ? 'Wages'
        : state.expense
        ? 'You Paid'
        : 'You Received';
    final geometry = ExpenseHeaderGeometry(context, type, state.error);
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomScrollView(
          key: const ValueKey('expense-header-scroll'),
          controller: scroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: ExpenseMotionHeader(
                geometry: geometry,
                title: title,
                type: type,
                label: state.wages
                    ? 'Wages payment'
                    : state.expense
                    ? 'Amount paid'
                    : 'Amount received',
                amount: amount,
                focus: focus,
                error: state.error,
                enabled: !state.busy,
                onEdit: () => _edit(context),
                onAmount: ref
                    .read(expenseFormProvider(arguments).notifier)
                    .amount,
              ),
            ),
            SliverToBoxAdapter(child: body),
            // Short forms still need enough scroll room to collapse the header fully.
            SliverLayoutBuilder(
              builder: (context, constraints) => SliverToBoxAdapter(
                child: SizedBox(
                  height: math.max(
                    0,
                    constraints.viewportMainAxisExtent +
                        geometry.maxExtent -
                        geometry.minExtent -
                        constraints.precedingScrollExtent,
                  ),
                ),
              ),
            ),
          ],
        ),
        // Fixed navigation lives outside the sliver's moving clip/paint surface.
        Positioned(
          left: 4,
          top: geometry.top + (geometry.toolbar - 48) / 2,
          child: RepaintBoundary(
            child: Material(
              type: MaterialType.transparency,
              child: Tooltip(
                message: 'Back',
                excludeFromSemantics: true,
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: TextButton(
                    onPressed: onBack,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      foregroundColor: Colors.white,
                      shape: const CircleBorder(),
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 24,
                      semanticLabel: 'Back',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
