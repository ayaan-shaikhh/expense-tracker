// lib/screens/home_screen.dart
//
// Category and account are resolved per-expense via CategoryProvider /
// AccountProvider (both keyed by id) instead of a fixed enum. An account
// selector lets the user view "All Wallets" or drill into just one.

import '../utils/money.dart';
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

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late DateTime _viewingMonth;
  String? _filterCategoryId;
  String? _filterAccountId; // null = all wallets

  @override
  void initState() {
    super.initState();
    _viewingMonth = DateTime.now();
  }

  void _previousMonth() => setState(() {
    _viewingMonth = DateTime(_viewingMonth.year, _viewingMonth.month - 1);
  });

  void _nextMonth() {
    final now = DateTime.now();
    if (_viewingMonth.year == now.year && _viewingMonth.month == now.month) return;
    setState(() {
      _viewingMonth = DateTime(_viewingMonth.year, _viewingMonth.month + 1);
    });
  }

  void _openFilters() {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheet) {
          void update(VoidCallback change) {
            setState(change);
            setSheet(() {});
          }

          final accounts = context.watch<AccountProvider>().accounts;
          final categories = context.watch<CategoryProvider>().categories;
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionLabel('Wallet'),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final a in accounts)
                      AccountChip(
                        account: a,
                        selected: _filterAccountId == a.id,
                        onTap: () => update(() => _filterAccountId = _filterAccountId == a.id ? null : a.id),
                      ),
                  ]),
                  const SizedBox(height: 20),
                  const SectionLabel('Category'),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final c in categories)
                      CategoryChip(
                        category: c,
                        selected: _filterCategoryId == c.id,
                        onTap: () => update(() => _filterCategoryId = _filterCategoryId == c.id ? null : c.id),
                      ),
                  ]),
                  const SizedBox(height: 20),
                  PrimaryButton(label: 'Done', onPressed: () => Navigator.pop(sheetContext)),
                  Center(
                    child: TextButton(
                      onPressed: () => update(() {
                        _filterAccountId = null;
                        _filterCategoryId = null;
                      }),
                      child: const Text('Clear filters'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final provider = context.watch<ExpenseProvider>();
    final categoryProvider = context.watch<CategoryProvider>();
    final accountProvider = context.watch<AccountProvider>();

    if (!provider.isLoaded || !categoryProvider.isLoaded || !accountProvider.isLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    var expenses = provider.expensesForMonth(
      _viewingMonth.year,
      _viewingMonth.month,
      accountId: _filterAccountId,
    );
    if (_filterCategoryId != null) {
      expenses = expenses.where((e) => e.categoryId == _filterCategoryId).toList();
    }

    // Newest first, with a date inserted before each day's entries.
    expenses = [...expenses]..sort((a, b) => b.date.compareTo(a.date));
    final rows = <Object>[];
    DateTime? lastDay;
    for (final e in expenses) {
      final day = DateUtils.dateOnly(e.date);
      if (day != lastDay) rows.add(day);
      lastDay = day;
      rows.add(e);
    }
    final activeFilters = (_filterAccountId == null ? 0 : 1) + (_filterCategoryId == null ? 0 : 1);

    final total = provider.totalForMonth(_viewingMonth.year, _viewingMonth.month, accountId: _filterAccountId);
    final budget = provider.monthlyBudget;
    final budgetUsed = budget > 0 ? (total / budget).clamp(0.0, 1.0) : 0.0;
    final isCurrentMonth = _viewingMonth.year == DateTime.now().year
        && _viewingMonth.month == DateTime.now().month;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(
              title: 'Expenses',
              subtitle: isCurrentMonth ? 'This month' : DateFormat('MMMM yyyy').format(_viewingMonth),
              action: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Filter',
                    onPressed: _openFilters,
                    icon: Badge(
                      isLabelVisible: activeFilters > 0,
                      label: Text('$activeFilters'),
                      child: const Icon(Icons.tune_rounded),
                    ),
                  ),
                  const SizedBox(width: 4),
                  FilledButton.icon(
                    onPressed: () => context.pushNamed('add-expense'),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add'),
                  ),
                ],
              ),
            ),

            _MonthSummaryCard(
              total: total,
              budget: budget,
              budgetUsed: budgetUsed,
              month: _viewingMonth,
              onPrev: _previousMonth,
              onNext: isCurrentMonth ? null : _nextMonth,
            ),

            // One banner at most: exceeded categories take priority.
            if (isCurrentMonth && _filterAccountId == null && provider.exceededCategories.isNotEmpty)
              BudgetWarningBanner(
                icon: Icons.error_outline_rounded,
                color: theme.colorScheme.error,
                message: '${provider.exceededCategories.map((id) => categoryProvider.fallback(id).name).join(', ')} exceeded budget.',
              )
            else if (isCurrentMonth && _filterAccountId == null && provider.showMonthlyWarning)
              BudgetWarningBanner(
                icon: Icons.warning_amber_rounded,
                color: context.appColors.warning,
                message: 'You\'ve used ${(budgetUsed * 100).toStringAsFixed(0)}% of your monthly budget.',
              ),

            // Active filters, removable. Nothing is shown when unfiltered.
            if (activeFilters > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Wrap(
                  spacing: 8,
                  children: [
                    if (_filterAccountId != null)
                      InputChip(
                        label: Text(accountProvider.fallback(_filterAccountId!).name),
                        onDeleted: () => setState(() => _filterAccountId = null),
                      ),
                    if (_filterCategoryId != null)
                      InputChip(
                        label: Text(categoryProvider.fallback(_filterCategoryId!).name),
                        onDeleted: () => setState(() => _filterCategoryId = null),
                      ),
                  ],
                ),
              ),

            const SizedBox(height: 4),

            Expanded(
              child: expenses.isEmpty
                ? _EmptyState(hasFilter: _filterCategoryId != null || _filterAccountId != null)
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 16, top: 4),
                    itemCount: rows.length,
                    itemBuilder: (context, index) {
                      final row = rows[index];
                      if (row is DateTime) {
                        return _DayHeader(
                          day: row,
                          entries: expenses.where((e) => DateUtils.isSameDay(e.date, row)).toList(),
                        );
                      }
                      final expense = row as Expense;
                      final category = categoryProvider.fallback(expense.categoryId);
                      final account = accountProvider.fallback(expense.accountId);
                      return ExpenseTile(
                        key: ValueKey(expense.id),
                        expense: expense,
                        category: category,
                        account: account,
                        onTap: () => context.pushNamed(
                          'expense-detail',
                          pathParameters: {'id': expense.id},
                          extra: expense,
                        ),
                        onDelete: () {
                          context.read<ExpenseProvider>().deleteExpense(expense.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Expense deleted'),
                              action: SnackBarAction(
                                label: 'Undo',
                                onPressed: () => context.read<ExpenseProvider>().addExpense(
                                  title: expense.title,
                                  amount: expense.amount,
                                  categoryId: expense.categoryId,
                                  accountId: expense.accountId,
                                  date: expense.date,
                                  note: expense.note,
                                  type: expense.type,
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Day header ────────────────────────────────────────────────────────────────

class _DayHeader extends StatelessWidget {
  final DateTime day;
  final List<Expense> entries;
  const _DayHeader({required this.day, required this.entries});

  String get _label {
    final now = DateTime.now();
    if (DateUtils.isSameDay(day, now)) return 'Today';
    if (DateUtils.isSameDay(day, DateTime(now.year, now.month, now.day - 1))) return 'Yesterday';
    return DateFormat('EEE, d MMM').format(day);
  }

  @override
  Widget build(BuildContext context) {
    var spent = 0.0, earned = 0.0;
    for (final e in entries) {
      e.isIncome ? earned += e.amount : spent += e.amount;
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Row(
        children: [
          Expanded(child: SectionLabel(_label)),
          if (earned > 0)
            Text('+${formatMoney(earned)}',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.appColors.success)),
          if (earned > 0 && spent > 0) const SizedBox(width: 12),
          if (spent > 0) SectionLabel('-${formatMoney(spent)}'),
        ],
      ),
    );
  }
}

// ── Month Summary Card ────────────────────────────────────────────────────────

class _MonthSummaryCard extends StatelessWidget {
  final double total;
  final double budget;
  final double budgetUsed;
  final DateTime month;
  final VoidCallback onPrev;
  final VoidCallback? onNext;

  const _MonthSummaryCard({
    required this.total,
    required this.budget,
    required this.budgetUsed,
    required this.month,
    required this.onPrev,
    this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: onPrev,
                child: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    DateFormat('MMMM yyyy').format(month),
                    style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              GestureDetector(
                onTap: onNext,
                child: Icon(Icons.chevron_right, color: onNext != null ? null : Colors.transparent),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Text(
            '${formatMoney(total)}',
            style: theme.textTheme.displayLarge?.copyWith(fontSize: 36),
          ),
          const SizedBox(height: 4),
          Text(
            'of ${formatMoney(budget)} budget',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),

          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: budgetUsed,
              backgroundColor: theme.colorScheme.onSurface.withOpacity(0.1),
              valueColor: AlwaysStoppedAnimation(
                budgetUsed >= 1.0
                    ? theme.colorScheme.error
                    : budgetUsed >= 0.8 ? context.appColors.warning : theme.colorScheme.onSurface,
              ),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Empty State ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final bool hasFilter;
  const _EmptyState({required this.hasFilter});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasFilter ? Icons.filter_list_off : Icons.receipt_long_outlined,
            size: 64,
            color: theme.colorScheme.onSurface.withOpacity(0.2),
          ),
          const SizedBox(height: 16),
          Text(
            hasFilter ? 'No expenses match this filter' : 'No expenses this month',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.4),
            ),
          ),
          if (!hasFilter) ...[
            const SizedBox(height: 8),
            Text(
              'Tap + Add to record your first expense',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.3),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
