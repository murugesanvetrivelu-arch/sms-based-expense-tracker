import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

class Category {
  final int? id;
  final String name;
  final IconData icon;
  final Color color;
  final bool isDefault;
  final bool isIncome;

  const Category({
    this.id,
    required this.name,
    required this.icon,
    required this.color,
    this.isDefault = false,
    this.isIncome = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'icon_codepoint': icon.codePoint,
        'icon_font_family': icon.fontFamily,
        'color_value': color.value,
        'is_default': isDefault ? 1 : 0,
        'is_income': isIncome ? 1 : 0,
      };

  factory Category.fromMap(Map<String, dynamic> map) => Category(
        id: map['id'],
        name: map['name'],
        icon: IconData(
          map['icon_codepoint'] as int,
          fontFamily: map['icon_font_family'] as String? ?? 'MaterialIcons',
        ),
        color: Color(map['color_value'] as int),
        isDefault: (map['is_default'] as int) == 1,
        isIncome: (map['is_income'] as int) == 1,
      );

  Category copyWith({
    int? id,
    String? name,
    IconData? icon,
    Color? color,
    bool? isDefault,
    bool? isIncome,
  }) =>
      Category(
        id: id ?? this.id,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        color: color ?? this.color,
        isDefault: isDefault ?? this.isDefault,
        isIncome: isIncome ?? this.isIncome,
      );

  static List<Category> get defaults => [
        Category(
            name: 'Food & Dining',
            icon: Icons.restaurant,
            color: AppColors.categoryColors[0],
            isDefault: true),
        Category(
            name: 'Shopping',
            icon: Icons.shopping_bag,
            color: AppColors.categoryColors[1],
            isDefault: true),
        Category(
            name: 'Transport',
            icon: Icons.directions_car,
            color: AppColors.categoryColors[2],
            isDefault: true),
        Category(
            name: 'Fuel',
            icon: Icons.local_gas_station,
            color: AppColors.categoryColors[3],
            isDefault: true),
        Category(
            name: 'Utilities',
            icon: Icons.electrical_services,
            color: AppColors.categoryColors[4],
            isDefault: true),
        Category(
            name: 'Entertainment',
            icon: Icons.movie,
            color: AppColors.categoryColors[5],
            isDefault: true),
        Category(
            name: 'Health',
            icon: Icons.local_hospital,
            color: AppColors.categoryColors[6],
            isDefault: true),
        Category(
            name: 'Groceries',
            icon: Icons.local_grocery_store,
            color: AppColors.categoryColors[7],
            isDefault: true),
        Category(
            name: 'Education',
            icon: Icons.school,
            color: AppColors.categoryColors[8],
            isDefault: true),
        Category(
            name: 'Travel',
            icon: Icons.flight,
            color: AppColors.categoryColors[9],
            isDefault: true),
        Category(
            name: 'EMI',
            icon: Icons.account_balance,
            color: AppColors.categoryColors[10],
            isDefault: true),
        Category(
            name: 'Investment',
            icon: Icons.trending_up,
            color: AppColors.categoryColors[11],
            isDefault: true),
        Category(
            name: 'Salary',
            icon: Icons.payments,
            color: AppColors.income,
            isDefault: true,
            isIncome: true),
        Category(
            name: 'Transfer',
            icon: Icons.swap_horiz,
            color: AppColors.transfer,
            isDefault: true),
        Category(
            name: 'Others',
            icon: Icons.more_horiz,
            color: AppColors.textTertiary,
            isDefault: true),
      ];
}
