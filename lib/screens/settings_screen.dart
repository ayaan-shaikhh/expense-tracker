// lib/screens/settings_screen.dart
//
// Adds links to Manage Categories and Manage Wallets — where the user
// creates/renames/recolors/deletes their own categories and accounts.

import '../widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/account_provider.dart';
import '../providers/category_provider.dart';
import '../providers/expense_provider.dart';
import '../providers/theme_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeProvider = context.watch<ThemeProvider>();
    final expenseProvider = context.watch<ExpenseProvider>();
    final categoryCount = context.watch<CategoryProvider>().categories.length;
    final accountCount = context.watch<AccountProvider>().accounts.length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ScreenHeader(title: 'Settings'),

            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  // ── Organize ─────────────────────────────────────────────
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: SectionLabel('Organize'),
                  ),

                  ListTile(
                    leading: Icon(Icons.category_outlined, color: theme.colorScheme.onSurface),
                    title: const Text('Manage Categories'),
                    subtitle: Text('$categoryCount categor${categoryCount == 1 ? 'y' : 'ies'}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.pushNamed('manage-categories'),
                  ),

                  ListTile(
                    leading: Icon(Icons.account_balance_wallet_outlined, color: theme.colorScheme.onSurface),
                    title: const Text('Manage Wallets'),
                    subtitle: Text('$accountCount wallet${accountCount == 1 ? '' : 's'}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.pushNamed('manage-accounts'),
                  ),

                  const Divider(indent: 16, endIndent: 16),

                  // ── Appearance ───────────────────────────────────────────
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: SectionLabel('Appearance'),
                  ),

                  SwitchListTile(
                    title: const Text('Dark Mode'),
                    subtitle: const Text('Switch between light and dark'),
                    secondary: Icon(
                      themeProvider.isDarkFor(context) ? Icons.dark_mode : Icons.light_mode_outlined,
                      color: theme.colorScheme.onSurface,
                    ),
                    value: themeProvider.isDarkFor(context),
                    onChanged: (_) => themeProvider.toggleFor(context),
                  ),

                  const Divider(indent: 16, endIndent: 16),

                  // ── Data ─────────────────────────────────────────────────
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: SectionLabel('Data'),
                  ),

                  ListTile(
                    leading: Icon(Icons.delete_outline, color: theme.colorScheme.error),
                    title: Text(
                      'Clear All Expenses',
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                    subtitle: const Text('Deletes expenses & budgets — categories, wallets and People records stay'),
                    onTap: () => _confirmClear(context, expenseProvider),
                  ),

                  const Divider(indent: 16, endIndent: 16),

                  // ── About ─────────────────────────────────────────────────
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: SectionLabel('About'),
                  ),

                  ListTile(
                    leading: Icon(Icons.info_outline, color: theme.colorScheme.onSurface),
                    title: const Text('Expense Tracker'),
                    subtitle: const Text('v1.0'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmClear(BuildContext context, ExpenseProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear all expenses?'),
        content: const Text(
          'All expenses and budget limits will be permanently deleted. '
          'Your categories and wallets will stay so you can start fresh.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () async {
              final ids = provider.expenses.map((e) => e.id).toList();
              for (final id in ids) {
                await provider.deleteExpense(id);
              }
              final categoryIds = provider.categoryBudgets.keys.toList();
              for (final id in categoryIds) {
                await provider.removeCategoryBudget(id);
              }
              await provider.setMonthlyBudget(30000);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Delete All'),
          ),
        ],
      ),
    );
  }
}
