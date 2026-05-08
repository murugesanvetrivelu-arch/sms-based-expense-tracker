import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/currency_formatter.dart';

class AmountText extends StatelessWidget {
  final double amount;
  final bool showSign;
  final bool isExpense;
  final double? fontSize;
  final FontWeight? fontWeight;
  final Color? color;
  final bool compact;

  const AmountText({
    super.key,
    required this.amount,
    this.showSign = false,
    this.isExpense = true,
    this.fontSize,
    this.fontWeight,
    this.color,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ??
        (isExpense ? AppColors.expense : AppColors.income);
    final text = compact
        ? CurrencyFormatter.compact(amount)
        : CurrencyFormatter.format(amount);
    final prefix = showSign ? (isExpense ? '- ' : '+ ') : '';

    return Text(
      '$prefix$text',
      style: TextStyle(
        color: effectiveColor,
        fontSize: fontSize ?? 16,
        fontWeight: fontWeight ?? FontWeight.w600,
      ),
    );
  }
}
