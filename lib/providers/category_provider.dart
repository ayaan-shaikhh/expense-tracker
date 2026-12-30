// lib/providers/category_provider.dart
//
// Owns the user's list of categories. Screens read from here instead of a
// static enum; Add Expense, Analytics, and Budget all look up ExpenseCategory
// objects by id through this provider.

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/database_helper.dart';
import '../models/category.dart';
import '../models/expense.dart';

class CategoryProvider extends ChangeNotifier {
  final _uuid = const Uuid();
  final _db = DatabaseHelper.instance;

  List<ExpenseCategory> _categories = [];
  bool _isLoaded = false;

  List<ExpenseCategory> get categories => List.unmodifiable(_categories);
  bool get isLoaded => _isLoaded;

  List<ExpenseCategory> byType(ExpenseType type) =>
      _categories.where((c) => c.type == type).toList();

  ExpenseCategory? byId(String id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Safe fallback for lookups where the category may have been deleted.
  ExpenseCategory fallback(String id) =>
      byId(id) ??
      const ExpenseCategory(
        id: '_deleted',
        name: 'Deleted category',
        iconKey: 'more',
        colorValue: 0xFFB2BEC3,
      );

  Future<void> load() async {
    _categories = await _db.getAllCategories();
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> addCategory({
    required String name,
    required String iconKey,
    required int colorValue,
    ExpenseType type = ExpenseType.expense,
  }) async {
    final category = ExpenseCategory(
      id: _uuid.v4(),
      name: name,
      iconKey: iconKey,
      colorValue: colorValue,
      type: type,
    );
    _categories.add(category);
    notifyListeners();
    await _db.insertCategory(category);
  }

  Future<void> updateCategory(ExpenseCategory updated) async {
    final index = _categories.indexWhere((c) => c.id == updated.id);
    if (index == -1) return;
    _categories[index] = updated;
    notifyListeners();
    await _db.updateCategory(updated);
  }

  /// Returns null on success, or an error message if deletion was blocked
  /// (last remaining category, or still in use by expenses).
  Future<String?> deleteCategory(String id) async {
    final category = byId(id);
    if (category != null && byType(category.type).length <= 1) {
      return 'You need at least one ${category.type.name} category.';
    }
    final expenseCount = await _db.countExpensesForCategory(id);
    if (expenseCount > 0) {
      return 'This category is used by $expenseCount transaction${expenseCount == 1 ? '' : 's'}. Reassign or delete those first.';
    }
    _categories.removeWhere((c) => c.id == id);
    notifyListeners();
    await _db.deleteCategory(id);
    return null;
  }
}
