// lib/models/account.dart
//
// A user-defined wallet/account (e.g. "Blue Wallet", "Brown Wallet",
// "HDFC Card"). Every expense belongs to exactly one account, which lets
// spending be viewed as a whole or filtered down to a single wallet.

import 'package:flutter/material.dart';

import '../utils/style_options.dart';

class Account {
  final String id;
  final String name;
  final String iconKey;
  final int colorValue;
  /// Current balance held in this wallet. Set by the user when the wallet
  /// is created (as a starting balance) and then kept up to date
  /// automatically: expenses subtract from it, income adds to it.
  final double balance;

  const Account({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    this.balance = 0,
  });

  IconData get icon => AccountIcons.byKey(iconKey);
  Color get color => Color(colorValue);

  factory Account.fromRow(Map<String, Object?> row) => Account(
        id: row['id'] as String,
        name: row['name'] as String,
        iconKey: row['icon_key'] as String,
        colorValue: row['color'] as int,
        balance: (row['balance'] as num?)?.toDouble() ?? 0,
      );

  Map<String, Object?> toRow() => {
        'id': id,
        'name': name,
        'icon_key': iconKey,
        'color': colorValue,
        'balance': balance,
      };

  Account copyWith({String? name, String? iconKey, int? colorValue, double? balance}) => Account(
        id: id,
        name: name ?? this.name,
        iconKey: iconKey ?? this.iconKey,
        colorValue: colorValue ?? this.colorValue,
        balance: balance ?? this.balance,
      );
}
