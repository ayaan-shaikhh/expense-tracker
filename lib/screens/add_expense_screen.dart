// lib/screens/add_expense_screen.dart
//
// Category and account are now picked from the user's own lists
// (CategoryProvider / AccountProvider) instead of a fixed enum. A "+" chip
// on each row jumps to the New Category / New Wallet screen and returns
// here automatically once saved.

import '../widgets/common.dart';
import '../theme/app_theme.dart';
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
    final options = categories.byType(_type);
    if (_selectedCategoryId == null) {
      _selectedCategoryId = options.isNotEmpty ? options.first.id : null;
    } else if (categories.byId(_selectedCategoryId!)?.type != _type) {
      // Older income entries used expense categories: ask for a new pick.
      _selectedCategoryId = null;
    }
    _selectedAccountId ??= accounts.accounts.isNotEmpty ? accounts.accounts.first.id : null;
    _initializedSelections = true;
  }

  Future<void> _pickDate() async {
    // Otherwise focus returns to the amount field when the dialog closes,
    // reopening the keyboard and scrolling back to the top.
    FocusManager.instance.primaryFocus?.unfocus();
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
        title: Text('${isEditing ? 'Edit' : 'Add'} ${_type == ExpenseType.income ? 'Income' : 'Expense'}'),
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

      body: SafeArea(top: false, child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Amount — the hero field ─────────────────────────────────
              AmountInput(
                controller: _amountController,
                focusNode: _amountFocusNode,
                symbolColor: _type == ExpenseType.income ? context.appColors.success : null,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Enter amount';
                  final n = double.tryParse(v.replaceAll(',', ''));
                  if (n == null || n <= 0) return 'Enter a valid amount';
                  return null;
                },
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
                  onSelectionChanged: (s) => setState(() {
                    _type = s.first;
                    final options = categoryProvider.byType(_type);
                    _selectedCategoryId = options.isNotEmpty ? options.first.id : null;
                  }),
                ),
              ),
              const SizedBox(height: 24),

              // ── Title ────────────────────────────────────────────────────
              SectionLabel('What was it for?'),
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
              SectionLabel('Category'),
              const SizedBox(height: 10),
              for (final cat in categoryProvider.byType(_type))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Material(
                    color: _selectedCategoryId == cat.id ? cat.color.withOpacity(0.16) : theme.colorScheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: _selectedCategoryId == cat.id ? cat.color : Colors.transparent),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      selected: _selectedCategoryId == cat.id,
                      selectedColor: theme.colorScheme.onSurface,
                      leading: IconBadge(icon: cat.icon, color: cat.color, size: 36),
                      title: Text(cat.name),
                      // trailing: _selectedCategoryId == cat.id ? Icon(Icons.check_rounded, color: cat.color) : null,
                      onTap: () => setState(() => _selectedCategoryId = cat.id),
                    ),
                  ),
                ),
              _AddNewChip(
                label: 'New',
                onTap: () => context.pushNamed('edit-category', extra: _type),
              ),
              const SizedBox(height: 20),

              // ── Wallet ───────────────────────────────────────────────────
              SectionLabel('Wallet'),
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
              SectionLabel('Date'),
              const SizedBox(height: 8),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: theme.colorScheme.outline.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded, size: 18),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          DateFormat('EEE, d MMMM yyyy').format(_selectedDate),
                          style: theme.textTheme.bodyLarge,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(Icons.chevron_right, color: theme.colorScheme.onSurface.withOpacity(0.4)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // ── Note (optional) ──────────────────────────────────────────
              SectionLabel('Note (optional)'),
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
              PrimaryButton(
                label: isEditing ? 'Save Changes' : _type == ExpenseType.income ? 'Add Income' : 'Add Expense',
                loading: _isSaving,
                onPressed: (_selectedCategoryId == null || _selectedAccountId == null) ? null : _save,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      )),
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