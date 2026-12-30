// lib/screens/manage_categories_screen.dart
//
// Lists every user-defined category with a reorderable-free simple list;
// tap to edit, or use the Add button to create a new one.

import '../widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/category.dart';
import '../models/expense.dart';
import '../providers/category_provider.dart';

class ManageCategoriesScreen extends StatelessWidget {
  const ManageCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CategoryProvider>();

    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('Manage Categories'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: FilledButton.icon(
                  onPressed: () => context.pushNamed(
                  'edit-category',
                  extra: DefaultTabController.of(context).index == 1 ? ExpenseType.income : ExpenseType.expense,
                ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add'),
                ),
              ),
            ],
            bottom: const TabBar(tabs: [Tab(text: 'Expense'), Tab(text: 'Income')]),
          ),
          body: SafeArea(top: false, child: TabBarView(
            children: [
              _CategoryList(categories: provider.byType(ExpenseType.expense)),
              _CategoryList(categories: provider.byType(ExpenseType.income)),
            ],
          )),
        ),
      ),
    );
  }
}

class _CategoryList extends StatelessWidget {
  final List<ExpenseCategory> categories;

  const _CategoryList({required this.categories});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (categories.isEmpty) {
      return EmptyState(
        icon: Icons.category_outlined,
        title: 'No categories yet',
        message: 'Categories help you see where money goes.',
        actionLabel: 'Add category',
        onAction: () => context.pushNamed(
          'edit-category',
          extra: DefaultTabController.of(context).index == 1 ? ExpenseType.income : ExpenseType.expense,
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 16),
      itemCount: categories.length,
      itemBuilder: (context, i) {
        final cat = categories[i];
        return ListTile(
          leading: IconBadge(icon: cat.icon, color: cat.color, size: 40),
          title: Text(cat.name),
          trailing: Icon(Icons.chevron_right, color: theme.colorScheme.onSurface.withOpacity(0.3)),
          onTap: () => context.pushNamed('edit-category', extra: cat),
        );
      },
    );
  }
}
