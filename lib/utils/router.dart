// lib/utils/router.dart
//
// go_router — named routes, passing data, deep linking.
// New routes: manage-categories, manage-accounts, edit-category, edit-account.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/account.dart';
import '../models/category.dart';
import '../models/expense.dart';
import '../screens/add_expense_screen.dart';
import '../screens/analytics_screen.dart';
import '../screens/budget_screen.dart';
import '../screens/edit_account_screen.dart';
import '../screens/edit_category_screen.dart';
import '../screens/expense_detail_screen.dart';
import '../screens/home_screen.dart';
import '../screens/manage_accounts_screen.dart';
import '../screens/manage_categories_screen.dart';
import '../screens/people_screen.dart';
import '../screens/settings_screen.dart';

// Shell scaffold — holds the BottomNavigationBar
class AppShell extends StatelessWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    if (location.startsWith('/analytics')) return 1;
    if (location.startsWith('/budget')) return 2;
    if (location.startsWith('/settings')) return 4;
    if (location.startsWith('/people')) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      // Floating, rounded navigation bar.
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: NavigationBar(
        selectedIndex: _currentIndex(context),
        onDestinationSelected: (index) {
          switch (index) {
            case 0: context.goNamed('home'); break;
            case 1: context.goNamed('analytics'); break;
            case 2: context.goNamed('budget'); break;
            case 3: context.goNamed('people'); break;
            case 4: context.goNamed('settings'); break;
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Analytics'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet), label: 'Budget'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'People'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
          ),
        ),
      ),
    );
  }
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  debugLogDiagnostics: false,

  routes: [
    ShellRoute(
      builder: (context, state, child) => AppShell(child: child),
      routes: [
        GoRoute(
          path: '/',
          name: 'home',
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: '/analytics',
          name: 'analytics',
          builder: (context, state) => const AnalyticsScreen(),
        ),
        GoRoute(
          path: '/budget',
          name: 'budget',
          builder: (context, state) => const BudgetScreen(),
        ),
        GoRoute(
          path: '/people',
          name: 'people',
          builder: (context, state) => const PeopleScreen(),
        ),
        GoRoute(
          path: '/settings',
          name: 'settings',
          builder: (context, state) => const SettingsScreen(),
        ),
      ],
    ),

    // Full-screen routes (outside shell — no bottom nav)
    GoRoute(
      path: '/add',
      name: 'add-expense',
      builder: (context, state) {
        final existing = state.extra as Expense?;
        return AddExpenseScreen(existing: existing);
      },
    ),

    GoRoute(
      path: '/expense/:id',
      name: 'expense-detail',
      builder: (context, state) {
        final expense = state.extra as Expense;
        return ExpenseDetailScreen(expense: expense);
      },
    ),

    GoRoute(
      path: '/categories',
      name: 'manage-categories',
      builder: (context, state) => const ManageCategoriesScreen(),
    ),
    GoRoute(
      path: '/categories/edit',
      name: 'edit-category',
      builder: (context, state) {
        // extra is a category (edit) or an ExpenseType (new of that type).
        final extra = state.extra;
        return EditCategoryScreen(
          existing: extra is ExpenseCategory ? extra : null,
          initialType: extra is ExpenseType ? extra : ExpenseType.expense,
        );
      },
    ),

    GoRoute(
      path: '/accounts',
      name: 'manage-accounts',
      builder: (context, state) => const ManageAccountsScreen(),
    ),
    GoRoute(
      path: '/accounts/edit',
      name: 'edit-account',
      builder: (context, state) {
        final existing = state.extra as Account?;
        return EditAccountScreen(existing: existing);
      },
    ),
  ],
);
