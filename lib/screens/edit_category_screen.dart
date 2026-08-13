// lib/screens/edit_category_screen.dart
//
// Add or edit a single user-defined category: name, icon, color.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/category.dart';
import '../providers/category_provider.dart';
import '../utils/style_options.dart';
import '../widgets/icon_color_picker.dart';

class EditCategoryScreen extends StatefulWidget {
  final ExpenseCategory? existing;

  const EditCategoryScreen({super.key, this.existing});

  @override
  State<EditCategoryScreen> createState() => _EditCategoryScreenState();
}

class _EditCategoryScreenState extends State<EditCategoryScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late String _iconKey;
  late int _colorValue;
  bool _isSaving = false;

  bool get isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final c = widget.existing;
    _nameController = TextEditingController(text: c?.name ?? '');
    _iconKey = c?.iconKey ?? CategoryIcons.options.keys.first;
    _colorValue = c?.colorValue ?? AppPalette.colors.first.value;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final provider = context.read<CategoryProvider>();
    if (isEditing) {
      await provider.updateCategory(widget.existing!.copyWith(
        name: _nameController.text.trim(),
        iconKey: _iconKey,
        colorValue: _colorValue,
      ));
    } else {
      await provider.addCategory(
        name: _nameController.text.trim(),
        iconKey: _iconKey,
        colorValue: _colorValue,
      );
    }

    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete category?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => ctx.pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => ctx.pop(true),
            child: Text('Delete', style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    final error = await context.read<CategoryProvider>().deleteCategory(widget.existing!.id);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    } else {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = Color(_colorValue);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Category' : 'New Category'),
        leading: IconButton(icon: const Icon(Icons.close), onPressed: () => context.pop()),
        actions: [
          if (isEditing)
            IconButton(
              icon: Icon(Icons.delete_outline, color: theme.colorScheme.error),
              onPressed: _delete,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Live preview
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
                  child: Icon(CategoryIcons.byKey(_iconKey), color: color, size: 36),
                ),
              ),
              const SizedBox(height: 24),

              Text('NAME', style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.5), letterSpacing: 1, fontWeight: FontWeight.w600,
              )),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'e.g. Groceries'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
              ),
              const SizedBox(height: 24),

              Text('COLOR', style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.5), letterSpacing: 1, fontWeight: FontWeight.w600,
              )),
              const SizedBox(height: 12),
              ColorSwatchPicker(selectedColor: _colorValue, onSelect: (v) => setState(() => _colorValue = v)),
              const SizedBox(height: 24),

              Text('ICON', style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.5), letterSpacing: 1, fontWeight: FontWeight.w600,
              )),
              const SizedBox(height: 12),
              CategoryIconPicker(selectedIconKey: _iconKey, color: color, onSelect: (v) => setState(() => _iconKey = v)),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(isEditing ? 'Save Changes' : 'Create Category'),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
