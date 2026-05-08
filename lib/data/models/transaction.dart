enum TransactionType { expense, income, transfer }

extension TransactionTypeExt on TransactionType {
  String get displayName {
    switch (this) {
      case TransactionType.expense:
        return 'Expense';
      case TransactionType.income:
        return 'Income';
      case TransactionType.transfer:
        return 'Transfer';
    }
  }
}

enum TransactionSource { sms, manual }

class Transaction {
  final int? id;
  final double amount;
  final TransactionType type;
  final int categoryId;
  final int accountId;
  final String description;
  final String? merchant;
  final DateTime date;
  final String? smsBody;
  final TransactionSource source;
  final bool isReviewed;
  final String? notes;
  final int? toAccountId;
  final double? availableBalance;
  final bool isDuplicateSuspect; // flagged when same amount+type found nearby

  const Transaction({
    this.id,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.accountId,
    required this.description,
    this.merchant,
    required this.date,
    this.smsBody,
    this.source = TransactionSource.manual,
    this.isReviewed = false,
    this.notes,
    this.toAccountId,
    this.availableBalance,
    this.isDuplicateSuspect = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'amount': amount,
        'type': type.index,
        'category_id': categoryId,
        'account_id': accountId,
        'description': description,
        'merchant': merchant,
        'date': date.millisecondsSinceEpoch,
        'sms_body': smsBody,
        'source': source.index,
        'is_reviewed': isReviewed ? 1 : 0,
        'notes': notes,
        'to_account_id': toAccountId,
        'available_balance': availableBalance,
        'is_duplicate_suspect': isDuplicateSuspect ? 1 : 0,
      };

  factory Transaction.fromMap(Map<String, dynamic> map) => Transaction(
        id: map['id'],
        amount: (map['amount'] as num).toDouble(),
        type: TransactionType.values[map['type'] as int],
        categoryId: map['category_id'] as int,
        accountId: map['account_id'] as int,
        description: map['description'] as String,
        merchant: map['merchant'] as String?,
        date: DateTime.fromMillisecondsSinceEpoch(map['date'] as int),
        smsBody: map['sms_body'] as String?,
        source: TransactionSource.values[map['source'] as int],
        isReviewed: (map['is_reviewed'] as int) == 1,
        notes: map['notes'] as String?,
        toAccountId: map['to_account_id'] as int?,
        availableBalance: map['available_balance'] != null
            ? (map['available_balance'] as num).toDouble()
            : null,
        isDuplicateSuspect: (map['is_duplicate_suspect'] as int? ?? 0) == 1,
      );

  Transaction copyWith({
    int? id,
    double? amount,
    TransactionType? type,
    int? categoryId,
    int? accountId,
    String? description,
    String? merchant,
    DateTime? date,
    String? smsBody,
    TransactionSource? source,
    bool? isReviewed,
    String? notes,
    int? toAccountId,
    double? availableBalance,
    bool? isDuplicateSuspect,
  }) =>
      Transaction(
        id: id ?? this.id,
        amount: amount ?? this.amount,
        type: type ?? this.type,
        categoryId: categoryId ?? this.categoryId,
        accountId: accountId ?? this.accountId,
        description: description ?? this.description,
        merchant: merchant ?? this.merchant,
        date: date ?? this.date,
        smsBody: smsBody ?? this.smsBody,
        source: source ?? this.source,
        isReviewed: isReviewed ?? this.isReviewed,
        notes: notes ?? this.notes,
        toAccountId: toAccountId ?? this.toAccountId,
        availableBalance: availableBalance ?? this.availableBalance,
        isDuplicateSuspect: isDuplicateSuspect ?? this.isDuplicateSuspect,
      );
}
