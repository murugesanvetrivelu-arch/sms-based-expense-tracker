import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/account.dart';
import '../../providers/account_provider.dart';
import '../../providers/sms_provider.dart';
import '../../services/notification_service.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;

  // Account setup fields
  final _accountNameCtrl = TextEditingController(text: 'My Savings Account');
  final _bankNameCtrl = TextEditingController(text: 'HDFC Bank');
  final _suffixCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController(text: '0');
  AccountType _accountType = AccountType.bank;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < 2) {
      _pageController.nextPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut);
    }
  }

  Future<void> _finish() async {
    // Save account
    final account = Account(
      name: _accountNameCtrl.text.trim().isEmpty
          ? 'My Account'
          : _accountNameCtrl.text.trim(),
      bankName: _bankNameCtrl.text.trim().isEmpty
          ? 'Bank'
          : _bankNameCtrl.text.trim(),
      type: _accountType,
      accountNumberSuffix:
          _suffixCtrl.text.trim().isEmpty ? null : _suffixCtrl.text.trim(),
      balance: double.tryParse(_balanceCtrl.text) ?? 0,
      openingBalance: double.tryParse(_balanceCtrl.text) ?? 0,
      createdAt: DateTime.now(),
    );
    await context.read<AccountProvider>().add(account);

    // Request permissions
    final smsProvider = context.read<SmsProvider>();
    await smsProvider.requestPermission();

    // Schedule default evening reminder
    await NotificationService().scheduleEveningReminder(
        hour: AppConstants.defaultReminderHour,
        minute: AppConstants.defaultReminderMinute);
    await NotificationService().requestPermission();

    // Import historical SMS if permission granted
    if (smsProvider.hasPermission) {
      final accounts = context.read<AccountProvider>().accounts;
      final defaultId = accounts.isNotEmpty ? accounts.first.id : null;
      await smsProvider.importHistorical(defaultAccountId: defaultId);
    }

    // Mark onboarding done
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.keyOnboardingDone, true);

    if (mounted) {
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Progress dots
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: List.generate(3, (i) => Expanded(
                  child: Container(
                    height: 4,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: i <= _page
                          ? AppColors.primary
                          : AppColors.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                )),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (p) => setState(() => _page = p),
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _WelcomePage(onNext: _next),
                  _AccountSetupPage(
                    nameCtrl: _accountNameCtrl,
                    bankCtrl: _bankNameCtrl,
                    suffixCtrl: _suffixCtrl,
                    balanceCtrl: _balanceCtrl,
                    accountType: _accountType,
                    onTypeChanged: (t) => setState(() => _accountType = t),
                    onNext: _next,
                  ),
                  _PermissionsPage(onFinish: _finish),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  final VoidCallback onNext;
  const _WelcomePage({required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: const BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.analytics_outlined,
                color: Colors.white, size: 50),
          ),
          const SizedBox(height: 32),
          const Text(
            'SpendSense',
            style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 32,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Text(
            'Your smart expense tracker.\nReads SMS to auto-capture transactions — no manual entry.',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 15,
                height: 1.6),
          ),
          const SizedBox(height: 40),
          const _FeatureRow(
              icon: Icons.sms_outlined,
              text: 'Reads bank SMS automatically'),
          const SizedBox(height: 12),
          const _FeatureRow(
              icon: Icons.category_outlined,
              text: 'Auto-categorizes transactions'),
          const SizedBox(height: 12),
          const _FeatureRow(
              icon: Icons.notifications_outlined,
              text: 'Evening reminders to review'),
          const SizedBox(height: 12),
          const _FeatureRow(
              icon: Icons.bar_chart_rounded,
              text: 'Visual spending reports'),
          const Spacer(),
          ElevatedButton(
            onPressed: onNext,
            style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52)),
            child: const Text('Get Started'),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _FeatureRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppColors.primary, size: 18),
        ),
        const SizedBox(width: 12),
        Text(text,
            style: const TextStyle(
                color: AppColors.textPrimary, fontSize: 14)),
      ],
    );
  }
}

class _AccountSetupPage extends StatelessWidget {
  final TextEditingController nameCtrl;
  final TextEditingController bankCtrl;
  final TextEditingController suffixCtrl;
  final TextEditingController balanceCtrl;
  final AccountType accountType;
  final ValueChanged<AccountType> onTypeChanged;
  final VoidCallback onNext;

  const _AccountSetupPage({
    required this.nameCtrl,
    required this.bankCtrl,
    required this.suffixCtrl,
    required this.balanceCtrl,
    required this.accountType,
    required this.onTypeChanged,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Set Up Your Account',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text("We'll match your SMS to this account.",
              style: TextStyle(
                  color: AppColors.textSecondary, fontSize: 14)),
          const SizedBox(height: 28),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AccountType.values.map((t) {
              final sel = t == accountType;
              return GestureDetector(
                onTap: () => onTypeChanged(t),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: sel
                        ? AppColors.primary.withOpacity(0.2)
                        : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(10),
                    border: sel
                        ? Border.all(color: AppColors.primary, width: 1.5)
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(t.icon,
                          size: 16,
                          color: sel
                              ? AppColors.primary
                              : AppColors.textTertiary),
                      const SizedBox(width: 6),
                      Text(t.displayName,
                          style: TextStyle(
                              color: sel
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                              fontSize: 13)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: nameCtrl,
            decoration: const InputDecoration(labelText: 'Account Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: bankCtrl,
            decoration: const InputDecoration(
                labelText: 'Bank / Provider',
                hintText: 'e.g. HDFC, Paytm, etc.'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: suffixCtrl,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: const InputDecoration(
              labelText: 'Last 4-6 digits of account/card (optional)',
              hintText: '1234',
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: balanceCtrl,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration:
                const InputDecoration(labelText: 'Current Balance', prefixText: '₹ '),
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: onNext,
            style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52)),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }
}

class _PermissionsPage extends StatelessWidget {
  final VoidCallback onFinish;
  const _PermissionsPage({required this.onFinish});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: AppColors.warning.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.security_outlined,
                color: AppColors.warning, size: 44),
          ),
          const SizedBox(height: 28),
          const Text(
            'Permissions Needed',
            style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Text(
            'SpendSense needs these permissions to work automatically.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 32),
          _PermissionRow(
            icon: Icons.sms_outlined,
            color: AppColors.primary,
            title: 'Read SMS',
            subtitle: 'To auto-detect transactions from bank messages',
          ),
          const SizedBox(height: 12),
          _PermissionRow(
            icon: Icons.notifications_outlined,
            color: AppColors.warning,
            title: 'Notifications',
            subtitle: 'For evening reminders and new transaction alerts',
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: const [
                Icon(Icons.lock_outline,
                    color: AppColors.success, size: 18),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Your data never leaves your device. Everything is stored locally.',
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: onFinish,
            style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52)),
            child: const Text("Grant & Let's Go!"),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onFinish,
            child: const Text('Skip for now',
                style: TextStyle(color: AppColors.textTertiary)),
          ),
        ],
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const _PermissionRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w500)),
                Text(subtitle,
                    style: const TextStyle(
                        color: AppColors.textTertiary, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
