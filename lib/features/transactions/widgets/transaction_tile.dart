import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/models/transaction.dart';
import '../../../data/models/category.dart';
import '../../../widgets/category_icon.dart';

class TransactionTile extends StatelessWidget {
  final Transaction transaction;
  final Category? category;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const TransactionTile({
    super.key,
    required this.transaction,
    this.category,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isExpense = transaction.type == TransactionType.expense;
    final isIncome = transaction.type == TransactionType.income;

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: !transaction.isReviewed
              ? Border.all(color: AppColors.warning.withOpacity(0.4), width: 1)
              : null,
        ),
        child: Row(
          children: [
            if (category != null) CategoryIcon(category: category!),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          transaction.merchant ?? transaction.description,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (transaction.source == TransactionSource.sms)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text('SMS',
                              style: TextStyle(
                                  color: AppColors.primaryLight, fontSize: 9)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(
                        DateFormatter.formatDate(transaction.date),
                        style: const TextStyle(
                            color: AppColors.textTertiary, fontSize: 11),
                      ),
                      const SizedBox(width: 6),
                      Text('·',
                          style: const TextStyle(
                              color: AppColors.textTertiary, fontSize: 11)),
                      const SizedBox(width: 6),
                      Text(
                        DateFormatter.formatTime(transaction.date),
                        style: const TextStyle(
                            color: AppColors.textTertiary, fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isExpense ? '-' : isIncome ? '+' : '↔'} ${CurrencyFormatter.format(transaction.amount)}',
                  style: TextStyle(
                    color: isExpense
                        ? AppColors.expense
                        : isIncome
                            ? AppColors.income
                            : AppColors.transfer,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (!transaction.isReviewed)
                  const Text('Unreviewed',
                      style: TextStyle(
                          color: AppColors.warning, fontSize: 9)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
