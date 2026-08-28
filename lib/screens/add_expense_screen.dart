// lib/screens/add_expense_screen.dart
//
// Category and account are now picked from the user's own lists
// (CategoryProvider / AccountProvider) instead of a fixed enum. A "+" chip
// on each row jumps to the New Category / New Wallet screen and returns
// here automatically once saved.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/expense.dart';
import '../providers/account_provider.dart';
import '../providers/category_provider.dart';
import '../providers/expense_provider.dart';
import '../widgets/expense_tile.dart';

class AddExpenseScreen extends StatefulWidget {
  final Expense? existing; // null = add mode, non-null = edit mode

  const AddExpenseScreen({super.key, this.existing});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late final FocusNode _amountFocusNode;

  String? _selectedCategoryId;
  String? _selectedAccountId;
  late DateTime _selectedDate;
  late ExpenseType _type;
  bool _isSaving = false;
  bool _initializedSelections = false;

  bool get isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleController = TextEditingController(text: e?.title ?? '');
    _amountController = TextEditingController(
      text: e != null ? e.amount.toStringAsFixed(0) : '',
    );
    _noteController = TextEditingController(text: e?.note ?? '');
    _amountFocusNode = FocusNode();
    _selectedCategoryId = e?.categoryId;
    _selectedAccountId = e?.accountId;
    _selectedDate = e?.date ?? DateTime.now();
    _type = e?.type ?? ExpenseType.expense;

    // Jump straight into the amount field when adding a new entry.
    // Skipped when editing so we don't yank focus while reviewing one.
    if (!isEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _amountFocusNode.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    _amountFocusNode.dispose();
    super.dispose();
  }

  // Default to the first available category/account once the providers
  // have loaded — can't do this in initState since providers may still be
  // loading from SQLite at that point.
  void _ensureDefaults(CategoryProvider categories, AccountProvider accounts) {
    if (_initializedSelections) return;
    if (!categories.isLoaded || !accounts.isLoaded) return;
    _selectedCategoryId ??= categories.categories.isNotEmpty ? categories.categories.first.id : null;
    _selectedAccountId ??= accounts.accounts.isNotEmpty ? accounts.accounts.first.id : null;
    _initializedSelections = true;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null || _selectedAccountId == null) return;

    setState(() => _isSaving = true);

    final provider = context.read<ExpenseProvider>();
    final amount = double.parse(_amountController.text.replaceAll(',', ''));

    if (isEditing) {
      await provider.updateExpense(widget.existing!.copyWith(
        title: _titleController.text.trim(),
        amount: amount,
        categoryId: _selectedCategoryId,
        accountId: _selectedAccountId,
        date: _selectedDate,
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
        type: _type,
      ));
    } else {
      await provider.addExpense(
        title: _titleController.text.trim(),
        amount: amount,
        categoryId: _selectedCategoryId!,
        accountId: _selectedAccountId!,
        date: _selectedDate,
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
        type: _type,
      );
    }

    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categoryProvider = context.watch<CategoryProvider>();
    final accountProvider = context.watch<AccountProvider>();
    _ensureDefaults(categoryProvider, accountProvider);

    if (!categoryProvider.isLoaded || !accountProvider.isLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Expense' : 'Add Expense'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.pop(),
        ),
        actions: [
          if (isEditing)
            IconButton(
              icon: Icon(Icons.delete_outline, color: theme.colorScheme.error),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete expense?'),
                    content: const Text('This cannot be undone.'),
                    actions: [
                      TextButton(onPressed: () => ctx.pop(false), child: const Text('Cancel')),
                      TextButton(
                        onPressed: () => ctx.pop(true),
                        child: Text('Delete', style: TextStyle(color: theme.colorScheme.error)),
                      ),
                    ],
                  ),
                );
                if (confirm == true && mounted) {
                  await context.read<ExpenseProvider>().deleteExpense(widget.existing!.id);
                  if (mounted) context.pop();
                }
              },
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
              // ── Amount — the hero field ─────────────────────────────────
              Center(
                child: Column(
                  children: [
                    Text('₹', style: theme.textTheme.displayMedium?.copyWith(
                      color: _type == ExpenseType.income ? Colors.green : theme.colorScheme.primary,
                    )),
                    IntrinsicWidth(
                      child: TextFormField(
                        controller: _amountController,
                        focusNode: _amountFocusNode,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.displayLarge?.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                        decoration: const InputDecoration(
                          hintText: '0',
                          border: InputBorder.none,
                          filled: false,
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Enter amount';
                          final n = double.tryParse(v.replaceAll(',', ''));
                          if (n == null || n <= 0) return 'Enter a valid amount';
                          return null;
                        },
                      ),
                    ),
                    const Divider(),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── Expense / Income toggle ─────────────────────────────────
              Center(
                child: SegmentedButton<ExpenseType>(
                  segments: const [
                    ButtonSegment(
                      value: ExpenseType.expense,
                      label: Text('Expense'),
                      icon: Icon(Icons.arrow_upward_rounded, size: 16),
                    ),
                    ButtonSegment(
                      value: ExpenseType.income,
                      label: Text('Income'),
                      icon: Icon(Icons.arrow_downward_rounded, size: 16),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: (s) => setState(() => _type = s.first),
                ),
              ),
              const SizedBox(height: 24),

              // ── Title ────────────────────────────────────────────────────
              _SectionLabel('What was it for?'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'e.g. Lunch with team',
                  prefixIcon: Icon(Icons.edit_note_rounded),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
              ),
              const SizedBox(height: 20),

              // ── Category ─────────────────────────────────────────────────
              _SectionLabel('Category'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ...categoryProvider.categories.map((cat) => CategoryChip(
                        category: cat,
                        selected: _selectedCategoryId == cat.id,
                        onTap: () => setState(() => _selectedCategoryId = cat.id),
                      )),
                  _AddNewChip(
                    label: 'New',
                    onTap: () => context.pushNamed('edit-category'),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Wallet ───────────────────────────────────────────────────
              _SectionLabel('Wallet'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ...accountProvider.accounts.map((acc) => AccountChip(
                        account: acc,
                        selected: _selectedAccountId == acc.id,
                        onTap: () => setState(() => _selectedAccountId = acc.id),
                      )),
                  _AddNewChip(
                    label: 'New',
                    onTap: () => context.pushNamed('edit-account'),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Date ─────────────────────────────────────────────────────
              _SectionLabel('Date'),
              const SizedBox(height: 8),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.colorScheme.outline.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today_rounded, size: 18, color: theme.colorScheme.primary),
                      const SizedBox(width: 12),
                      Text(
                        DateFormat('EEEE, d MMMM yyyy').format(_selectedDate),
                        style: theme.textTheme.bodyLarge,
                      ),
                      const Spacer(),
                      Icon(Icons.chevron_right, color: theme.colorScheme.onSurface.withOpacity(0.4)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // ── Note (optional) ──────────────────────────────────────────
              _SectionLabel('Note (optional)'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _noteController,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Add a note...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 32),

              // ── Save button ───────────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: (_isSaving || _selectedCategoryId == null || _selectedAccountId == null) ? null : _save,
                  child: _isSaving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(isEditing ? 'Save Changes' : 'Add Expense'),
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

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
        letterSpacing: 1,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _AddNewChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _AddNewChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: theme.colorScheme.outline.withOpacity(0.4), style: BorderStyle.solid),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add, size: 14, color: theme.colorScheme.onSurface.withOpacity(0.6)),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface.withOpacity(0.6))),
          ],
        ),
      ),
    );
  }
}