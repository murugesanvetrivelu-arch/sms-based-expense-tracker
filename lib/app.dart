import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'providers/transaction_provider.dart';
import 'providers/category_provider.dart';
import 'providers/account_provider.dart';
import 'providers/sms_provider.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/transactions/transactions_screen.dart';
import 'features/reports/reports_screen.dart';
import 'features/accounts/accounts_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/review/review_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'widgets/bottom_nav.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpendSense',
      theme: AppTheme.darkTheme,
      debugShowCheckedModeBanner: false,
      initialRoute: '/',
      routes: {
        '/': (ctx) => const _SplashRouter(),
        '/home': (ctx) => const HomeShell(),
        '/review': (ctx) => const ReviewScreen(),
        '/onboarding': (ctx) => const OnboardingScreen(),
      },
    );
  }
}

/// Decides whether to show onboarding or home based on prefs.
class _SplashRouter extends StatelessWidget {
  const _SplashRouter();

  @override
  Widget build(BuildContext context) {
    // Delegate to InitScreen which checks prefs
    return const InitScreen();
  }
}

class InitScreen extends StatefulWidget {
  const InitScreen({super.key});

  @override
  State<InitScreen> createState() => _InitScreenState();
}

class _InitScreenState extends State<InitScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    // Load initial data
    await context.read<CategoryProvider>().load();
    await context.read<AccountProvider>().load();
    await context.read<SmsProvider>().checkPermission();

    if (!mounted) return;

    final accounts = context.read<AccountProvider>().accounts;
    if (accounts.isEmpty) {
      Navigator.pushReplacementNamed(context, '/onboarding');
    } else {
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF0F0E1A),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.analytics_outlined, color: Color(0xFF6C63FF), size: 60),
            SizedBox(height: 16),
            Text('SpendSense',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      DashboardScreen(onGoToTransactions: () => setState(() => _index = 1)),
      const TransactionsScreen(),
      const ReportsScreen(),
      const AccountsScreen(),
      const SettingsScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final unreviewedCount =
        context.watch<TransactionProvider>().unreviewedCount;

    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        unreviewedCount: unreviewedCount,
      ),
    );
  }
}
