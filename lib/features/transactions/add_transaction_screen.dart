import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/transaction.dart';
import '../../data/models/category.dart';
import '../../data/models/account.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/account_provider.dart';
class AddTransactionScreen extends StatefulWidget {
  final Transaction? existing;
  const AddTransactionScreen({super.key, this.existing});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descController = TextEditingController();
  final _notesController = TextEditingController();

  TransactionType _type = TransactionType.expense;
  DateTime _date = DateTime.now();
  Category? _selectedCategory;
  Account? _selectedAccount;

  @override
  void initState() {
    super.initState();
    final tx = widget.existing;
    if (tx != null) {
      _amountController.text = tx.amount.toStringAsFixed(2);
      _descController.text = tx.description;
      _notesController.text = tx.notes ?? '';
      _type = tx.type;
      _date = tx.date;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final catProvider = context.read<CategoryProvider>();
    final accountProvider = context.read<AccountProvider>();

    if (_selectedCategory == null) {
      final tx = widget.existing;
      if (tx != null) {
        _selectedCategory = catProvider.findById(tx.categoryId);
      }
      _selectedCategory ??= catProvider.categories.isNotEmpty
          ? catProvider.categories.first
          : null;
    }
    if (_selectedAccount == null) {
      final tx = widget.existing;
      if (tx != null) {
        _selectedAccount = accountProvider.findById(tx.accountId);
      }
      _selectedAccount ??= accountProvider.accounts.isNotEmpty
          ? accountProvider.accounts.first
          : null;
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null || _selectedAccount == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please select a category and account')));
      return;
    }

    final amount = double.parse(_amountController.text.replaceAll(',', ''));
    final tx = Transaction(
      id: widget.existing?.id,
      amount: amount,
      type: _type,
      categoryId: _selectedCategory!.id!,
      accountId: _selectedAccount!.id!,
      description: _descController.text.trim(),
      date: _date,
      // Preserve SMS metadata when editing an imported transaction
      source: widget.existing?.source ?? TransactionSource.manual,
      smsBody: widget.existing?.smsBody,
      isReviewed: true,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );

    final provider = context.read<TransactionProvider>();
    if (widget.existing != null) {
      await provider.update(tx);
    } else {
      await provider.add(tx);
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
              primary: AppColors.primary, surface: AppColors.surface),
        ),
        child: child!,
      ),
    );
    if (d != null) {
      final t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_date),
        builder: (ctx, child) => Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: const ColorScheme.dark(
                primary: AppColors.primary, surface: AppColors.surface),
          ),
          child: child!,
        ),
      );
      setState(() {
        _date = DateTime(d.year, d.month, d.day,
            t?.hour ?? _date.hour, t?.minute ?? _date.minute);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoryProvider>().categories;
    final accounts = context.watch<AccountProvider>().accounts;
    final isEditing = widget.existing != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Transaction' : 'Add Transaction'),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text('Save',
                style: TextStyle(
                    color: AppColors.primary, fontWeight: FontWeight.w600)),
          )
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Type selector
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: TransactionType.values.map((t) {
                  final selected = _type == t;
                  Color color;
                  switch (t) {
                    case TransactionType.expense:
                      color = AppColors.expense;
                    case TransactionType.income:
                      color = AppColors.income;
                    case TransactionType.transfer:
                      color = AppColors.transfer;
                  }
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _type = t),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.all(4),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: selected ? color.withOpacity(0.2) : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          t.displayName,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: selected ? color : AppColors.textTertiary,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.normal,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),

            // Amount
            TextFormField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.bold),
              decoration: const InputDecoration(
                hintText: '0.00',
                prefixText: '₹ ',
                prefixStyle: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 28,
                    fontWeight: FontWeight.bold),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Enter amount';
                if (double.tryParse(v.replaceAll(',', '')) == null) {
                  return 'Invalid amount';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),

            // Description
            TextFormField(
              controller: _descController,
              decoration: const InputDecoration(
                labelText: 'Description',
                prefixIcon: Icon(Icons.description_outlined,
                    color: AppColors.textTertiary),
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Enter description' : null,
            ),
            const SizedBox(height: 16),

            // Category
            _SectionLabel(label: 'Category'),
            const SizedBox(height: 8),
            SizedBox(
              height: 56,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (ctx, i) {
                  final cat = categories[i];
                  final selected = _selectedCategory?.id == cat.id;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedCategory = cat),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? cat.color.withOpacity(0.2)
                            : AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                        border: selected
                            ? Border.all(color: cat.color, width: 1.5)
                            : null,
                      ),
                      child: Row(
                        children: [
                          Icon(cat.icon,
                              color: cat.color, size: 18),
                          const SizedBox(width: 6),
                          Text(cat.name,
                              style: TextStyle(
                                  color: selected
                                      ? cat.color
                                      : AppColors.textSecondary,
                                  fontSize: 12)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Account
            _SectionLabel(label: 'Account'),
            const SizedBox(height: 8),
            if (accounts.isEmpty)
              const Text('No accounts. Add one first.',
                  style: TextStyle(color: AppColors.textTertiary))
            else
              SizedBox(
                height: 56,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: accounts.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (ctx, i) {
                    final acc = accounts[i];
                    final selected = _selectedAccount?.id == acc.id;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedAccount = acc),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: selected
                              ? acc.color.withOpacity(0.2)
                              : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                          border: selected
                              ? Border.all(color: acc.color, width: 1.5)
                              : null,
                        ),
                        child: Row(
                          children: [
                            Icon(acc.type.icon,
                                color: acc.color, size: 18),
                            const SizedBox(width: 6),
                            Text(acc.name,
                                style: TextStyle(
                                    color: selected
                                        ? acc.color
                                        : AppColors.textSecondary,
                                    fontSize: 12)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 16),

            // Date
            _SectionLabel(label: 'Date & Time'),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined,
                        color: AppColors.textTertiary, size: 18),
                    const SizedBox(width: 12),
                    Text(
                      '${_date.day}/${_date.month}/${_date.year}  ${_date.hour.toString().padLeft(2, '0')}:${_date.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(color: AppColors.textPrimary),
                    ),
                    const Spacer(),
                    const Icon(Icons.chevron_right,
                        color: AppColors.textTertiary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Notes
            TextFormField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                prefixIcon: Icon(Icons.notes_outlined,
                    color: AppColors.textTertiary),
              ),
            ),
            const SizedBox(height: 40),

            ElevatedButton(
              onPressed: _save,
              child: Text(isEditing ? 'Update Transaction' : 'Add Transaction'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(label,
        style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w500));
  }
}
