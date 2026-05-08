import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/sms_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/account_provider.dart';
import '../../services/notification_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _reminderEnabled = true;
  int _reminderHour = AppConstants.defaultReminderHour;
  int _reminderMinute = AppConstants.defaultReminderMinute;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _reminderEnabled =
          prefs.getBool(AppConstants.keyReminderEnabled) ?? true;
      _reminderHour = prefs.getInt(AppConstants.keyReminderHour) ??
          AppConstants.defaultReminderHour;
      _reminderMinute = prefs.getInt(AppConstants.keyReminderMinute) ??
          AppConstants.defaultReminderMinute;
    });
  }

  Future<void> _saveReminder() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.keyReminderEnabled, _reminderEnabled);
    await prefs.setInt(AppConstants.keyReminderHour, _reminderHour);
    await prefs.setInt(AppConstants.keyReminderMinute, _reminderMinute);

    final notif = NotificationService();
    if (_reminderEnabled) {
      await notif.scheduleEveningReminder(
          hour: _reminderHour, minute: _reminderMinute);
    } else {
      await notif.cancelEveningReminder();
    }
  }

  Future<void> _pickReminderTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _reminderHour, minute: _reminderMinute),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
              primary: AppColors.primary, surface: AppColors.surface),
        ),
        child: child!,
      ),
    );
    if (t != null) {
      setState(() {
        _reminderHour = t.hour;
        _reminderMinute = t.minute;
      });
      await _saveReminder();
    }
  }

  String get _formattedTime {
    final h = _reminderHour > 12
        ? _reminderHour - 12
        : _reminderHour == 0
            ? 12
            : _reminderHour;
    final m = _reminderMinute.toString().padLeft(2, '0');
    final ampm = _reminderHour >= 12 ? 'PM' : 'AM';
    return '$h:$m $ampm';
  }

  @override
  Widget build(BuildContext context) {
    final smsProvider = context.watch<SmsProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // SMS Permissions section
          _SectionHeader(label: 'SMS & Permissions'),
          _SettingsCard(children: [
            _SettingsTile(
              icon: Icons.sms_outlined,
              iconColor: AppColors.primary,
              title: 'SMS Permission',
              subtitle: smsProvider.hasPermission
                  ? 'Granted — auto-importing transactions'
                  : 'Not granted',
              trailing: smsProvider.hasPermission
                  ? const Icon(Icons.check_circle,
                      color: AppColors.success, size: 20)
                  : ElevatedButton(
                      onPressed: () async {
                        final granted =
                            await smsProvider.requestPermission();
                        if (!granted && mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'SMS permission is required to auto-import transactions.'),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          minimumSize: const Size(0, 30)),
                      child: const Text('Grant', style: TextStyle(fontSize: 12)),
                    ),
            ),
            const Divider(color: AppColors.divider, height: 1),
            _SettingsTile(
              icon: Icons.sync_rounded,
              iconColor: AppColors.accent,
              title: 'Import Past Transactions',
              subtitle: 'Scan SMS from last 90 days',
              onTap: () => _importHistorical(context),
              trailing: smsProvider.syncing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.chevron_right,
                      color: AppColors.textTertiary),
            ),
          ]),
          const SizedBox(height: 16),

          // Reminders section
          _SectionHeader(label: 'Evening Review Reminder'),
          _SettingsCard(children: [
            _SettingsTile(
              icon: Icons.notifications_outlined,
              iconColor: AppColors.warning,
              title: 'Daily Reminder',
              subtitle: 'Get notified to review your transactions',
              trailing: Switch(
                value: _reminderEnabled,
                onChanged: (v) async {
                  setState(() => _reminderEnabled = v);
                  await _saveReminder();
                },
                activeColor: AppColors.primary,
              ),
            ),
            if (_reminderEnabled) ...[
              const Divider(color: AppColors.divider, height: 1),
              _SettingsTile(
                icon: Icons.access_time_outlined,
                iconColor: AppColors.primary,
                title: 'Reminder Time',
                subtitle: _formattedTime,
                onTap: _pickReminderTime,
                trailing: const Icon(Icons.chevron_right,
                    color: AppColors.textTertiary),
              ),
            ],
          ]),
          const SizedBox(height: 16),

          // About section
          _SectionHeader(label: 'About'),
          _SettingsCard(children: [
            _SettingsTile(
              icon: Icons.info_outline,
              iconColor: AppColors.textTertiary,
              title: 'SpendSense',
              subtitle: 'Version 1.0.0',
            ),
            const Divider(color: AppColors.divider, height: 1),
            _SettingsTile(
              icon: Icons.shield_outlined,
              iconColor: AppColors.success,
              title: 'Privacy',
              subtitle: 'All data stored locally on your device',
            ),
          ]),
        ],
      ),
    );
  }

  Future<void> _importHistorical(BuildContext context) async {
    final smsProvider = context.read<SmsProvider>();
    if (!smsProvider.hasPermission) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Grant SMS permission first')),
      );
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Import Past Transactions'),
        content: const Text(
            'This will scan your SMS from the last 90 days and import bank transactions. This may take a moment.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Import')),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      final accounts = context.read<AccountProvider>().accounts;
      final defaultId = accounts.isNotEmpty ? accounts.first.id : null;
      final count = await smsProvider.importHistorical(
          defaultAccountId: defaultId);
      if (context.mounted) {
        await context.read<TransactionProvider>().load();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '$count transaction${count != 1 ? 's' : ''} imported'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(label.toUpperCase(),
          style: const TextStyle(
              color: AppColors.textTertiary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8)),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 18),
      ),
      title: Text(title,
          style: const TextStyle(
              color: AppColors.textPrimary, fontSize: 14)),
      subtitle: Text(subtitle,
          style: const TextStyle(
              color: AppColors.textTertiary, fontSize: 12)),
      trailing: trailing,
    );
  }
}
