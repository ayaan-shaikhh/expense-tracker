// lib/screens/home_screen.dart
//
// Category and account are resolved per-expense via CategoryProvider /
// AccountProvider (both keyed by id) instead of a fixed enum. An account
// selector lets the user view "All Wallets" or drill into just one.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/category.dart';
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
            // ── Header ──────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Expenses', style: theme.textTheme.displayMedium),
                        Text(
                          isCurrentMonth ? 'This month' : DateFormat('MMMM yyyy').format(_viewingMonth),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => context.pushNamed('add-expense'),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Wallet selector ────────────────────────────────────────────
            _AccountSelectorRow(
              selectedId: _filterAccountId,
              onSelect: (id) => setState(() => _filterAccountId = id),
            ),

            const SizedBox(height: 12),

            // ── Monthly summary card ─────────────────────────────────────────
            _MonthSummaryCard(
              total: total,
              budget: budget,
              budgetUsed: budgetUsed,
              month: _viewingMonth,
              onPrev: _previousMonth,
              onNext: isCurrentMonth ? null : _nextMonth,
            ),

            const SizedBox(height: 12),

            // ── Budget warnings ──────────────────────────────────────────────
            if (isCurrentMonth && _filterAccountId == null && provider.showMonthlyWarning)
              BudgetWarningBanner(
                icon: Icons.warning_amber_rounded,
                color: Colors.orange,
                message: 'You\'ve used ${(budgetUsed * 100).toStringAsFixed(0)}% of your monthly budget.',
              ),

            if (isCurrentMonth && _filterAccountId == null && provider.exceededCategories.isNotEmpty)
              BudgetWarningBanner(
                icon: Icons.error_outline_rounded,
                color: theme.colorScheme.error,
                message: '${provider.exceededCategories.map((id) => categoryProvider.fallback(id).name).join(', ')} exceeded budget.',
              ),

            // ── Category filter chips ────────────────────────────────────────
            _CategoryFilterRow(
              categories: categoryProvider.categories,
              selectedId: _filterCategoryId,
              onSelect: (id) => setState(() {
                _filterCategoryId = _filterCategoryId == id ? null : id;
              }),
            ),

            const SizedBox(height: 4),

            // ── Expense list ─────────────────────────────────────────────────
            Expanded(
              child: expenses.isEmpty
                ? _EmptyState(hasFilter: _filterCategoryId != null || _filterAccountId != null)
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 16, top: 4),
                    itemCount: expenses.length,
                    itemBuilder: (context, index) {
                      final expense = expenses[index];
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

// ── Wallet selector row ───────────────────────────────────────────────────────

class _AccountSelectorRow extends StatelessWidget {
  final String? selectedId; // null = All Wallets
  final ValueChanged<String?> onSelect;

  const _AccountSelectorRow({required this.selectedId, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accounts = context.watch<AccountProvider>().accounts;

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          GestureDetector(
            onTap: () => onSelect(null),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: selectedId == null ? theme.colorScheme.primary : theme.colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                'All Wallets',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selectedId == null ? Colors.white : theme.colorScheme.primary,
                ),
              ),
            ),
          ),
          ...accounts.map((acc) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: AccountChip(
                  account: acc,
                  selected: selectedId == acc.id,
                  onTap: () => onSelect(acc.id),
                ),
              )),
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
    final progressColor = budgetUsed >= 1.0
      ? theme.colorScheme.error
      : budgetUsed >= 0.8
        ? Colors.orange
        : theme.colorScheme.primary;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.primary.withOpacity(0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: onPrev,
                child: const Icon(Icons.chevron_left, color: Colors.white70),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    DateFormat('MMMM yyyy').format(month),
                    style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
              GestureDetector(
                onTap: onNext,
                child: Icon(Icons.chevron_right, color: onNext != null ? Colors.white70 : Colors.transparent),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Text(
            '₹${NumberFormat('#,##,###').format(total)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'of ₹${NumberFormat('#,##,###').format(budget)} budget',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 16),

          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: budgetUsed,
              backgroundColor: Colors.white.withOpacity(0.2),
              valueColor: AlwaysStoppedAnimation(
                budgetUsed >= 1.0 ? Colors.red.shade300 : budgetUsed >= 0.8 ? Colors.orange.shade300 : Colors.white,
              ),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Category Filter Row ───────────────────────────────────────────────────────

class _CategoryFilterRow extends StatelessWidget {
  final List<ExpenseCategory> categories;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  const _CategoryFilterRow({required this.categories, required this.selectedId, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox();
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final cat = categories[i];
          return CategoryChip(
            category: cat,
            selected: selectedId == cat.id,
            onTap: () => onSelect(cat.id),
          );
        },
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
