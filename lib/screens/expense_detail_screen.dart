// lib/screens/expense_detail_screen.dart
//
// Category and account are looked up from their providers by id,
// since Expense now stores foreign keys rather than an enum value.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/expense.dart';
import '../providers/account_provider.dart';
import '../providers/category_provider.dart';

class ExpenseDetailScreen extends StatelessWidget {
  final Expense expense;

  const ExpenseDetailScreen({super.key, required this.expense});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final category = context.watch<CategoryProvider>().fallback(expense.categoryId);
    final account = context.watch<AccountProvider>().fallback(expense.accountId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Detail'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.pushNamed('add-expense', extra: expense),
          ),
        ],
      ),
      body: Column(
        children: [
          // Hero section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: category.color.withOpacity(0.08),
            ),
            child: Column(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: category.color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(category.icon, color: category.color, size: 36),
                ),
                const SizedBox(height: 16),
                Text(
                  '${expense.isIncome ? '+' : '-'}₹${NumberFormat('#,##,###.##').format(expense.amount)}',
                  style: theme.textTheme.displayLarge?.copyWith(
                    color: expense.isIncome ? Colors.green : theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  expense.title,
                  style: theme.textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Chip(
                  avatar: Icon(category.icon, size: 14, color: category.color),
                  label: Text(category.name),
                  backgroundColor: category.color.withOpacity(0.1),
                  labelStyle: TextStyle(color: category.color, fontWeight: FontWeight.w600),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
          ),

          // Details
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _DetailRow(
                  icon: account.icon,
                  label: 'Wallet',
                  value: account.name,
                ),
                const Divider(height: 24),
                _DetailRow(
                  icon: expense.isIncome ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                  label: 'Type',
                  value: expense.isIncome ? 'Income' : 'Expense',
                ),
                const Divider(height: 24),
                _DetailRow(
                  icon: Icons.calendar_today_rounded,
                  label: 'Date',
                  value: DateFormat('EEEE, d MMMM yyyy').format(expense.date),
                ),
                const Divider(height: 24),
                _DetailRow(
                  icon: Icons.access_time_rounded,
                  label: 'Time',
                  value: DateFormat('h:mm a').format(expense.date),
                ),
                if (expense.note != null && expense.note!.isNotEmpty) ...[
                  const Divider(height: 24),
                  _DetailRow(
                    icon: Icons.notes_rounded,
                    label: 'Note',
                    value: expense.note!,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.5),
                letterSpacing: 1,
              )),
              const SizedBox(height: 4),
              Text(value, style: theme.textTheme.bodyLarge),
            ],
          ),
        ),
      ],
    );
  }
}
