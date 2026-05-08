import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/models/transaction.dart';
import '../../data/models/category.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/account_provider.dart';
import '../../widgets/category_icon.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  List<Transaction> _unreviewed = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _unreviewed = await context.read<TransactionProvider>().getUnreviewed();
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _markReviewed(Transaction tx) async {
    await context.read<TransactionProvider>().markReviewed(tx.id!);
    setState(() => _unreviewed.removeWhere((t) => t.id == tx.id));
  }

  Future<void> _markAllReviewed() async {
    await context.read<TransactionProvider>().markAllReviewed();
    setState(() => _unreviewed.clear());
  }

  Future<void> _changeCategory(Transaction tx) async {
    final categories = context.read<CategoryProvider>().categories;
    final selected = await showModalBottomSheet<Category>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => _CategoryPicker(
          categories: categories, current: tx.categoryId),
    );
    if (selected != null && mounted) {
      final updated = tx.copyWith(categoryId: selected.id, isReviewed: true);
      await context.read<TransactionProvider>().update(updated);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final catProvider = context.watch<CategoryProvider>();
    final accProvider = context.watch<AccountProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Review Transactions'),
            Text(
              '${_unreviewed.length} pending review',
              style: const TextStyle(
                  color: AppColors.textTertiary, fontSize: 12),
            ),
          ],
        ),
        actions: [
          if (_unreviewed.isNotEmpty)
            TextButton(
              onPressed: _markAllReviewed,
              child: const Text('Mark All',
                  style: TextStyle(color: AppColors.primary)),
            )
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : _unreviewed.isEmpty
              ? _EmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _unreviewed.length,
                  itemBuilder: (ctx, i) {
                    final tx = _unreviewed[i];
                    final cat = catProvider.findById(tx.categoryId);
                    final acc = accProvider.findById(tx.accountId);
                    return _ReviewCard(
                      transaction: tx,
                      category: cat,
                      accountName: acc?.name,
                      onApprove: () => _markReviewed(tx),
                      onChangeCategory: () => _changeCategory(tx),
                    );
                  },
                ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final Transaction transaction;
  final Category? category;
  final String? accountName;
  final VoidCallback onApprove;
  final VoidCallback onChangeCategory;

  const _ReviewCard({
    required this.transaction,
    this.category,
    this.accountName,
    required this.onApprove,
    required this.onChangeCategory,
  });

  @override
  Widget build(BuildContext context) {
    final isExpense = transaction.type == TransactionType.expense;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: AppColors.warning.withOpacity(0.3), width: 1),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (category != null)
                  CategoryIcon(category: category!),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transaction.merchant ?? transaction.description,
                        style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color:
                                  (category?.color ?? AppColors.primary)
                                      .withOpacity(0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              category?.name ?? 'Others',
                              style: TextStyle(
                                  color: category?.color ??
                                      AppColors.primary,
                                  fontSize: 10),
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (accountName != null)
                            Text(accountName!,
                                style: const TextStyle(
                                    color: AppColors.textTertiary,
                                    fontSize: 11)),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        DateFormatter.formatDateTime(transaction.date),
                        style: const TextStyle(
                            color: AppColors.textTertiary, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${isExpense ? '-' : '+'} ${CurrencyFormatter.format(transaction.amount)}',
                  style: TextStyle(
                    color:
                        isExpense ? AppColors.expense : AppColors.income,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          // Duplicate warning banner
          if (transaction.isDuplicateSuspect)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 4),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.5), width: 1),
              ),
              child: Row(
                children: const [
                  Icon(Icons.warning_amber_rounded,
                      color: AppColors.warning, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Possible duplicate — a transaction with the same amount was found nearby. Review before approving.',
                      style: TextStyle(
                          color: AppColors.warning, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),

          // SMS snippet
          if (transaction.smsBody != null)
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: const BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
              ),
              child: Text(
                transaction.smsBody!.length > 120
                    ? '${transaction.smsBody!.substring(0, 120)}...'
                    : transaction.smsBody!,
                style: const TextStyle(
                    color: AppColors.textTertiary, fontSize: 11),
              ),
            ),

          // Action row
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onChangeCategory,
                    icon: const Icon(Icons.category_outlined, size: 14),
                    label: const Text('Re-categorize',
                        style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(
                          color: AppColors.primary, width: 1),
                      padding:
                          const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onApprove,
                    icon: const Icon(Icons.check, size: 14),
                    label:
                        const Text('Approve', style: TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      padding:
                          const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  final List<Category> categories;
  final int current;
  const _CategoryPicker(
      {required this.categories, required this.current});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 4,
          margin: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
              color: AppColors.divider,
              borderRadius: BorderRadius.circular(2)),
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text('Choose Category',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600)),
        ),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: categories.length,
            itemBuilder: (ctx, i) {
              final cat = categories[i];
              final isSelected = cat.id == current;
              return ListTile(
                leading: CategoryIcon(category: cat, size: 36, iconSize: 18),
                title: Text(cat.name,
                    style: TextStyle(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textPrimary,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal)),
                trailing: isSelected
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(context, cat),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle_outline,
                color: AppColors.success, size: 40),
          ),
          const SizedBox(height: 16),
          const Text('All caught up!',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          const Text('All transactions have been reviewed.',
              style: TextStyle(color: AppColors.textTertiary)),
        ],
      ),
    );
  }
}
