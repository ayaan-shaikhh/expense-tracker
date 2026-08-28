// lib/providers/expense_provider.dart
//
// State lives here — in a ChangeNotifier (provider pattern).
// Widgets are DUMB: they only read from here and call methods.
//
// Category and account are now String ids (foreign keys into the
// categories/accounts tables owned by CategoryProvider/AccountProvider)
// rather than a fixed enum.
//
// PERSISTENCE: backed by a local SQLite database (sqflite) via DatabaseHelper.

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/database_helper.dart';
import '../models/expense.dart';
import 'account_provider.dart';

class ExpenseProvider extends ChangeNotifier {
  static const _monthlyBudgetKey = 'monthly_budget_v1';

  final _uuid = const Uuid();
  final _db = DatabaseHelper.instance;

  // Set via ChangeNotifierProxyProvider in main.dart so every add/edit/
  // delete of an expense or income entry can keep the owning wallet's
  // balance in sync.
  AccountProvider? _accountProvider;

  void attachAccountProvider(AccountProvider accountProvider) {
    _accountProvider = accountProvider;
  }

  List<Expense> _expenses = [];
  Map<String, double> _categoryBudgets = {};
  double _monthlyBudget = 30000; // ₹30,000 default
  bool _isLoaded = false;

  // ── Getters ──────────────────────────────────────────────────────────────

  List<Expense> get expenses => List.unmodifiable(_expenses);
  Map<String, double> get categoryBudgets => Map.unmodifiable(_categoryBudgets);
  double get monthlyBudget => _monthlyBudget;
  bool get isLoaded => _isLoaded;

