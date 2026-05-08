import '../database/database_helper.dart';
import '../models/transaction.dart';

class TransactionRepository {
  final DatabaseHelper _db;
  TransactionRepository(this._db);

  Future<List<Transaction>> getAll({
    DateTime? from,
    DateTime? to,
    int? accountId,
    int? categoryId,
    TransactionType? type,
    bool? isReviewed,
    int? limit,
  }) async {
    final conditions = <String>[];
    final args = <dynamic>[];

    if (from != null) {
      conditions.add('date >= ?');
      args.add(from.millisecondsSinceEpoch);
    }
    if (to != null) {
      conditions.add('date <= ?');
      args.add(to.millisecondsSinceEpoch);
    }
    if (accountId != null) {
      conditions.add('(account_id = ? OR to_account_id = ?)');
      args.addAll([accountId, accountId]);
    }
    if (categoryId != null) {
      conditions.add('category_id = ?');
      args.add(categoryId);
    }
    if (type != null) {
      conditions.add('type = ?');
      args.add(type.index);
    }
    if (isReviewed != null) {
      conditions.add('is_reviewed = ?');
      args.add(isReviewed ? 1 : 0);
    }

    final where = conditions.isEmpty ? null : conditions.join(' AND ');
    final rows = await _db.query(
      'transactions',
      where: where,
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'date DESC',
      limit: limit,
    );
    return rows.map(Transaction.fromMap).toList();
  }

  Future<Transaction?> getById(int id) async {
    final rows = await _db
        .query('transactions', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Transaction.fromMap(rows.first);
  }

  Future<List<Transaction>> getUnreviewed() async {
    return getAll(isReviewed: false);
  }

  Future<int> insert(Transaction tx) async {
    return _db.insert('transactions', tx.toMap()..remove('id'));
  }

  Future<void> update(Transaction tx) async {
    await _db.update('transactions', tx.toMap(), tx.id!);
  }

  Future<void> markReviewed(int id) async {
    await _db.rawUpdate(
        'UPDATE transactions SET is_reviewed = 1 WHERE id = ?', [id]);
  }

  Future<void> markAllReviewed() async {
    await _db.rawUpdate(
        'UPDATE transactions SET is_reviewed = 1 WHERE is_reviewed = 0', []);
  }

  Future<void> delete(int id) async {
    await _db.delete('transactions', id);
  }

  Future<bool> existsBySmsBody(String smsBody) async {
    final rows = await _db.query('transactions',
        where: 'sms_body = ?', whereArgs: [smsBody]);
    return rows.isNotEmpty;
  }

  /// Returns an existing transaction with the same amount and type within
  /// [window] of [date], or null if none found. Used to detect duplicates
  /// when the same transaction arrives via both bank SMS and card SMS.
  Future<Transaction?> findPossibleDuplicate(
    double amount,
    TransactionType type,
    DateTime date, {
    Duration window = const Duration(minutes: 10),
  }) async {
    final from = date.subtract(window).millisecondsSinceEpoch;
    final to = date.add(window).millisecondsSinceEpoch;
    final rows = await _db.rawQuery('''
      SELECT * FROM transactions
      WHERE amount = ? AND type = ? AND date >= ? AND date <= ?
      ORDER BY ABS(date - ?) ASC
      LIMIT 1
    ''', [amount, type.index, from, to, date.millisecondsSinceEpoch]);
    return rows.isEmpty ? null : Transaction.fromMap(rows.first);
  }

  // ─── Aggregates ─────────────────────────────────────────────────

  Future<double> sumByType(TransactionType type,
      {DateTime? from, DateTime? to, int? accountId}) async {
    final conditions = ['type = ?'];
    final args = <dynamic>[type.index];

    if (from != null) {
      conditions.add('date >= ?');
      args.add(from.millisecondsSinceEpoch);
    }
    if (to != null) {
      conditions.add('date <= ?');
      args.add(to.millisecondsSinceEpoch);
    }
    if (accountId != null) {
      conditions.add('account_id = ?');
      args.add(accountId);
    }

    final where = conditions.join(' AND ');
    final rows = await _db.rawQuery(
        'SELECT SUM(amount) as total FROM transactions WHERE $where', args);
    return (rows.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<Map<int, double>> spendingByCategory(
      {required DateTime from, required DateTime to}) async {
    final rows = await _db.rawQuery('''
      SELECT category_id, SUM(amount) as total
      FROM transactions
      WHERE type = ? AND date >= ? AND date <= ?
      GROUP BY category_id
    ''', [
      TransactionType.expense.index,
      from.millisecondsSinceEpoch,
      to.millisecondsSinceEpoch,
    ]);
    return {
      for (final r in rows)
        r['category_id'] as int: (r['total'] as num).toDouble()
    };
  }

  Future<List<Map<String, dynamic>>> dailySpending(
      {required DateTime from, required DateTime to}) async {
    return _db.rawQuery('''
      SELECT
        strftime('%Y-%m-%d', date/1000, 'unixepoch') as day,
        SUM(CASE WHEN type = 0 THEN amount ELSE 0 END) as expense,
        SUM(CASE WHEN type = 1 THEN amount ELSE 0 END) as income
      FROM transactions
      WHERE date >= ? AND date <= ?
      GROUP BY day
      ORDER BY day ASC
    ''', [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch]);
  }

  Future<int> getUnreviewedCount() async {
    final rows = await _db
        .rawQuery('SELECT COUNT(*) as cnt FROM transactions WHERE is_reviewed = 0', []);
    return (rows.first['cnt'] as int?) ?? 0;
  }
}
