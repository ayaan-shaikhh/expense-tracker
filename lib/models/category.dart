// lib/models/category.dart
//
// A user-defined spending category. There is no fixed enum anymore —
// every category in the app (including the starter set) lives in the
// `categories` table and can be renamed, recolored, or deleted.

import 'package:flutter/material.dart';

import '../utils/style_options.dart';
import 'expense.dart';

class ExpenseCategory {
  final String id;
  final String name;
  final String iconKey;
  final int colorValue;

  /// Whether this category is offered for expenses or for income.
  final ExpenseType type;

  const ExpenseCategory({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    this.type = ExpenseType.expense,
  });

  IconData get icon => CategoryIcons.byKey(iconKey);
  Color get color => softCategoryColor(colorValue);

  factory ExpenseCategory.fromRow(Map<String, Object?> row) => ExpenseCategory(
        id: row['id'] as String,
        name: row['name'] as String,
        iconKey: row['icon_key'] as String,
        colorValue: row['color'] as int,
        type: ExpenseType.fromDbValue(row['type'] as String?),
      );

  Map<String, Object?> toRow() => {
        'id': id,
        'name': name,
        'icon_key': iconKey,
        'color': colorValue,
        'type': type.dbValue,
      };

  ExpenseCategory copyWith({String? name, String? iconKey, int? colorValue}) =>
      ExpenseCategory(
        id: id,
        name: name ?? this.name,
        iconKey: iconKey ?? this.iconKey,
        colorValue: colorValue ?? this.colorValue,
        type: type,
      );
}
