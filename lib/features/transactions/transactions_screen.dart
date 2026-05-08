import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/category_provider.dart';
import 'widgets/transaction_tile.dart';
import 'add_transaction_screen.dart';
import 'transaction_detail_screen.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  TransactionType? _typeFilter;
  DateTime _selectedMonth = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _onTabChange() {
    if (_tabController.indexIsChanging) return;
    setState(() {
      switch (_tabController.index) {
        case 0:
          _typeFilter = null;
        case 1:
          _typeFilter = TransactionType.expense;
        case 2:
          _typeFilter = TransactionType.income;
      }
    });
    _applyFilter();
  }

  void _applyFilter() {
    context.read<TransactionProvider>().setFilter(
          TransactionFilter(
            from: DateFormatter.startOfMonth(_selectedMonth),
            to: DateFormatter.endOfMonth(_selectedMonth),
            type: _typeFilter,
          ),
        );
  }

  Future<void> _load() async {
    _applyFilter();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickMonth() async {
    showDialog(
      context: context,
      builder: (ctx) => _MonthPickerDialog(
        selected: _selectedMonth,
        onPicked: (d) {
          setState(() => _selectedMonth = d);
          _applyFilter();
        },
      ),
    );
  }

  List<Transaction> _filtered(List<Transaction> txs) {
    if (_searchQuery.isEmpty) return txs;
    final q = _searchQuery.toLowerCase();
    return txs.where((t) {
      return t.description.toLowerCase().contains(q) ||
          (t.merchant?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  // Group transactions by date
  Map<String, List<Transaction>> _group(List<Transaction> txs) {
    final grouped = <String, List<Transaction>>{};
    for (final tx in txs) {
      final key = DateFormatter.formatDate(tx.date);
      grouped.putIfAbsent(key, () => []).add(tx);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final txProvider = context.watch<TransactionProvider>();
    final catProvider = context.watch<CategoryProvider>();
    final filtered = _filtered(txProvider.transactions);
    final grouped = _group(filtered);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Transactions'),
            GestureDetector(
              onTap: _pickMonth,
              child: Row(
                children: [
                  Text(
                    DateFormatter.formatShortMonth(_selectedMonth),
                    style: const TextStyle(
                        color: AppColors.primary, fontSize: 12),
                  ),
                  const Icon(Icons.expand_more,
                      color: AppColors.primary, size: 16),
                ],
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textTertiary,
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Expense'),
            Tab(text: 'Income'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Search transactions...',
                prefixIcon: const Icon(Icons.search, color: AppColors.textTertiary),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear,
                            color: AppColors.textTertiary, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Summary strip
          if (!txProvider.loading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _SummaryChip(
                    label: 'Expense',
                    amount: txProvider.totalExpense,
                    color: AppColors.expense,
                  ),
                  const SizedBox(width: 8),
                  _SummaryChip(
                    label: 'Income',
                    amount: txProvider.totalIncome,
                    color: AppColors.income,
                  ),
                  const SizedBox(width: 8),
                  _SummaryChip(
                    label: 'Net',
                    amount: txProvider.netBalance,
                    color: txProvider.netBalance >= 0
                        ? AppColors.income
                        : AppColors.expense,
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          // Transactions list
          Expanded(
            child: txProvider.loading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primary, strokeWidth: 2))
                : filtered.isEmpty
                    ? const Center(
                        child: Text('No transactions',
                            style: TextStyle(color: AppColors.textTertiary)))
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 100),
                        itemCount: grouped.length,
                        itemBuilder: (ctx, i) {
                          final day = grouped.keys.elementAt(i);
                          final txs = grouped[day]!;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
                                child: Text(
                                  day,
                                  style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                              ...txs.map((tx) {
                                final cat =
                                    catProvider.findById(tx.categoryId);
                                return TransactionTile(
                                  transaction: tx,
                                  category: cat,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          TransactionDetailScreen(
                                              transaction: tx),
                                    ),
                                  ).then((_) => _load()),
                                  onLongPress: () =>
                                      _confirmDelete(context, tx),
                                );
                              }),
                            ],
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => const AddTransactionScreen()),
        ).then((_) => _load()),
        icon: const Icon(Icons.add),
        label: const Text('Add'),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Transaction tx) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete Transaction'),
        content: const Text('Are you sure you want to delete this transaction?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete',
                style: TextStyle(color: AppColors.expense)),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await context.read<TransactionProvider>().delete(tx);
    }
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;

  const _SummaryChip(
      {required this.label, required this.amount, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(label,
                style: TextStyle(color: color, fontSize: 10)),
            Text(
              '₹${(amount / 1000).toStringAsFixed(1)}k',
              style: TextStyle(
                  color: color, fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthPickerDialog extends StatefulWidget {
  final DateTime selected;
  final ValueChanged<DateTime> onPicked;
  const _MonthPickerDialog(
      {required this.selected, required this.onPicked});

  @override
  State<_MonthPickerDialog> createState() => _MonthPickerDialogState();
}

class _MonthPickerDialogState extends State<_MonthPickerDialog> {
  late DateTime _year;

  @override
  void initState() {
    super.initState();
    _year = DateTime(widget.selected.year);
  }

  @override
  Widget build(BuildContext context) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
              onPressed: () =>
                  setState(() => _year = DateTime(_year.year - 1)),
              icon: const Icon(Icons.chevron_left)),
          Text(_year.year.toString()),
          IconButton(
              onPressed: () =>
                  setState(() => _year = DateTime(_year.year + 1)),
              icon: const Icon(Icons.chevron_right)),
        ],
      ),
      content: SizedBox(
        width: 300,
        child: GridView.builder(
          shrinkWrap: true,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4, childAspectRatio: 1.5),
          itemCount: 12,
          itemBuilder: (ctx, i) {
            final selected = widget.selected.year == _year.year &&
                widget.selected.month == i + 1;
            return GestureDetector(
              onTap: () {
                widget.onPicked(DateTime(_year.year, i + 1));
                Navigator.pop(context);
              },
              child: Container(
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(months[i],
                      style: TextStyle(
                          color: selected
                              ? Colors.white
                              : AppColors.textSecondary,
                          fontSize: 12)),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
