import 'package:flutter/material.dart';

enum AccountType { bank, creditCard, wallet, cash, investment }

extension AccountTypeExt on AccountType {
  String get displayName {
    switch (this) {
      case AccountType.bank:
        return 'Bank Account';
      case AccountType.creditCard:
        return 'Credit Card';
      case AccountType.wallet:
        return 'Wallet';
      case AccountType.cash:
        return 'Cash';
      case AccountType.investment:
        return 'Investment';
    }
  }

  IconData get icon {
    switch (this) {
      case AccountType.bank:
        return Icons.account_balance;
      case AccountType.creditCard:
        return Icons.credit_card;
      case AccountType.wallet:
        return Icons.account_balance_wallet;
      case AccountType.cash:
        return Icons.money;
      case AccountType.investment:
        return Icons.trending_up;
    }
  }
}

class Account {
  final int? id;
  final String name;
  final String bankName;
  final AccountType type;
  final String? accountNumberSuffix; // last 4-6 digits
  final double balance;
  final double openingBalance;
  final int colorValue;
  final bool isActive;
  final DateTime createdAt;

  const Account({
    this.id,
    required this.name,
    required this.bankName,
    required this.type,
    this.accountNumberSuffix,
    this.balance = 0,
    this.openingBalance = 0,
    this.colorValue = 0xFF6C63FF,
    this.isActive = true,
    required this.createdAt,
  });

  Color get color => Color(colorValue);

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'bank_name': bankName,
        'type': type.index,
        'account_number_suffix': accountNumberSuffix,
        'balance': balance,
        'opening_balance': openingBalance,
        'color_value': colorValue,
        'is_active': isActive ? 1 : 0,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory Account.fromMap(Map<String, dynamic> map) => Account(
        id: map['id'],
        name: map['name'],
        bankName: map['bank_name'],
        type: AccountType.values[map['type'] as int],
        accountNumberSuffix: map['account_number_suffix'],
        balance: (map['balance'] as num).toDouble(),
        openingBalance: (map['opening_balance'] as num).toDouble(),
        colorValue: map['color_value'] as int,
        isActive: (map['is_active'] as int) == 1,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      );

  Account copyWith({
    int? id,
    String? name,
    String? bankName,
    AccountType? type,
    String? accountNumberSuffix,
    double? balance,
    double? openingBalance,
    int? colorValue,
    bool? isActive,
    DateTime? createdAt,
  }) =>
      Account(
        id: id ?? this.id,
        name: name ?? this.name,
        bankName: bankName ?? this.bankName,
        type: type ?? this.type,
        accountNumberSuffix: accountNumberSuffix ?? this.accountNumberSuffix,
        balance: balance ?? this.balance,
        openingBalance: openingBalance ?? this.openingBalance,
        colorValue: colorValue ?? this.colorValue,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt ?? this.createdAt,
      );

  String get maskedNumber {
    if (accountNumberSuffix == null || accountNumberSuffix!.isEmpty) {
      return '';
    }
    return '•••• ${accountNumberSuffix!}';
  }
}
