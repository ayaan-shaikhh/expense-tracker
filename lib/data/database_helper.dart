// lib/data/database_helper.dart
//
// SQLite persistence layer using sqflite.
// Five tables now: expenses, categories, accounts, category_budgets, settings.
// categories/accounts are fully user-managed — created, renamed, recolored,
// and deleted from the Manage Categories / Manage Accounts screens.

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/account.dart';
import '../models/category.dart';
import '../models/expense.dart';

class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static const _dbName = 'expense_tracker.db';
  static const _dbVersion = 5;

  static const tableExpenses = 'expenses';
  static const tableBudgets = 'category_budgets';
  static const tableSettings = 'settings';
  static const tableCategories = 'categories';
  static const tableAccounts = 'accounts';

  Database? _db;

  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await _createSchema(db);
        await _seedDefaults(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // From v3 on, upgrades only add things and keep all data.
        if (oldVersion >= 3) {
          if (oldVersion < 4) {
            await db.execute(
              "ALTER TABLE $tableCategories ADD COLUMN type TEXT NOT NULL DEFAULT 'expense'",
            );
            await _seedIncomeCategories(db);
          }
          await _createPeopleTables(db);
          return;
        }
        // There is no real user data at these unreleased schema versions,
        // so we rebuild cleanly rather than writing one-off migrations.
        await db.execute('DROP TABLE IF EXISTS $tableExpenses');
        await db.execute('DROP TABLE IF EXISTS $tableBudgets');
        await db.execute('DROP TABLE IF EXISTS $tableCategories');
        await db.execute('DROP TABLE IF EXISTS $tableAccounts');
        await db.execute('DROP TABLE IF EXISTS $tableSettings');
        await _createSchema(db);
        await _seedDefaults(db);
      },
    );
  }

  Future<void> _createPeopleTables(Database db) async {
    await db.execute('CREATE TABLE people (id TEXT PRIMARY KEY, name TEXT NOT NULL, notes TEXT, archived INTEGER NOT NULL DEFAULT 0)');
    await db.execute('CREATE TABLE loans (id TEXT PRIMARY KEY, person_id TEXT NOT NULL, type TEXT NOT NULL, amount INTEGER NOT NULL, wallet_id TEXT NOT NULL, description TEXT NOT NULL, date TEXT NOT NULL, due_date TEXT, notes TEXT)');
    await db.execute('CREATE TABLE repayments (id TEXT PRIMARY KEY, loan_id TEXT NOT NULL, amount INTEGER NOT NULL, wallet_id TEXT NOT NULL, date TEXT NOT NULL, note TEXT)');
  }

  Future<void> _createSchema(Database db) async {
    await _createPeopleTables(db);
    await db.execute('''
      CREATE TABLE $tableCategories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        color INTEGER NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        type TEXT NOT NULL DEFAULT 'expense'
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableAccounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        color INTEGER NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        balance REAL NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableExpenses (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        category_id TEXT NOT NULL,
        account_id TEXT NOT NULL,
        date TEXT NOT NULL,
        note TEXT,
        type TEXT NOT NULL DEFAULT 'expense'
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableBudgets (
        category_id TEXT PRIMARY KEY,
        limit_amount REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableSettings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute('CREATE INDEX idx_expenses_date ON $tableExpenses(date)');
    await db.execute('CREATE INDEX idx_expenses_category ON $tableExpenses(category_id)');
    await db.execute('CREATE INDEX idx_expenses_account ON $tableExpenses(account_id)');
  }

  /// First-launch starting point only — NOT sample transactions.
  /// A handful of common categories and one wallet ("Cash") so the Add
  /// Expense screen isn't a dead end on day one. Every one of these is
  /// just a normal row: rename, recolor, or delete any of them freely.
  /// No expenses are ever seeded.
  Future<void> _seedDefaults(Database db) async {
    const defaultCategories = [
      {'id': 'cat_food', 'name': 'Food & Dining', 'icon_key': 'restaurant', 'color': 0xFFFF6B6B},
      {'id': 'cat_transport', 'name': 'Transport', 'icon_key': 'car', 'color': 0xFF4ECDC4},
      {'id': 'cat_shopping', 'name': 'Shopping', 'icon_key': 'bag', 'color': 0xFF45B7D1},
      {'id': 'cat_bills', 'name': 'Bills & Utilities', 'icon_key': 'receipt', 'color': 0xFFFF9F43},
      {'id': 'cat_health', 'name': 'Health', 'icon_key': 'heart', 'color': 0xFF96CEB4},
      {'id': 'cat_entertainment', 'name': 'Entertainment', 'icon_key': 'movie', 'color': 0xFFFFCC02},
      {'id': 'cat_other', 'name': 'Other', 'icon_key': 'more', 'color': 0xFFB2BEC3},
    ];
    for (var i = 0; i < defaultCategories.length; i++) {
      await db.insert(tableCategories, {...defaultCategories[i], 'sort_order': i});
    }

    await _seedIncomeCategories(db);

    await db.insert(tableAccounts, {
      'id': 'acc_cash',
      'name': 'Cash',
      'icon_key': 'cash',
      'color': 0xFF6C63FF,
      'sort_order': 0,
      'balance': 0,
    });
  }

  Future<void> _seedIncomeCategories(Database db) async {
    const incomeCategories = [
      {'id': 'inc_salary', 'name': 'Salary', 'icon_key': 'work', 'color': 0xFF00B894},
      {'id': 'inc_business', 'name': 'Business & Freelance', 'icon_key': 'money', 'color': 0xFF0984E3},
      {'id': 'inc_investment', 'name': 'Investments', 'icon_key': 'growth', 'color': 0xFF6C5CE7},
      {'id': 'inc_rent', 'name': 'Rental Income', 'icon_key': 'home', 'color': 0xFFFF9F43},
      {'id': 'inc_gift', 'name': 'Gifts', 'icon_key': 'gift', 'color': 0xFFFD79A8},
      {'id': 'inc_other', 'name': 'Other Income', 'icon_key': 'more', 'color': 0xFFB2BEC3},
    ];
    for (var i = 0; i < incomeCategories.length; i++) {
      await db.insert(tableCategories, {
        ...incomeCategories[i],
        'sort_order': 100 + i,
        'type': 'income',
      });
    }
  }

  // ── Expenses ─────────────────────────────────────────────────────────────

  Future<List<Expense>> getAllExpenses() async {
    final db = await database;
    final rows = await db.query(tableExpenses, orderBy: 'date DESC');
    return rows.map(_expenseFromRow).toList();
  }

  Future<void> insertExpense(Expense e) async {
    final db = await database;
    await db.insert(
      tableExpenses,
      _expenseToRow(e),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateExpense(Expense e) async {
    final db = await database;
    await db.update(
      tableExpenses,
      _expenseToRow(e),
      where: 'id = ?',
      whereArgs: [e.id],
    );
  }

  Future<void> deleteExpense(String id) async {
    final db = await database;
    await db.delete(tableExpenses, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> countExpensesForCategory(String categoryId) async {
    final db = await database;
    final result = Sqflite.firstIntValue(await db.rawQuery(
      'SELECT COUNT(*) FROM $tableExpenses WHERE category_id = ?',
      [categoryId],
    ));
    return result ?? 0;
  }

  Future<int> countExpensesForAccount(String accountId) async {
    final db = await database;
    final result = Sqflite.firstIntValue(await db.rawQuery(
      'SELECT COUNT(*) FROM $tableExpenses WHERE account_id = ?',
      [accountId],
    ));
    return result ?? 0;
  }

  Map<String, Object?> _expenseToRow(Expense e) => {
        'id': e.id,
        'title': e.title,
        'amount': e.amount,
        'category_id': e.categoryId,
        'account_id': e.accountId,
        'date': e.date.toIso8601String(),
        'note': e.note,
        'type': e.type.dbValue,
      };

  Expense _expenseFromRow(Map<String, Object?> row) => Expense(
        id: row['id'] as String,
        title: row['title'] as String,
        amount: (row['amount'] as num).toDouble(),
        categoryId: row['category_id'] as String,
        accountId: row['account_id'] as String,
        date: DateTime.parse(row['date'] as String),
        note: row['note'] as String?,
        type: ExpenseType.fromDbValue(row['type'] as String?),
      );

  Future<int> countLoansForAccount(String accountId) async {
    final db = await database;
    return Sqflite.firstIntValue(await db.rawQuery(
          'SELECT (SELECT COUNT(*) FROM loans WHERE wallet_id = ?) + (SELECT COUNT(*) FROM repayments WHERE wallet_id = ?)',
          [accountId, accountId],
        )) ??
        0;
  }

  // ── Categories ───────────────────────────────────────────────────────────

  Future<List<ExpenseCategory>> getAllCategories() async {
    final db = await database;
    final rows = await db.query(tableCategories, orderBy: 'sort_order ASC');
    return rows.map(ExpenseCategory.fromRow).toList();
  }

  Future<void> insertCategory(ExpenseCategory c) async {
    final db = await database;
    final maxOrder = Sqflite.firstIntValue(
      await db.rawQuery('SELECT MAX(sort_order) FROM $tableCategories'),
    ) ?? -1;
    await db.insert(
      tableCategories,
      {...c.toRow(), 'sort_order': maxOrder + 1},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateCategory(ExpenseCategory c) async {
    final db = await database;
    await db.update(tableCategories, c.toRow(), where: 'id = ?', whereArgs: [c.id]);
  }

  Future<void> deleteCategory(String id) async {
    final db = await database;
    await db.delete(tableCategories, where: 'id = ?', whereArgs: [id]);
    await db.delete(tableBudgets, where: 'category_id = ?', whereArgs: [id]);
  }

  // ── Accounts ─────────────────────────────────────────────────────────────

  Future<List<Account>> getAllAccounts() async {
    final db = await database;
    final rows = await db.query(tableAccounts, orderBy: 'sort_order ASC');
    return rows.map(Account.fromRow).toList();
  }

  Future<void> insertAccount(Account a) async {
    final db = await database;
    final maxOrder = Sqflite.firstIntValue(
      await db.rawQuery('SELECT MAX(sort_order) FROM $tableAccounts'),
    ) ?? -1;
    await db.insert(
      tableAccounts,
      {...a.toRow(), 'sort_order': maxOrder + 1},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateAccount(Account a) async {
    final db = await database;
    await db.update(tableAccounts, a.toRow(), where: 'id = ?', whereArgs: [a.id]);
  }

  Future<void> deleteAccount(String id) async {
    final db = await database;
    await db.delete(tableAccounts, where: 'id = ?', whereArgs: [id]);
  }

  // ── Category budgets ─────────────────────────────────────────────────────

  Future<Map<String, double>> getAllBudgets() async {
    final db = await database;
    final rows = await db.query(tableBudgets);
    return {
      for (final row in rows)
        row['category_id'] as String: (row['limit_amount'] as num).toDouble(),
    };
  }

  Future<void> setBudget(String categoryId, double limit) async {
    final db = await database;
    await db.insert(
      tableBudgets,
      {'category_id': categoryId, 'limit_amount': limit},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteBudget(String categoryId) async {
    final db = await database;
    await db.delete(tableBudgets, where: 'category_id = ?', whereArgs: [categoryId]);
  }

  // ── Settings (key/value, e.g. monthly budget) ───────────────────────────

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query(tableSettings, where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      tableSettings,
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
