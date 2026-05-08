import '../database/database_helper.dart';
import '../models/account.dart';

class AccountRepository {
  final DatabaseHelper _db;
  AccountRepository(this._db);

  Future<List<Account>> getAll() async {
    final rows = await _db.query('accounts',
        where: 'is_active = ?', whereArgs: [1], orderBy: 'created_at ASC');
    return rows.map(Account.fromMap).toList();
  }

  Future<Account?> getById(int id) async {
    final rows =
        await _db.query('accounts', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Account.fromMap(rows.first);
  }

  /// Returns the account whose suffix matches the given 4-6 digit string.
  Future<Account?> findBySuffix(String suffix) async {
    final rows = await _db.query(
      'accounts',
      where: 'account_number_suffix = ? AND is_active = 1',
      whereArgs: [suffix],
    );
    return rows.isEmpty ? null : Account.fromMap(rows.first);
  }

  Future<int> insert(Account account) async {
    return _db.insert('accounts', account.toMap()..remove('id'));
  }

  Future<void> updateBalance(int accountId, double newBalance) async {
    await _db.rawUpdate(
        'UPDATE accounts SET balance = ? WHERE id = ?',
        [newBalance, accountId]);
  }

  Future<void> update(Account account) async {
    await _db.update('accounts', account.toMap(), account.id!);
  }

  Future<void> delete(int id) async {
    await _db.rawUpdate(
        'UPDATE accounts SET is_active = 0 WHERE id = ?', [id]);
  }

  Future<double> getTotalBalance() async {
    final rows = await _db.rawQuery(
        'SELECT SUM(balance) as total FROM accounts WHERE is_active = 1',
        []);
    return (rows.first['total'] as num?)?.toDouble() ?? 0.0;
  }
}
