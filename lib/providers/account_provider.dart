import 'package:flutter/material.dart';
import '../data/models/account.dart';
import '../data/repositories/account_repository.dart';

class AccountProvider extends ChangeNotifier {
  final AccountRepository _repo;
  AccountProvider(this._repo);

  List<Account> _accounts = [];
  List<Account> get accounts => List.unmodifiable(_accounts);

  double get totalBalance =>
      _accounts.fold(0, (sum, a) => sum + a.balance);

  Account? findById(int id) {
    try {
      return _accounts.firstWhere((a) => a.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> load() async {
    _accounts = await _repo.getAll();
    notifyListeners();
  }

  Future<void> add(Account account) async {
    final id = await _repo.insert(account);
    _accounts.add(account.copyWith(id: id));
    notifyListeners();
  }

  Future<void> update(Account account) async {
    await _repo.update(account);
    final idx = _accounts.indexWhere((a) => a.id == account.id);
    if (idx >= 0) _accounts[idx] = account;
    notifyListeners();
  }

  Future<void> delete(int id) async {
    await _repo.delete(id);
    _accounts.removeWhere((a) => a.id == id);
    notifyListeners();
  }

  Future<void> refreshBalances() async {
    _accounts = await _repo.getAll();
    notifyListeners();
  }
}
