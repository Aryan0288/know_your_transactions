import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../common_widgets/finance_widgets.dart';
import '../../../model/model_transaction.dart';
import '../../dialog_transaction_detail.dart';
import '../category_icon.dart';
import 'statistics_presentation.dart';

class StatisticsTransactionTile extends StatelessWidget {
  final TransactionModel transaction;
  final String spaceName;
  final bool showYear;
  const StatisticsTransactionTile({
    super.key,
    required this.transaction,
    required this.spaceName,
    this.showYear = true,
  });
  @override
  Widget build(BuildContext context) => FinanceTransactionCard(
    title: transaction.description.isNotEmpty
        ? transaction.description
        : transaction.categoryName,
    metadata:
        '${DateFormat(showYear ? 'd MMM yyyy' : 'd MMM').format(transaction.date.toLocal())} · $spaceName',
    category:
        transaction.categoryId == 'electronics' &&
            transaction.categoryName == 'Electronics & Accessories'
        ? 'Electronics'
        : transaction.categoryName,
    amount:
        '${transaction.isExpense ? '−' : '+'}${statisticsMoney(transaction.amount)}',
    categoryColor: transaction.color,
    amountColor: transaction.isExpense
        ? FinanceColors.expense
        : FinanceColors.green,
    icon: CategoryIcon(
      categoryId: transaction.categoryId,
      iconKey: transaction.iconKey,
      fallback: transaction.icon,
      color: transaction.color,
      size: 29,
    ),
    onTap: () {
      HapticFeedback.selectionClick();
      showDialog<void>(
        context: context,
        builder: (_) => TransactionDetailDialog(transaction: transaction),
      );
    },
  );
}
