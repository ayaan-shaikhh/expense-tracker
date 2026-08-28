// lib/screens/edit_account_screen.dart
//
// Add or edit a single wallet/account: name, icon, color.
// Mirrors edit_category_screen.dart exactly, one model swapped for another.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/account.dart';
import '../providers/account_provider.dart';
import '../utils/style_options.dart';
import '../widgets/icon_color_picker.dart';

class EditAccountScreen extends StatefulWidget {
  final Account? existing;

  const EditAccountScreen({super.key, this.existing});

  @override
  State<EditAccountScreen> createState() => _EditAccountScreenState();
}

class _EditAccountScreenState extends State<EditAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _balanceController;
  late String _iconKey;
  late int _colorValue;
  bool _isSaving = false;

  bool get isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final a = widget.existing;
    _nameController = TextEditingController(text: a?.name ?? '');
    _balanceController = TextEditingController(
      text: a != null ? _trimZeros(a.balance) : '',
    );
    _iconKey = a?.iconKey ?? AccountIcons.options.keys.first;
    _colorValue = a?.colorValue ?? AppPalette.colors.first.value;
  }

  static String _trimZeros(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toString();

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final provider = context.read<AccountProvider>();
    final balanceText = _balanceController.text.trim().replaceAll(',', '');
    final balance = balanceText.isEmpty ? 0.0 : double.parse(balanceText);

    if (isEditing) {
      await provider.updateAccount(widget.existing!.copyWith(
        name: _nameController.text.trim(),
        iconKey: _iconKey,
        colorValue: _colorValue,
        balance: balance,
      ));
    } else {
      await provider.addAccount(
        name: _nameController.text.trim(),
        iconKey: _iconKey,
        colorValue: _colorValue,
        balance: balance,
      );
    }

    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete wallet?'),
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

    final error = await context.read<AccountProvider>().deleteAccount(widget.existing!.id);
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
        title: Text(isEditing ? 'Edit Wallet' : 'New Wallet'),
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
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
                  child: Icon(AccountIcons.byKey(_iconKey), color: color, size: 36),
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
                decoration: const InputDecoration(hintText: 'e.g. Blue Wallet'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
              ),
              const SizedBox(height: 24),

              Text(isEditing ? 'BALANCE' : 'STARTING BALANCE', style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.5), letterSpacing: 1, fontWeight: FontWeight.w600,
              )),
              const SizedBox(height: 8),
              TextFormField(
                controller: _balanceController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(hintText: '0', prefixText: '₹ '),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  if (double.tryParse(v.trim().replaceAll(',', '')) == null) return 'Enter a valid amount';
                  return null;
                },
              ),
              if (isEditing) ...[
                const SizedBox(height: 6),
                Text(
                  'Adding or editing expenses/income in this wallet updates this automatically.',
                  style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.4)),
                ),
              ],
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
              AccountIconPicker(selectedIconKey: _iconKey, color: color, onSelect: (v) => setState(() => _iconKey = v)),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(isEditing ? 'Save Changes' : 'Create Wallet'),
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
