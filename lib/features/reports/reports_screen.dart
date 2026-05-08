import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/category_provider.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime _month = DateTime.now();
  Map<int, double> _spendingByCategory = {};
  bool _loading = true;
  int? _touchedIndex;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final from = DateFormatter.startOfMonth(_month);
    final to = DateFormatter.endOfMonth(_month);
    final data = await context
        .read<TransactionProvider>()
        .getSpendingByCategory(from: from, to: to);
    if (mounted) {
      setState(() {
        _spendingByCategory = data;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final catProvider = context.watch<CategoryProvider>();
    final txProvider = context.watch<TransactionProvider>();

    final sorted = _spendingByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final total = sorted.fold<double>(0, (s, e) => s + e.value);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Reports'),
            GestureDetector(
              onTap: _pickMonth,
              child: Row(
                children: [
                  Text(DateFormatter.formatShortMonth(_month),
                      style: const TextStyle(
                          color: AppColors.primary, fontSize: 12)),
                  const Icon(Icons.expand_more,
                      color: AppColors.primary, size: 16),
                ],
              ),
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Summary row
                Row(
                  children: [
                    _SummaryBox(
                        label: 'Total Expense',
                        amount: txProvider.totalExpense,
                        color: AppColors.expense),
                    const SizedBox(width: 12),
                    _SummaryBox(
                        label: 'Total Income',
                        amount: txProvider.totalIncome,
                        color: AppColors.income),
                  ],
                ),
                const SizedBox(height: 20),

                if (sorted.isNotEmpty) ...[
                  // Pie chart
                  const Text('Spending by Category',
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 220,
                    child: PieChart(
                      PieChartData(
                        sections: sorted.asMap().entries.map((e) {
                          final cat = catProvider.findById(e.value.key);
                          final pct =
                              total > 0 ? e.value.value / total * 100 : 0;
                          final isTouched = e.key == _touchedIndex;
                          return PieChartSectionData(
                            value: e.value.value,
                            color: cat?.color ?? AppColors.categoryColors[
                                e.key % AppColors.categoryColors.length],
                            title: pct > 8
                                ? '${pct.toStringAsFixed(0)}%'
                                : '',
                            radius: isTouched ? 90 : 76,
                            titleStyle: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold),
                          );
                        }).toList(),
                        pieTouchData: PieTouchData(
                          touchCallback: (event, response) {
                            setState(() {
                              _touchedIndex = response
                                  ?.touchedSection
                                  ?.touchedSectionIndex;
                            });
                          },
                        ),
                        sectionsSpace: 2,
                        centerSpaceRadius: 50,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Category breakdown list
                  const Text('Breakdown',
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  ...sorted.map((e) {
                    final cat = catProvider.findById(e.key);
                    final pct = total > 0 ? e.value / total : 0.0;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: cat?.color ?? AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                cat?.name ?? 'Unknown',
                                style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 13),
                              ),
                              const Spacer(),
                              Text(
                                CurrencyFormatter.format(e.value),
                                style: const TextStyle(
                                    color: AppColors.expense,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: pct.toDouble(),
                                    backgroundColor:
                                        AppColors.divider,
                                    color: cat?.color ?? AppColors.primary,
                                    minHeight: 4,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${(pct * 100).toStringAsFixed(1)}%',
                                style: const TextStyle(
                                    color: AppColors.textTertiary,
                                    fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                ] else
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: Text('No expense data for this month',
                          style: TextStyle(color: AppColors.textTertiary)),
                    ),
                  ),
              ],
            ),
    );
  }

  Future<void> _pickMonth() async {
    showDialog(
      context: context,
      builder: (ctx) => _MonthPicker(
        selected: _month,
        onPicked: (d) {
          setState(() => _month = d);
          _load();
        },
      ),
    );
  }
}

class _SummaryBox extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;

  const _SummaryBox(
      {required this.label, required this.amount, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(color: color, fontSize: 11)),
            const SizedBox(height: 4),
            Text(
              CurrencyFormatter.compact(amount),
              style: TextStyle(
                  color: color,
                  fontSize: 20,
                  fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthPicker extends StatefulWidget {
  final DateTime selected;
  final ValueChanged<DateTime> onPicked;
  const _MonthPicker({required this.selected, required this.onPicked});

  @override
  State<_MonthPicker> createState() => _MonthPickerState();
}

class _MonthPickerState extends State<_MonthPicker> {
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
            final sel = widget.selected.year == _year.year &&
                widget.selected.month == i + 1;
            return GestureDetector(
              onTap: () {
                widget.onPicked(DateTime(_year.year, i + 1));
                Navigator.pop(context);
              },
              child: Container(
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color:
                      sel ? AppColors.primary : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                    child: Text(months[i],
                        style: TextStyle(
                            color: sel
                                ? Colors.white
                                : AppColors.textSecondary,
                            fontSize: 12))),
              ),
            );
          },
        ),
      ),
    );
  }
}
