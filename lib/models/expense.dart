// lib/models/expense.dart
//
// Plain Dart data classes. Category and Account are now foreign keys
// (String ids) pointing at user-defined rows — see category.dart / account.dart —
// instead of a fixed enum.

/// Whether an entry removes money from its wallet (expense) or adds
/// money to it (income).
enum ExpenseType {
  expense,
  income;

  String get dbValue => name;

  static ExpenseType fromDbValue(String? value) =>
      value == 'income' ? ExpenseType.income : ExpenseType.expense;
}

class Expense {
  final String id;
  final String title;
  final double amount;
  final String categoryId;
  final String accountId;
  final DateTime date;
  final String? note;
  final ExpenseType type;

  const Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.categoryId,
    required this.accountId,
    required this.date,
    this.note,
    this.type = ExpenseType.expense,
  });

  bool get isIncome => type == ExpenseType.income;

  /// Signed effect this entry has on its wallet's balance:
  /// positive for income, negative for expenses.
  double get signedAmount => isIncome ? amount : -amount;

  Expense copyWith({
    String? id,
    String? title,
    double? amount,
    String? categoryId,
    String? accountId,
    DateTime? date,
    String? note,
    ExpenseType? type,
  }) => Expense(
    id: id ?? this.id,
    title: title ?? this.title,
    amount: amount ?? this.amount,
    categoryId: categoryId ?? this.categoryId,
    accountId: accountId ?? this.accountId,
    date: date ?? this.date,
    note: note ?? this.note,
    type: type ?? this.type,
  );
}

// ── Budget ────────────────────────────────────────────────────────────────

class CategoryBudget {
  final String categoryId;
  final double limit;

  const CategoryBudget({required this.categoryId, required this.limit});
}
