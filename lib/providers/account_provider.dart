// lib/providers/account_provider.dart
//
// Owns the user's list of wallets/accounts (e.g. "Blue Wallet", "Brown
// Wallet"). Mirrors CategoryProvider's shape exactly.

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/database_helper.dart';
import '../models/account.dart';

class AccountProvider extends ChangeNotifier {
  final _uuid = const Uuid();
  final _db = DatabaseHelper.instance;

  List<Account> _accounts = [];
  bool _isLoaded = false;

  List<Account> get accounts => List.unmodifiable(_accounts);
  bool get isLoaded => _isLoaded;

  Account? byId(String id) {
    for (final a in _accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  Account fallback(String id) =>
      byId(id) ??
      const Account(
        id: '_deleted',
        name: 'Deleted wallet',
        iconKey: 'wallet',
        colorValue: 0xFFB2BEC3,
      );

  Future<void> load() async {
    _accounts = await _db.getAllAccounts();
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> addAccount({
    required String name,
    required String iconKey,
    required int colorValue,
    double balance = 0,
  }) async {
    final account = Account(
      id: _uuid.v4(),
      name: name,
      iconKey: iconKey,
      colorValue: colorValue,
      balance: balance,
    );
    _accounts.add(account);
    notifyListeners();
    await _db.insertAccount(account);
  }

  Future<void> updateAccount(Account updated) async {
    final index = _accounts.indexWhere((a) => a.id == updated.id);
    if (index == -1) return;
    _accounts[index] = updated;
    notifyListeners();
    await _db.updateAccount(updated);
  }

  /// Applies a signed change to a wallet's balance (positive for income,
  /// negative for expenses) and persists the result. Used by
  /// [ExpenseProvider] whenever an expense/income entry is added, edited,
  /// or deleted, so the wallet's balance always reflects its entries.
  Future<void> adjustBalance(String accountId, double delta) async {
    if (delta == 0) return;
    final index = _accounts.indexWhere((a) => a.id == accountId);
    if (index == -1) return;
    final updated = _accounts[index].copyWith(balance: _accounts[index].balance + delta);
    _accounts[index] = updated;
    notifyListeners();
    await _db.updateAccount(updated);
  }

  /// Returns null on success, or an error message if deletion was blocked.
  Future<String?> deleteAccount(String id) async {
    if (_accounts.length <= 1) {
      return 'You need at least one wallet.';
    }
    final expenseCount = await _db.countExpensesForAccount(id);
    if (expenseCount > 0) {
      return 'This wallet has $expenseCount expense${expenseCount == 1 ? '' : 's'}. Reassign or delete those first.';
    }
    if (await _db.countLoansForAccount(id) > 0) {
      return 'This wallet is used by loans or repayments in People.';
    }
    _accounts.removeWhere((a) => a.id == id);
    notifyListeners();
    await _db.deleteAccount(id);
    return null;
  }
}
