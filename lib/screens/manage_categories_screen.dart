// lib/screens/manage_categories_screen.dart
//
// Lists every user-defined category with a reorderable-free simple list;
// tap to edit, or use the FAB to create a new one.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/category_provider.dart';

class ManageCategoriesScreen extends StatelessWidget {
  const ManageCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = context.watch<CategoryProvider>().categories;

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Categories')),
      body: categories.isEmpty
          ? Center(
              child: Text(
                'No categories yet',
                style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.4)),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: categories.length,
              itemBuilder: (context, i) {
                final cat = categories[i];
                return ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: cat.color.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                    child: Icon(cat.icon, color: cat.color, size: 20),
                  ),
                  title: Text(cat.name),
                  trailing: Icon(Icons.chevron_right, color: theme.colorScheme.onSurface.withOpacity(0.3)),
                  onTap: () => context.pushNamed('edit-category', extra: cat),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.pushNamed('edit-category'),
        icon: const Icon(Icons.add),
        label: const Text('New Category'),
      ),
    );
  }
}
