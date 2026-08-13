// lib/widgets/icon_color_picker.dart
//
// Reusable grid pickers used by both "New/Edit Category" and
// "New/Edit Wallet" screens: a color swatch grid and an icon grid,
// wired together with a live preview badge.

import 'package:flutter/material.dart';

import '../utils/style_options.dart';

class ColorSwatchPicker extends StatelessWidget {
  final int selectedColor;
  final ValueChanged<int> onSelect;

  const ColorSwatchPicker({super.key, required this.selectedColor, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: AppPalette.colors.map((color) {
        final value = color.value;
        final selected = value == selectedColor;
        return GestureDetector(
          onTap: () => onSelect(value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: selected
                  ? Border.all(color: Theme.of(context).colorScheme.onSurface, width: 2.5)
                  : null,
              boxShadow: selected
                  ? [BoxShadow(color: color.withOpacity(0.5), blurRadius: 8, spreadRadius: 1)]
                  : null,
            ),
            child: selected ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
          ),
        );
      }).toList(),
    );
  }
}

class CategoryIconPicker extends StatelessWidget {
  final String selectedIconKey;
  final Color color;
  final ValueChanged<String> onSelect;

  const CategoryIconPicker({
    super.key,
    required this.selectedIconKey,
    required this.color,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: CategoryIcons.options.entries.map((entry) {
        final selected = entry.key == selectedIconKey;
        return GestureDetector(
          onTap: () => onSelect(entry.key),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: selected ? color : color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(entry.value, color: selected ? Colors.white : color, size: 22),
          ),
        );
      }).toList(),
    );
  }
}

class AccountIconPicker extends StatelessWidget {
  final String selectedIconKey;
  final Color color;
  final ValueChanged<String> onSelect;

  const AccountIconPicker({
    super.key,
    required this.selectedIconKey,
    required this.color,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: AccountIcons.options.entries.map((entry) {
        final selected = entry.key == selectedIconKey;
        return GestureDetector(
          onTap: () => onSelect(entry.key),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: selected ? color : color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(entry.value, color: selected ? Colors.white : color, size: 22),
          ),
        );
      }).toList(),
    );
  }
}
