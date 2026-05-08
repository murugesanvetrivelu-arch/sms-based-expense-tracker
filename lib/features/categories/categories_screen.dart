import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/category.dart';
import '../../providers/category_provider.dart';
import '../../widgets/category_icon.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoryProvider>().categories;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Categories')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: categories.length,
        itemBuilder: (ctx, i) {
          final cat = categories[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(14)),
            child: ListTile(
              leading: CategoryIcon(category: cat),
              title: Text(cat.name,
                  style: const TextStyle(color: AppColors.textPrimary)),
              subtitle: Text(
                cat.isIncome ? 'Income' : 'Expense',
                style: TextStyle(
                  color: cat.isIncome ? AppColors.income : AppColors.expense,
                  fontSize: 11,
                ),
              ),
              trailing: cat.isDefault
                  ? const Text('Default',
                      style: TextStyle(
                          color: AppColors.textTertiary, fontSize: 11))
                  : IconButton(
                      icon: const Icon(Icons.delete_outline,
                          color: AppColors.expense),
                      onPressed: () async {
                        await context
                            .read<CategoryProvider>()
                            .delete(cat.id!);
                      },
                    ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddCategory(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Category'),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  void _showAddCategory(BuildContext context) {
    final nameController = TextEditingController();
    bool isIncome = false;
    int colorIndex = 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('New Category',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Category Name'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Type:',
                      style: TextStyle(color: AppColors.textSecondary)),
                  const SizedBox(width: 12),
                  ChoiceChip(
                    label: const Text('Expense'),
                    selected: !isIncome,
                    onSelected: (_) => setModalState(() => isIncome = false),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Income'),
                    selected: isIncome,
                    onSelected: (_) => setModalState(() => isIncome = true),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text('Color',
                  style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              Row(
                children: List.generate(
                  AppColors.categoryColors.length,
                  (i) => GestureDetector(
                    onTap: () => setModalState(() => colorIndex = i),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: AppColors.categoryColors[i],
                        shape: BoxShape.circle,
                        border: colorIndex == i
                            ? Border.all(color: Colors.white, width: 2.5)
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  final name = nameController.text.trim();
                  if (name.isEmpty) return;
                  context.read<CategoryProvider>().add(Category(
                        name: name,
                        icon: isIncome
                            ? Icons.payments
                            : Icons.shopping_bag,
                        color: AppColors.categoryColors[colorIndex],
                        isIncome: isIncome,
                      ));
                  Navigator.pop(ctx);
                },
                child: const Text('Add Category'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
