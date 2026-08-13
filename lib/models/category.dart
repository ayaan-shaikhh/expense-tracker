// lib/models/category.dart
//
// A user-defined spending category. There is no fixed enum anymore —
// every category in the app (including the starter set) lives in the
// `categories` table and can be renamed, recolored, or deleted.

import 'package:flutter/material.dart';

import '../utils/style_options.dart';

class ExpenseCategory {
  final String id;
  final String name;
  final String iconKey;
  final int colorValue;

  const ExpenseCategory({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
  });

  IconData get icon => CategoryIcons.byKey(iconKey);
  Color get color => Color(colorValue);

  factory ExpenseCategory.fromRow(Map<String, Object?> row) => ExpenseCategory(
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

  ExpenseCategory copyWith({String? name, String? iconKey, int? colorValue}) =>
      ExpenseCategory(
        id: id,
        name: name ?? this.name,
        iconKey: iconKey ?? this.iconKey,
        colorValue: colorValue ?? this.colorValue,
      );
}
