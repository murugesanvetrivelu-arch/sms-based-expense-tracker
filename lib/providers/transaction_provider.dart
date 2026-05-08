import 'package:flutter/material.dart';
import '../data/models/transaction.dart';
import '../data/repositories/transaction_repository.dart';
import '../data/repositories/account_repository.dart';

class TransactionFilter {
  final DateTime? from;
  final DateTime? to;
  final int? accountId;
  final int? categoryId;
  final TransactionType? type;

  const TransactionFilter({
    this.from,
    this.to,
    this.accountId,
    this.categoryId,
    this.type,
  });

  TransactionFilter copyWith({
    DateTime? from,
    DateTime? to,
    int? accountId,
    int? categoryId,
    TransactionType? type,
  }) =>
      TransactionFilter(
        from: from ?? this.from,
        to: to ?? this.to,
        accountId: accountId ?? this.accountId,
        categoryId: categoryId ?? this.categoryId,
        type: type ?? this.type,
      );
}

class TransactionProvider extends ChangeNotifier {
  final TransactionRepository _txRepo;
  final AccountRepository _accountRepo;

  TransactionProvider(this._txRepo, this._accountRepo);

  List<Transaction> _transactions = [];
  List<Transaction> get transactions => List.unmodifiable(_transactions);

  TransactionFilter _filter = TransactionFilter(
    from: DateTime(DateTime.now().year, DateTime.now().month, 1),
    to: DateTime(DateTime.now().year, DateTime.now().month + 1, 0, 23, 59, 59),
  );
  TransactionFilter get filter => _filter;

  int _unreviewedCount = 0;
  int get unreviewedCount => _unreviewedCount;

  bool _loading = false;
  bool get loading => _loading;

  double get totalExpense => _transactions
      .where((t) => t.type == TransactionType.expense)
      .fold(0, (s, t) => s + t.amount);

  double get totalIncome => _transactions
      .where((t) => t.type == TransactionType.income)
      .fold(0, (s, t) => s + t.amount);

  double get netBalance => totalIncome - totalExpense;

  Future<void> load({TransactionFilter? filter}) async {
    _loading = true;
    notifyListeners();

    if (filter != null) _filter = filter;

    _transactions = await _txRepo.getAll(
      from: _filter.from,
      to: _filter.to,
      accountId: _filter.accountId,
      categoryId: _filter.categoryId,
      type: _filter.type,
    );

    _unreviewedCount = await _txRepo.getUnreviewedCount();
    _loading = false;
    notifyListeners();
  }

  Future<List<Transaction>> getUnreviewed() async {
    return _txRepo.getAll(isReviewed: false);
  }

  Future<void> add(Transaction tx) async {
    final id = await _txRepo.insert(tx);
    final inserted = tx.copyWith(id: id);

    // Adjust account balance
    final account = await _accountRepo.getById(tx.accountId);
    if (account != null) {
      final delta =
          tx.type == TransactionType.expense ? -tx.amount : tx.amount;
      await _accountRepo.updateBalance(
          tx.accountId, account.balance + delta);
    }

    _transactions.insert(0, inserted);
    _unreviewedCount = await _txRepo.getUnreviewedCount();
    notifyListeners();
  }

  Future<void> update(Transaction tx) async {
    final old = _transactions.firstWhere((t) => t.id == tx.id,
        orElse: () => tx);

    // Reverse old amount effect
    final account = await _accountRepo.getById(old.accountId);
    if (account != null) {
      final reversal =
          old.type == TransactionType.expense ? old.amount : -old.amount;
      final delta =
          tx.type == TransactionType.expense ? -tx.amount : tx.amount;
      await _accountRepo.updateBalance(
          tx.accountId, account.balance + reversal + delta);
    }

    await _txRepo.update(tx);
    final idx = _transactions.indexWhere((t) => t.id == tx.id);
    if (idx >= 0) _transactions[idx] = tx;
    notifyListeners();
  }

  Future<void> delete(Transaction tx) async {
    // Reverse balance effect
    final account = await _accountRepo.getById(tx.accountId);
    if (account != null) {
      final reversal =
          tx.type == TransactionType.expense ? tx.amount : -tx.amount;
      await _accountRepo.updateBalance(
          tx.accountId, account.balance + reversal);
    }

    await _txRepo.delete(tx.id!);
    _transactions.removeWhere((t) => t.id == tx.id);
    _unreviewedCount = await _txRepo.getUnreviewedCount();
    notifyListeners();
  }

  Future<void> markReviewed(int id) async {
    await _txRepo.markReviewed(id);
    final idx = _transactions.indexWhere((t) => t.id == id);
    if (idx >= 0) {
      _transactions[idx] = _transactions[idx].copyWith(isReviewed: true);
    }
    _unreviewedCount = await _txRepo.getUnreviewedCount();
    notifyListeners();
  }

  Future<void> markAllReviewed() async {
    await _txRepo.markAllReviewed();
    _transactions = _transactions
        .map((t) => t.copyWith(isReviewed: true))
        .toList();
    _unreviewedCount = 0;
    notifyListeners();
  }

  Future<Map<int, double>> getSpendingByCategory(
      {required DateTime from, required DateTime to}) async {
    return _txRepo.spendingByCategory(from: from, to: to);
  }

  Future<List<Map<String, dynamic>>> getDailySpending(
      {required DateTime from, required DateTime to}) async {
    return _txRepo.dailySpending(from: from, to: to);
  }

  void setFilter(TransactionFilter filter) {
    _filter = filter;
    load();
  }
}
