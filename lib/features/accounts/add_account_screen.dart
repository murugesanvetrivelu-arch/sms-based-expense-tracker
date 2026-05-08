import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/account.dart';
import '../../providers/account_provider.dart';

class AddAccountScreen extends StatefulWidget {
  final Account? existing;
  const AddAccountScreen({super.key, this.existing});

  @override
  State<AddAccountScreen> createState() => _AddAccountScreenState();
}

class _AddAccountScreenState extends State<AddAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _bankController = TextEditingController();
  final _suffixController = TextEditingController();
  final _balanceController = TextEditingController(text: '0');

  AccountType _type = AccountType.bank;
  int _colorValue = 0xFF6C63FF;

  static const _colors = [
    0xFF6C63FF, 0xFF4ECDC4, 0xFFFF6B6B, 0xFFFFD166,
    0xFF54A0FF, 0xFF5F27CD, 0xFFFF9F43, 0xFF1DD1A1,
  ];

  @override
  void initState() {
    super.initState();
    final a = widget.existing;
    if (a != null) {
      _nameController.text = a.name;
      _bankController.text = a.bankName;
      _suffixController.text = a.accountNumberSuffix ?? '';
      _balanceController.text = a.balance.toStringAsFixed(2);
      _type = a.type;
      _colorValue = a.colorValue;
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final balance = double.tryParse(
            _balanceController.text.replaceAll(',', '')) ??
        0;
    final account = Account(
      id: widget.existing?.id,
      name: _nameController.text.trim(),
      bankName: _bankController.text.trim(),
      type: _type,
      accountNumberSuffix: _suffixController.text.trim().isEmpty
          ? null
          : _suffixController.text.trim(),
      balance: balance,
      openingBalance: widget.existing?.openingBalance ?? balance,
      colorValue: _colorValue,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );

    final provider = context.read<AccountProvider>();
    if (widget.existing != null) {
      await provider.update(account);
    } else {
      await provider.add(account);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.existing != null ? 'Edit Account' : 'Add Account'),
        actions: [
          TextButton(
              onPressed: _save,
              child: const Text('Save',
                  style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600))),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Account type
            const Text('Account Type',
                style: TextStyle(
                    color: AppColors.textSecondary, fontSize: 12)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AccountType.values.map((t) {
                final selected = _type == t;
                return GestureDetector(
                  onTap: () => setState(() => _type = t),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary.withOpacity(0.2)
                          : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(10),
                      border: selected
                          ? Border.all(
                              color: AppColors.primary, width: 1.5)
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(t.icon,
                            size: 16,
                            color: selected
                                ? AppColors.primary
                                : AppColors.textTertiary),
                        const SizedBox(width: 6),
                        Text(t.displayName,
                            style: TextStyle(
                                color: selected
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

            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Account Name',
                hintText: 'e.g. My HDFC Savings',
              ),
              validator: (v) => v == null || v.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _bankController,
              decoration: const InputDecoration(
                labelText: 'Bank / Provider',
                hintText: 'e.g. HDFC Bank',
              ),
              validator: (v) => v == null || v.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _suffixController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'Last 4-6 digits of account/card',
                hintText: 'e.g. 1234',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _balanceController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Current Balance',
                prefixText: '₹ ',
              ),
            ),
            const SizedBox(height: 20),

            const Text('Color',
                style: TextStyle(
                    color: AppColors.textSecondary, fontSize: 12)),
            const SizedBox(height: 8),
            Row(
              children: _colors.map((c) {
                final selected = _colorValue == c;
                return GestureDetector(
                  onTap: () => setState(() => _colorValue = c),
                  child: Container(
                    margin: const EdgeInsets.only(right: 10),
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Color(c),
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(color: Colors.white, width: 3)
                          : null,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 40),

            ElevatedButton(
              onPressed: _save,
              child: Text(widget.existing != null
                  ? 'Update Account'
                  : 'Add Account'),
            ),
          ],
        ),
      ),
    );
  }
}
