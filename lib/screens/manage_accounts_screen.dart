// lib/screens/manage_accounts_screen.dart
//
// Lists every wallet with this month's spend on it; tap to edit, FAB to add.

import '../widgets/common.dart';
import '../utils/money.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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
      appBar: AppBar(
        title: const Text('Manage Wallets'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.icon(
              onPressed: () => context.pushNamed('edit-account'),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add'),
            ),
          ),
        ],
      ),
      body: SafeArea(top: false, child: accounts.isEmpty
          ? EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'No wallets yet',
              message: 'Add a wallet to record where money comes from.',
              actionLabel: 'Add wallet',
              onAction: () => context.pushNamed('edit-account'),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: accounts.length,
              itemBuilder: (context, i) {
                final acc = accounts[i];
                final spent = totals[acc.id] ?? 0;
                return ListTile(
                  leading: IconBadge(icon: acc.icon, color: acc.color, size: 40),
                  title: Text(acc.name),
                  subtitle: Text('${formatMoney(spent)} spent this month'),
                  trailing: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${formatMoney(acc.balance)}',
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
            )),
    );
  }
}
