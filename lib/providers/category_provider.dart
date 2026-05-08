import 'package:flutter/material.dart';
import '../data/models/category.dart';
import '../data/repositories/category_repository.dart';

class CategoryProvider extends ChangeNotifier {
  final CategoryRepository _repo;
  CategoryProvider(this._repo);

  List<Category> _categories = [];
  List<Category> get categories => List.unmodifiable(_categories);

  Category? findById(int id) {
    try {
      return _categories.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  Category get others {
    try {
      return _categories.firstWhere((c) => c.name == 'Others');
    } catch (_) {
      return Category(
          name: 'Others',
          icon: const IconData(0xe5d3, fontFamily: 'MaterialIcons'),
          color: Colors.grey);
    }
  }

  Future<void> load() async {
    _categories = await _repo.getAll();
    notifyListeners();
  }

  Future<void> add(Category category) async {
    final id = await _repo.insert(category);
    _categories.add(category.copyWith(id: id));
    notifyListeners();
  }

  Future<void> update(Category category) async {
    await _repo.update(category);
    final idx = _categories.indexWhere((c) => c.id == category.id);
    if (idx >= 0) _categories[idx] = category;
    notifyListeners();
  }

  Future<void> delete(int id) async {
    await _repo.delete(id);
    _categories.removeWhere((c) => c.id == id);
    notifyListeners();
  }
}
