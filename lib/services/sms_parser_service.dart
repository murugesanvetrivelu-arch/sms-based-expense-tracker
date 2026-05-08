import '../core/constants/sms_patterns.dart';
import '../data/models/transaction.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/category_repository.dart';

/// Result of parsing a single SMS message.
class ParsedSms {
  final double amount;
  final TransactionType type;
  final String description;
  final String? merchant;
  final String? accountSuffix;
  final double? availableBalance;
  final DateTime date;

  const ParsedSms({
    required this.amount,
    required this.type,
    required this.description,
    this.merchant,
    this.accountSuffix,
    this.availableBalance,
    required this.date,
  });
}

class SmsParserService {
  final AccountRepository _accountRepo;
  final CategoryRepository _categoryRepo;

  SmsParserService(this._accountRepo, this._categoryRepo);

  /// Returns null if the SMS doesn't look like a bank transaction.
  ParsedSms? parse(String body, DateTime received) {
    final lower = body.toLowerCase();

    // Must contain a currency reference
    if (!lower.contains('rs') &&
        !lower.contains('inr') &&
        !lower.contains('₹')) {
      return null;
    }

    final amount = _extractAmount(body);
    if (amount == null || amount <= 0) return null;

    // Check for transfer (CC bill payment, inter-account) BEFORE
    // debit/credit — these would otherwise be double-counted as
    // both an expense (bank debit) and income (card limit restored).
    final isTransfer = _isTransfer(lower);

    final isDebit = _isDebit(lower);
    final isCredit = _isCredit(lower);
    if (!isDebit && !isCredit && !isTransfer) return null;

    final TransactionType type;
    if (isTransfer) {
      type = TransactionType.transfer;
    } else if (isDebit) {
      type = TransactionType.expense;
    } else {
      type = TransactionType.income;
    }

    final merchant = _extractMerchant(body);
    final accountSuffix = _extractAccountSuffix(body);
    final balance = _extractBalance(body);

    final String description;
    if (isTransfer) {
      description = merchant != null
          ? 'Transfer to $merchant'
          : 'Credit card / account transfer';
    } else if (isDebit) {
      description = merchant != null ? 'Paid to $merchant' : 'Debit transaction';
    } else {
      description = merchant != null ? 'Received from $merchant' : 'Credit transaction';
    }

    return ParsedSms(
      amount: amount,
      type: type,
      description: description,
      merchant: merchant,
      accountSuffix: accountSuffix,
      availableBalance: balance,
      date: received,
    );
  }

  double? _extractAmount(String body) {
    for (final pattern in SmsPatterns.amountPatterns) {
      final match = pattern.firstMatch(body);
      if (match != null) {
        final raw = match.group(1)?.replaceAll(',', '') ?? '';
        return double.tryParse(raw);
      }
    }
    return null;
  }

  bool _isTransfer(String lower) =>
      SmsPatterns.transferPatterns.any((p) => p.hasMatch(lower));

  bool _isDebit(String lower) =>
      SmsPatterns.debitPatterns.any((p) => p.hasMatch(lower));

  bool _isCredit(String lower) =>
      SmsPatterns.creditPatterns.any((p) => p.hasMatch(lower));

  String? _extractMerchant(String body) {
    for (final pattern in SmsPatterns.merchantPatterns) {
      final match = pattern.firstMatch(body);
      if (match != null) {
        final raw = match.group(1)?.trim();
        if (raw != null && raw.length > 2) {
          // Capitalize words
          return raw
              .split(' ')
              .map((w) => w.isEmpty
                  ? ''
                  : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
              .join(' ');
        }
      }
    }
    return null;
  }

  String? _extractAccountSuffix(String body) {
    for (final pattern in SmsPatterns.accountPatterns) {
      final match = pattern.firstMatch(body);
      if (match != null) {
        return match.group(1);
      }
    }
    return null;
  }

  double? _extractBalance(String body) {
    for (final pattern in SmsPatterns.balancePatterns) {
      final match = pattern.firstMatch(body);
      if (match != null) {
        final raw = match.group(1)?.replaceAll(',', '') ?? '';
        return double.tryParse(raw);
      }
    }
    return null;
  }

  /// Auto-detect category from merchant name or SMS body.
  Future<int> detectCategory(
      String? merchant, String smsBody, TransactionType type) async {
    final text = '${merchant ?? ''} $smsBody'.toLowerCase();

    for (final entry in SmsPatterns.categoryKeywords.entries) {
      final categoryName = entry.key;
      final keywords = entry.value;

      // For transfers, only allow Transfer category
      if (type == TransactionType.transfer && categoryName != 'Transfer') {
        continue;
      }
      // For income, only allow Salary and Transfer
      if (type == TransactionType.income &&
          categoryName != 'Salary' &&
          categoryName != 'Transfer') {
        continue;
      }

      for (final kw in keywords) {
        if (text.contains(kw.toLowerCase())) {
          final cat = await _categoryRepo.findByName(categoryName);
          if (cat?.id != null) return cat!.id!;
        }
      }
    }

    // Defaults by type
    if (type == TransactionType.transfer) {
      final cat = await _categoryRepo.findByName('Transfer');
      if (cat?.id != null) return cat!.id!;
    }
    if (type == TransactionType.income) {
      final cat = await _categoryRepo.findByName('Salary');
      if (cat?.id != null) return cat!.id!;
    }
    return _categoryRepo.getOthersId();
  }

  /// Resolve account id from suffix, or return the default account id.
  Future<int> resolveAccount(String? suffix, int defaultAccountId) async {
    if (suffix == null) return defaultAccountId;
    final account = await _accountRepo.findBySuffix(suffix);
    return account?.id ?? defaultAccountId;
  }

  /// Convert a [ParsedSms] into a [Transaction], filling in DB ids.
  Future<Transaction> toTransaction(
    ParsedSms parsed,
    String smsBody,
    int defaultAccountId,
  ) async {
    final accountId =
        await resolveAccount(parsed.accountSuffix, defaultAccountId);
    final categoryId =
        await detectCategory(parsed.merchant, smsBody, parsed.type);

    return Transaction(
      amount: parsed.amount,
      type: parsed.type,
      categoryId: categoryId,
      accountId: accountId,
      description: parsed.description,
      merchant: parsed.merchant,
      date: parsed.date,
      smsBody: smsBody,
      source: TransactionSource.sms,
      isReviewed: false,
      availableBalance: parsed.availableBalance,
    );
  }
}