  /// All expenses for a given month/year, optionally filtered to one account.
  List<Expense> expensesForMonth(int year, int month, {String? accountId}) {
    return _expenses
        .where((e) =>
            e.date.year == year &&
            e.date.month == month &&
            (accountId == null || e.accountId == accountId))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Total spent (expense entries only) in a month, optionally filtered
  /// to one account. Income entries don't count as "spend".
  double totalForMonth(int year, int month, {String? accountId}) {
    return expensesForMonth(year, month, accountId: accountId)
        .where((e) => !e.isIncome)
        .fold(0, (sum, e) => sum + e.amount);
  }

  /// Total income received in a month, optionally filtered to one account.
  double incomeForMonth(int year, int month, {String? accountId}) {
    return expensesForMonth(year, month, accountId: accountId)
        .where((e) => e.isIncome)
        .fold(0, (sum, e) => sum + e.amount);
  }

  /// Spending grouped by category id for a month (expense entries only).
  Map<String, double> categoryTotalsForMonth(int year, int month, {String? accountId}) {
    final result = <String, double>{};
    for (final e in expensesForMonth(year, month, accountId: accountId)) {
      if (e.isIncome) continue;
      result[e.categoryId] = (result[e.categoryId] ?? 0) + e.amount;
    }
    return result;
  }

  /// Spending grouped by account id for a month (expense entries only,
  /// for the accounts overview's "spent this month" line).
  Map<String, double> accountTotalsForMonth(int year, int month) {
    final result = <String, double>{};
    for (final e in expensesForMonth(year, month)) {
      if (e.isIncome) continue;
      result[e.accountId] = (result[e.accountId] ?? 0) + e.amount;
    }
    return result;
  }

  /// Monthly totals for the past N months (for bar chart)
  List<MonthlyTotal> monthlyTotals({int count = 6}) {
    final now = DateTime.now();
    return List.generate(count, (i) {
      final month = DateTime(now.year, now.month - (count - 1 - i));
      return MonthlyTotal(
        year: month.year,
        month: month.month,
        total: totalForMonth(month.year, month.month),
      );
    });
  }

  /// Budget remaining for a category this month
  double? budgetRemainingFor(String categoryId, int year, int month) {
    final limit = _categoryBudgets[categoryId];
    if (limit == null) return null;
    final spent = categoryTotalsForMonth(year, month)[categoryId] ?? 0;
    return limit - spent;
  }

  /// Whether monthly budget warning should show (>80% spent)
  bool get showMonthlyWarning {
    final now = DateTime.now();
    final spent = totalForMonth(now.year, now.month);
    return _monthlyBudget > 0 && spent / _monthlyBudget >= 0.8;
  }

  /// Category ids exceeding their budget this month
  List<String> get exceededCategories {
    final now = DateTime.now();
    final totals = categoryTotalsForMonth(now.year, now.month);
    return _categoryBudgets.entries
      .where((e) => (totals[e.key] ?? 0) >= e.value)
      .map((e) => e.key)
      .toList();
  }

  // ── Mutations ────────────────────────────────────────────────────────────

  Future<void> addExpense({
    required String title,
    required double amount,
    required String categoryId,
    required String accountId,
    required DateTime date,
    String? note,
    ExpenseType type = ExpenseType.expense,
  }) async {
    final expense = Expense(
      id: _uuid.v4(),
      title: title,
      amount: amount,
      categoryId: categoryId,
      accountId: accountId,
      date: date,
      note: note,
      type: type,
    );
    _expenses.add(expense);
    notifyListeners(); // ← triggers rebuild of all listening widgets
    await _db.insertExpense(expense);
    await _accountProvider?.adjustBalance(expense.accountId, expense.signedAmount);
  }

  Future<void> updateExpense(Expense updated) async {
    final index = _expenses.indexWhere((e) => e.id == updated.id);
    if (index == -1) return;
    final previous = _expenses[index];
    _expenses[index] = updated;
    notifyListeners();
    await _db.updateExpense(updated);

    // Undo the old entry's effect on its wallet, then apply the new one —
    // handles amount/type/account all changing at once (e.g. moving an
    // expense from one wallet to another, or flipping it to income).
    if (previous.accountId == updated.accountId) {
      final delta = updated.signedAmount - previous.signedAmount;
      await _accountProvider?.adjustBalance(updated.accountId, delta);
    } else {
      await _accountProvider?.adjustBalance(previous.accountId, -previous.signedAmount);
      await _accountProvider?.adjustBalance(updated.accountId, updated.signedAmount);
    }
  }

  Future<void> deleteExpense(String id) async {
    final index = _expenses.indexWhere((e) => e.id == id);
    if (index == -1) return;
    final removed = _expenses[index];
    _expenses.removeAt(index);
    notifyListeners();
    await _db.deleteExpense(id);
    await _accountProvider?.adjustBalance(removed.accountId, -removed.signedAmount);
  }

  Future<void> setMonthlyBudget(double amount) async {
    _monthlyBudget = amount;
    notifyListeners();
    await _db.setSetting(_monthlyBudgetKey, amount.toString());
  }

  Future<void> setCategoryBudget(String categoryId, double limit) async {
    _categoryBudgets[categoryId] = limit;
    notifyListeners();
    await _db.setBudget(categoryId, limit);
  }

  Future<void> removeCategoryBudget(String categoryId) async {
    _categoryBudgets.remove(categoryId);
    notifyListeners();
    await _db.deleteBudget(categoryId);
  }

  // ── Persistence (SQLite via DatabaseHelper) ────────────────────────────────

  Future<void> load() async {
    _expenses = await _db.getAllExpenses();
    _categoryBudgets = await _db.getAllBudgets();

    final rawMonthlyBudget = await _db.getSetting(_monthlyBudgetKey);
    _monthlyBudget = rawMonthlyBudget != null ? double.parse(rawMonthlyBudget) : 30000;

    _isLoaded = true;
    notifyListeners();
  }

}

// Simple data class for monthly chart data
class MonthlyTotal {
  final int year;
  final int month;
  final double total;
  const MonthlyTotal({required this.year, required this.month, required this.total});
}
