import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../providers/transaction_provider.dart';

class SpendingChart extends StatefulWidget {
  const SpendingChart({super.key});

  @override
  State<SpendingChart> createState() => _SpendingChartState();
}

class _SpendingChartState extends State<SpendingChart> {
  List<Map<String, dynamic>> _daily = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final now = DateTime.now();
    final from = DateFormatter.startOfMonth(now);
    final to = DateFormatter.endOfMonth(now);
    final data = await context.read<TransactionProvider>()
        .getDailySpending(from: from, to: to);
    if (mounted) {
      setState(() {
        _daily = data;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SizedBox(
          height: 180,
          child: Center(
              child: CircularProgressIndicator(strokeWidth: 2)));
    }

    if (_daily.isEmpty) {
      return const SizedBox(
          height: 100,
          child: Center(
              child: Text('No spending data this month',
                  style: TextStyle(color: AppColors.textTertiary))));
    }

    final bars = _daily.asMap().entries.map((e) {
      final expense = (e.value['expense'] as num?)?.toDouble() ?? 0;
      final income = (e.value['income'] as num?)?.toDouble() ?? 0;
      return BarChartGroupData(
        x: e.key,
        barRods: [
          BarChartRodData(
            toY: expense,
            color: AppColors.expense,
            width: 6,
            borderRadius: BorderRadius.circular(4),
          ),
          BarChartRodData(
            toY: income,
            color: AppColors.income,
            width: 6,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      );
    }).toList();

    return SizedBox(
      height: 180,
      child: BarChart(
        BarChartData(
          barGroups: bars,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: AppColors.divider,
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 50,
                getTitlesWidget: (val, meta) => Text(
                  CurrencyFormatter.compact(val),
                  style: const TextStyle(
                      color: AppColors.textTertiary, fontSize: 9),
                ),
              ),
            ),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (val, meta) {
                  final idx = val.toInt();
                  if (idx < 0 || idx >= _daily.length) return const SizedBox();
                  if (idx % 5 != 0) return const SizedBox();
                  final day = _daily[idx]['day'] as String? ?? '';
                  return Text(
                    day.length >= 8 ? day.substring(8) : '',
                    style: const TextStyle(
                        color: AppColors.textTertiary, fontSize: 9),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.surfaceVariant,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final label =
                    rodIndex == 0 ? 'Expense' : 'Income';
                return BarTooltipItem(
                  '$label\n${CurrencyFormatter.format(rod.toY)}',
                  const TextStyle(
                      color: AppColors.textPrimary, fontSize: 11),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
