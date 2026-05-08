import '../database/database_helper.dart';
import '../models/category.dart';

class CategoryRepository {
  final DatabaseHelper _db;
  CategoryRepository(this._db);

  Future<List<Category>> getAll() async {
    final rows = await _db.query('categories', orderBy: 'name ASC');
    return rows.map(Category.fromMap).toList();
  }

  Future<Category?> getById(int id) async {
    final rows =
        await _db.query('categories', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Category.fromMap(rows.first);
  }

  Future<Category?> findByName(String name) async {
    final rows = await _db.query('categories',
        where: 'LOWER(name) = LOWER(?)', whereArgs: [name]);
    return rows.isEmpty ? null : Category.fromMap(rows.first);
  }

  Future<int> insert(Category category) async {
    return _db.insert('categories', category.toMap()..remove('id'));
  }

  Future<void> update(Category category) async {
    await _db.update('categories', category.toMap(), category.id!);
  }

  Future<void> delete(int id) async {
    await _db.delete('categories', id);
  }

  Future<int> getOthersId() async {
    final rows = await _db.query('categories',
        where: 'name = ?', whereArgs: ['Others']);
    if (rows.isEmpty) return 1;
    return rows.first['id'] as int;
  }
}
