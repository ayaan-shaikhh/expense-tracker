// lib/screens/manage_accounts_screen.dart
//
// Lists every wallet with this month's spend on it; tap to edit, FAB to add.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/account_provider.dart';
import '../providers/expense_provider.dart';

class ManageAccountsScreen extends StatelessWidget {
  const ManageAccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accounts = context.watch<AccountProvider>().accounts;
    final expenseProvider = context.watch<ExpenseProvider>();
    final now = DateTime.now();
    final totals = expenseProvider.accountTotalsForMonth(now.year, now.month);

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Wallets')),
      body: accounts.isEmpty
          ? Center(
              child: Text(
                'No wallets yet',
                style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.4)),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: accounts.length,
              itemBuilder: (context, i) {
                final acc = accounts[i];
                final spent = totals[acc.id] ?? 0;
                return ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: acc.color.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                    child: Icon(acc.icon, color: acc.color, size: 20),
                  ),
                  title: Text(acc.name),
                  subtitle: Text('₹${NumberFormat('#,##,###').format(spent)} spent this month'),
                  trailing: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '₹${NumberFormat('#,##,###').format(acc.balance)}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: acc.balance < 0 ? theme.colorScheme.error : theme.colorScheme.onSurface,
                        ),
                      ),
                      Text('balance', style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.4),
                      )),
                    ],
                  ),
                  onTap: () => context.pushNamed('edit-account', extra: acc),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.pushNamed('edit-account'),
        icon: const Icon(Icons.add),
        label: const Text('New Wallet'),
      ),
    );
  }
}
