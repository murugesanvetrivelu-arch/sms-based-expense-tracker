class Budget {
  final int? id;
  final int categoryId;
  final double limitAmount;
  final int month; // 1-12
  final int year;
  final double spent;

  const Budget({
    this.id,
    required this.categoryId,
    required this.limitAmount,
    required this.month,
    required this.year,
    this.spent = 0,
  });

  double get remaining => limitAmount - spent;
  double get percentage => spent / limitAmount;
  bool get isOverBudget => spent > limitAmount;

  Map<String, dynamic> toMap() => {
        'id': id,
        'category_id': categoryId,
        'limit_amount': limitAmount,
        'month': month,
        'year': year,
        'spent': spent,
      };

  factory Budget.fromMap(Map<String, dynamic> map) => Budget(
        id: map['id'],
        categoryId: map['category_id'] as int,
        limitAmount: (map['limit_amount'] as num).toDouble(),
        month: map['month'] as int,
        year: map['year'] as int,
        spent: (map['spent'] as num).toDouble(),
      );

  Budget copyWith({
    int? id,
    int? categoryId,
    double? limitAmount,
    int? month,
    int? year,
    double? spent,
  }) =>
      Budget(
        id: id ?? this.id,
        categoryId: categoryId ?? this.categoryId,
        limitAmount: limitAmount ?? this.limitAmount,
        month: month ?? this.month,
        year: year ?? this.year,
        spent: spent ?? this.spent,
      );
}
