// People, loans and repayments. Money is stored as whole paise.
// Every change writes the record and the wallet balance in one transaction.
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../data/database_helper.dart';
import 'account_provider.dart';

class Person {
  final String id, name, notes;
  final bool archived;
  Person(Map<String, Object?> r)
      : id = r['id'] as String,
        name = r['name'] as String,
        notes = (r['notes'] as String?) ?? '',
        archived = r['archived'] == 1;
}

class Loan {
  final String id, personId, walletId, description, notes;
  final bool lent;
  final int amount;
  final DateTime date;
  final DateTime? dueDate;
  Loan(Map<String, Object?> r)
      : id = r['id'] as String,
        personId = r['person_id'] as String,
        walletId = r['wallet_id'] as String,
        description = r['description'] as String,
        notes = (r['notes'] as String?) ?? '',
        lent = r['type'] == 'lent',
        amount = r['amount'] as int,
        date = DateTime.parse(r['date'] as String),
        dueDate = r['due_date'] == null ? null : DateTime.parse(r['due_date'] as String);
}

class Repayment {
  final String id, loanId, walletId, note;
  final int amount;
  final DateTime date;
  Repayment(Map<String, Object?> r)
      : id = r['id'] as String,
        loanId = r['loan_id'] as String,
        walletId = r['wallet_id'] as String,
        note = (r['note'] as String?) ?? '',
        amount = r['amount'] as int,
        date = DateTime.parse(r['date'] as String);
}

class PeopleProvider extends ChangeNotifier {
  final _uuid = const Uuid();
  AccountProvider? accounts;

  List<Person> people = [];
  List<Loan> loans = [];
  List<Repayment> repayments = [];
  bool isLoaded = false;

  Future<void> load() async {
    final db = await DatabaseHelper.instance.database;
    people = (await db.query('people', orderBy: 'name COLLATE NOCASE')).map(Person.new).toList();
    loans = (await db.query('loans', orderBy: 'date DESC')).map(Loan.new).toList();
    repayments = (await db.query('repayments', orderBy: 'date DESC')).map(Repayment.new).toList();
    isLoaded = true;
    notifyListeners();
  }

  List<Loan> loansOf(String personId) => loans.where((l) => l.personId == personId).toList();
  List<Repayment> repaymentsOf(String loanId) => repayments.where((r) => r.loanId == loanId).toList();
  int repaid(String loanId) => repaymentsOf(loanId).fold(0, (s, r) => s + r.amount);
  int remaining(Loan l) => l.amount - repaid(l.id);

  /// Totals for one direction; personId null means everyone.
  int original(bool lent, [String? personId]) => loans
      .where((l) => l.lent == lent && (personId == null || l.personId == personId))
      .fold(0, (s, l) => s + l.amount);
  int outstanding(bool lent, [String? personId]) => loans
      .where((l) => l.lent == lent && (personId == null || l.personId == personId))
      .fold(0, (s, l) => s + remaining(l));

  Future<void> savePerson(String? id, String name, String notes) async {
    final db = await DatabaseHelper.instance.database;
    final row = {'name': name, 'notes': notes};
    if (id == null) {
      await db.insert('people', {'id': _uuid.v4(), ...row});
    } else {
      await db.update('people', row, where: 'id = ?', whereArgs: [id]);
    }
    await load();
  }

  /// Deletes a person with no history, otherwise archives a settled one.
  Future<String?> removePerson(String id) async {
    final db = await DatabaseHelper.instance.database;
    if (loansOf(id).isEmpty) {
      await db.delete('people', where: 'id = ?', whereArgs: [id]);
    } else if (outstanding(true, id) == 0 && outstanding(false, id) == 0) {
      await db.update('people', {'archived': 1}, where: 'id = ?', whereArgs: [id]);
    } else {
      return 'Settle all balances before archiving this person.';
    }
    await load();
    return null;
  }

  Future<void> _move(Transaction txn, String walletId, int paise) => txn.rawUpdate(
      'UPDATE accounts SET balance = balance + ? WHERE id = ?', [paise / 100, walletId]);

  Future<void> _commit(Future<void> Function(Transaction) work) async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction(work);
    await load();
    await accounts?.load();
  }

  Future<String?> saveLoan({
    Loan? old,
    required String personId,
    required bool lent,
    required int amount,
    required String walletId,
    required String description,
    required DateTime date,
    DateTime? dueDate,
    required String notes,
  }) async {
    if (old != null) {
      final paid = repaymentsOf(old.id);
      if (amount < repaid(old.id)) return 'Amount cannot be less than what is already repaid.';
      if (paid.isNotEmpty && lent != old.lent) return 'Type cannot change once repayments exist.';
      if (paid.any((r) => r.date.isBefore(date))) return 'Date cannot be after an existing repayment.';
    }
    final row = {
      'person_id': personId,
      'type': lent ? 'lent' : 'borrowed',
      'amount': amount,
      'wallet_id': walletId,
      'description': description,
      'date': date.toIso8601String(),
      'due_date': dueDate?.toIso8601String(),
      'notes': notes,
    };
    await _commit((txn) async {
      if (old == null) {
        await txn.insert('loans', {'id': _uuid.v4(), ...row});
        await txn.update('people', {'archived': 0}, where: 'id = ?', whereArgs: [personId]);
      } else {
        await _move(txn, old.walletId, old.lent ? old.amount : -old.amount);
        await txn.update('loans', row, where: 'id = ?', whereArgs: [old.id]);
      }
      await _move(txn, walletId, lent ? -amount : amount);
    });
    return null;
  }

  Future<void> deleteLoan(Loan l) => _commit((txn) async {
        for (final r in repaymentsOf(l.id)) {
          await _move(txn, r.walletId, l.lent ? -r.amount : r.amount);
        }
        await _move(txn, l.walletId, l.lent ? l.amount : -l.amount);
        await txn.delete('repayments', where: 'loan_id = ?', whereArgs: [l.id]);
        await txn.delete('loans', where: 'id = ?', whereArgs: [l.id]);
      });

  Future<String?> saveRepayment(Loan l,
      {Repayment? old, required int amount, required String walletId, required DateTime date, required String note}) async {
    if (amount > remaining(l) + (old?.amount ?? 0)) return 'That is more than the outstanding amount.';
    final row = {
      'loan_id': l.id,
      'amount': amount,
      'wallet_id': walletId,
      'date': date.toIso8601String(),
      'note': note,
    };
    await _commit((txn) async {
      if (old == null) {
        await txn.insert('repayments', {'id': _uuid.v4(), ...row});
      } else {
        await _move(txn, old.walletId, l.lent ? -old.amount : old.amount);
        await txn.update('repayments', row, where: 'id = ?', whereArgs: [old.id]);
      }
      await _move(txn, walletId, l.lent ? amount : -amount);
    });
    return null;
  }

  Future<void> deleteRepayment(Loan l, Repayment r) => _commit((txn) async {
        await _move(txn, r.walletId, l.lent ? -r.amount : r.amount);
        await txn.delete('repayments', where: 'id = ?', whereArgs: [r.id]);
      });
}
