import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/models/transaction.dart';
import '../../../providers/transaction_provider.dart';
import '../../../providers/category_provider.dart';
import '../../../widgets/category_icon.dart';

class RecentTransactions extends StatelessWidget {
  final VoidCallback? onViewAll;
  const RecentTransactions({super.key, this.onViewAll});

  @override
  Widget build(BuildContext context) {
    final txProvider = context.watch<TransactionProvider>();
    final catProvider = context.watch<CategoryProvider>();
    final recent = txProvider.transactions.take(5).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recent Transactions',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
              TextButton(
                onPressed: onViewAll,
                child: const Text('View All',
                    style: TextStyle(color: AppColors.primary)),
              ),
            ],
          ),
        ),
        if (recent.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('No transactions yet',
                style: TextStyle(color: AppColors.textTertiary)),
          )
        else
          ...recent.map((tx) {
            final cat = catProvider.findById(tx.categoryId);
            return _TransactionTile(transaction: tx, category: cat);
          }),
      ],
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final Transaction transaction;
  final dynamic category;

  const _TransactionTile({required this.transaction, this.category});

  @override
  Widget build(BuildContext context) {
    final isExpense = transaction.type == TransactionType.expense;
    final catProvider = context.read<CategoryProvider>();
    final cat = category ?? catProvider.others;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          CategoryIcon(category: cat),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.merchant ?? transaction.description,
                  style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  DateFormatter.formatDateTime(transaction.date),
                  style: const TextStyle(
                      color: AppColors.textTertiary, fontSize: 11),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isExpense ? '-' : '+'} ${CurrencyFormatter.format(transaction.amount)}',
                style: TextStyle(
                  color: isExpense ? AppColors.expense : AppColors.income,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (!transaction.isReviewed)
                Container(
                  margin: const EdgeInsets.only(top: 2),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text('Review',
                      style: TextStyle(
                          color: AppColors.warning, fontSize: 9)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
