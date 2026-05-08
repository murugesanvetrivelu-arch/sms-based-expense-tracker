import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/account_provider.dart';
import '../../providers/sms_provider.dart';
import 'widgets/balance_header.dart';
import 'widgets/account_cards.dart';
import 'widgets/spending_chart.dart';
import 'widgets/recent_transactions.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback? onGoToTransactions;
  const DashboardScreen({super.key, this.onGoToTransactions});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await context.read<AccountProvider>().load();
    await context.read<TransactionProvider>().load();
  }

  Future<void> _syncSms() async {
    final smsProvider = context.read<SmsProvider>();
    final txProvider = context.read<TransactionProvider>();
    final accountProvider = context.read<AccountProvider>();

    final accounts = accountProvider.accounts;
    final defaultId = accounts.isNotEmpty ? accounts.first.id : null;

    final count = await smsProvider.sync(defaultAccountId: defaultId);
    if (!mounted) return;

    await txProvider.load();
    await accountProvider.load();

    if (count > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$count new transaction${count > 1 ? 's' : ''} imported!'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No new transactions found'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final txProvider = context.watch<TransactionProvider>();
    final smsProvider = context.watch<SmsProvider>();
    final unreviewedCount = txProvider.unreviewedCount;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppColors.primary,
        backgroundColor: AppColors.surface,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 0,
              floating: true,
              snap: true,
              backgroundColor: AppColors.background,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('SpendSense',
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.bold)),
                  Text(
                    DateFormatter.formatMonth(DateTime.now()),
                    style: const TextStyle(
                        color: AppColors.textTertiary, fontSize: 12),
                  ),
                ],
              ),
              actions: [
                if (unreviewedCount > 0)
                  Stack(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.notifications_outlined,
                            color: AppColors.textPrimary),
                        onPressed: () =>
                            Navigator.pushNamed(context, '/review'),
                      ),
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                              color: AppColors.expense, shape: BoxShape.circle),
                          child: Text(
                            '$unreviewedCount',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      )
                    ],
                  ),
                smsProvider.syncing
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.primary),
                        ),
                      )
                    : IconButton(
                        icon: const Icon(Icons.sync_rounded,
                            color: AppColors.primary),
                        onPressed: _syncSms,
                        tooltip: 'Sync SMS',
                      ),
                const SizedBox(width: 4),
              ],
            ),
            SliverToBoxAdapter(child: BalanceHeader()),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(left: 20, bottom: 12),
                child: Text('My Accounts',
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600)),
              ),
            ),
            const SliverToBoxAdapter(child: AccountCards()),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('This Month\'s Spending',
                        style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Row(
                      children: const [
                        _Legend(color: AppColors.expense, label: 'Expense'),
                        SizedBox(width: 16),
                        _Legend(color: AppColors.income, label: 'Income'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const SpendingChart(),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
            SliverToBoxAdapter(
              child: RecentTransactions(
                  onViewAll: widget.onGoToTransactions),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
            width: 10,
            height: 10,
            decoration:
                BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 4),
        Text(label,
            style: const TextStyle(color: AppColors.textTertiary, fontSize: 11)),
      ],
    );
  }
}
