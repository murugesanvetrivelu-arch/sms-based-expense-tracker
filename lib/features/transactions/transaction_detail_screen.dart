import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/account_provider.dart';
import '../../widgets/category_icon.dart';
import 'add_transaction_screen.dart';

class TransactionDetailScreen extends StatelessWidget {
  final Transaction transaction;
  const TransactionDetailScreen({super.key, required this.transaction});

  @override
  Widget build(BuildContext context) {
    final catProvider = context.watch<CategoryProvider>();
    final accProvider = context.watch<AccountProvider>();
    final category = catProvider.findById(transaction.categoryId);
    final account = accProvider.findById(transaction.accountId);
    final isExpense = transaction.type == TransactionType.expense;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Transaction Detail'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      AddTransactionScreen(existing: transaction)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.expense),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Amount card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: isExpense
                  ? AppColors.expenseGradient
                  : AppColors.incomeGradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                if (category != null) CategoryIcon(category: category, size: 56, iconSize: 28),
                const SizedBox(height: 12),
                Text(
                  CurrencyFormatter.format(transaction.amount),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  transaction.merchant ?? transaction.description,
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormatter.formatDateTime(transaction.date),
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Details
          _DetailCard(children: [
            _DetailRow(
              icon: Icons.category_outlined,
              label: 'Category',
              value: category?.name ?? 'Unknown',
            ),
            _Divider(),
            _DetailRow(
              icon: Icons.account_balance_outlined,
              label: 'Account',
              value: account?.name ?? 'Unknown',
            ),
            _Divider(),
            _DetailRow(
              icon: Icons.swap_vert,
              label: 'Type',
              value: transaction.type.displayName,
            ),
            _Divider(),
            _DetailRow(
              icon: Icons.sms_outlined,
              label: 'Source',
              value: transaction.source == TransactionSource.sms
                  ? 'Auto (SMS)'
                  : 'Manual',
            ),
            if (transaction.availableBalance != null) ...[
              _Divider(),
              _DetailRow(
                icon: Icons.account_balance_wallet_outlined,
                label: 'Available Balance',
                value: CurrencyFormatter.format(
                    transaction.availableBalance!),
              ),
            ],
            if (transaction.notes != null && transaction.notes!.isNotEmpty) ...[
              _Divider(),
              _DetailRow(
                icon: Icons.notes_outlined,
                label: 'Notes',
                value: transaction.notes!,
              ),
            ],
          ]),

          if (transaction.smsBody != null) ...[
            const SizedBox(height: 16),
            _DetailCard(children: [
              const _SectionHeader(label: 'Original SMS'),
              const SizedBox(height: 8),
              Text(
                transaction.smsBody!,
                style: const TextStyle(
                    color: AppColors.textTertiary,
                    fontSize: 12,
                    fontFamily: 'monospace'),
              ),
            ]),
          ],

          const SizedBox(height: 24),

          // Mark reviewed button
          if (!transaction.isReviewed)
            ElevatedButton.icon(
              onPressed: () async {
                await context
                    .read<TransactionProvider>()
                    .markReviewed(transaction.id!);
                if (context.mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Mark as Reviewed'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _confirmDelete(context),
            icon: const Icon(Icons.delete_outline, color: AppColors.expense),
            label: const Text('Delete Transaction',
                style: TextStyle(color: AppColors.expense)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.expense),
              minimumSize: const Size(double.infinity, 48),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete Transaction?'),
        content: Text(
          'This will permanently delete this transaction and reverse '
          'its effect on your account balance.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.expense),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      await context.read<TransactionProvider>().delete(transaction);
      if (context.mounted) Navigator.pop(context);
    }
  }
}

class _DetailCard extends StatelessWidget {
  final List<Widget> children;
  const _DetailCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _DetailRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: AppColors.textTertiary, size: 18),
          const SizedBox(width: 12),
          Text(label,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 13)),
          const Spacer(),
          Text(value,
              style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Divider(color: AppColors.divider, height: 1);
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(label,
        style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600));
  }
}
