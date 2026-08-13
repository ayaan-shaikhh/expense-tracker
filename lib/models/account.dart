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

  const Account({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
  });

  IconData get icon => AccountIcons.byKey(iconKey);
  Color get color => Color(colorValue);

  factory Account.fromRow(Map<String, Object?> row) => Account(
        id: row['id'] as String,
        name: row['name'] as String,
        iconKey: row['icon_key'] as String,
        colorValue: row['color'] as int,
      );

  Map<String, Object?> toRow() => {
        'id': id,
        'name': name,
        'icon_key': iconKey,
        'color': colorValue,
      };

  Account copyWith({String? name, String? iconKey, int? colorValue}) => Account(
        id: id,
        name: name ?? this.name,
        iconKey: iconKey ?? this.iconKey,
        colorValue: colorValue ?? this.colorValue,
      );
}
