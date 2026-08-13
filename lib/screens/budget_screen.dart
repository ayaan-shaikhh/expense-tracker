// lib/screens/budget_screen.dart
//
// Category budgets are keyed by category id; the row list comes from
// CategoryProvider.categories instead of a fixed enum's `.values`.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/category.dart';
import '../providers/category_provider.dart';
import '../providers/expense_provider.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final categoryProvider = context.watch<CategoryProvider>();

    return Scaffold(
      body: SafeArea(
        child: Consumer<ExpenseProvider>(
          builder: (context, provider, _) {
            if (!provider.isLoaded || !categoryProvider.isLoaded) {
              return const Center(child: CircularProgressIndicator());
            }

            final catTotals = provider.categoryTotalsForMonth(now.year, now.month);
            final monthTotal = provider.totalForMonth(now.year, now.month);
            final monthBudget = provider.monthlyBudget;
            final monthPct = monthBudget > 0 ? (monthTotal / monthBudget).clamp(0.0, 1.0) : 0.0;

            final categories = categoryProvider.categories;

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Text('Budget', style: theme.textTheme.displayMedium),
                  ),
                ),

                SliverToBoxAdapter(
                  child: _MonthlyBudgetCard(
                    spent: monthTotal,
                    budget: monthBudget,
                    pct: monthPct,
                    onEdit: () => _showBudgetDialog(
                      context,
                      label: 'Monthly Budget',
                      current: monthBudget,
                      onSave: (v) => provider.setMonthlyBudget(v),
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 20)),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: Text(
                      'CATEGORY LIMITS',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.45),
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),

                if (categories.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        'Create a category first, from Settings.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.4),
                        ),
                      ),
                    ),
                  )
                else
                  SliverList.builder(
                    itemCount: categories.length,
                    itemBuilder: (context, i) {
                      final cat = categories[i];
                      final spent = catTotals[cat.id] ?? 0;
                      final limit = provider.categoryBudgets[cat.id];
                      final pct = limit != null && limit > 0 ? (spent / limit).clamp(0.0, 1.0) : null;

                      return _CategoryBudgetTile(
                        category: cat,
                        spent: spent,
                        limit: limit,
                        pct: pct,
                        onEdit: () => _showBudgetDialog(
                          context,
                          label: cat.name,
                          current: limit,
                          onSave: (v) => provider.setCategoryBudget(cat.id, v),
                          onRemove: limit != null ? () => provider.removeCategoryBudget(cat.id) : null,
                        ),
                      );
                    },
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            );
          },
        ),
      ),
    );
  }

  void _showBudgetDialog(
    BuildContext context, {
    required String label,
    double? current,
    required ValueChanged<double> onSave,
    VoidCallback? onRemove,
  }) {
    final controller = TextEditingController(
      text: current != null ? current.toStringAsFixed(0) : '',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Set $label'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            prefixText: '₹ ',
            hintText: 'Enter limit',
          ),
        ),
        actions: [
          if (onRemove != null)
            TextButton(
              onPressed: () { onRemove(); Navigator.of(ctx).pop(); },
              child: Text('Remove', style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
            ),
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(controller.text);
              if (v != null && v > 0) { onSave(v); Navigator.of(ctx).pop(); }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

// ── Monthly Budget Card ───────────────────────────────────────────────────────

class _MonthlyBudgetCard extends StatelessWidget {
  final double spent;
  final double budget;
  final double pct;
  final VoidCallback onEdit;

  const _MonthlyBudgetCard({
    required this.spent,
    required this.budget,
    required this.pct,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final remaining = budget - spent;
    final isOver = remaining < 0;
    final statusColor = pct >= 1.0
      ? theme.colorScheme.error
      : pct >= 0.8 ? Colors.orange : Colors.green;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Monthly Budget', style: theme.textTheme.titleMedium),
                const Spacer(),
                IconButton.outlined(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  padding: const EdgeInsets.all(6),
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₹${NumberFormat('#,##,###').format(spent)}',
                  style: theme.textTheme.displayMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    'of ₹${NumberFormat('#,##,###').format(budget)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: pct,
                backgroundColor: theme.colorScheme.onSurface.withOpacity(0.08),
                valueColor: AlwaysStoppedAnimation(statusColor),
                minHeight: 10,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isOver
                ? '₹${NumberFormat('#,##,###').format(remaining.abs())} over budget'
                : '₹${NumberFormat('#,##,###').format(remaining)} remaining (${(pct * 100).toStringAsFixed(0)}% used)',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: statusColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Category Budget Tile ──────────────────────────────────────────────────────

class _CategoryBudgetTile extends StatelessWidget {
  final ExpenseCategory category;
  final double spent;
  final double? limit;
  final double? pct;
  final VoidCallback onEdit;

  const _CategoryBudgetTile({
    required this.category,
    required this.spent,
    this.limit,
    this.pct,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cat = category;
    final hasLimit = limit != null;
    final isOver = hasLimit && spent > limit!;
    final statusColor = isOver
      ? theme.colorScheme.error
      : (pct ?? 0) >= 0.8 ? Colors.orange : cat.color;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Card(
        child: InkWell(
          onTap: onEdit,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: cat.color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(cat.icon, color: cat.color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(cat.name, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
                          const Spacer(),
                          Text(
                            hasLimit
                              ? '₹${NumberFormat('#,##,###').format(spent)} / ₹${NumberFormat('#,##,###').format(limit)}'
                              : '₹${NumberFormat('#,##,###').format(spent)}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: isOver ? statusColor : theme.colorScheme.onSurface.withOpacity(0.7),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      if (hasLimit) ...[
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: pct,
                            backgroundColor: cat.color.withOpacity(0.1),
                            valueColor: AlwaysStoppedAnimation(statusColor),
                            minHeight: 5,
                          ),
                        ),
                      ],
                      if (!hasLimit)
                        Text(
                          'Tap to set a limit',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.35),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right, color: theme.colorScheme.onSurface.withOpacity(0.25), size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
