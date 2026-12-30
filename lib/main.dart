// lib/main.dart
//
// MultiProvider — the "root" of our state tree.
// CategoryProvider and AccountProvider own the user's custom categories
// and wallets; ExpenseProvider references them by id.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sqflite_ffi/sqflite_ffi.dart';
import 'providers/account_provider.dart';
import 'providers/category_provider.dart';
import 'providers/expense_provider.dart';
import 'providers/people_provider.dart';
import 'providers/theme_provider.dart';
import 'theme/app_theme.dart';
import 'utils/router.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  sqfliteFfiInit();
  runApp(const ExpenseTrackerApp());
}

class ExpenseTrackerApp extends StatelessWidget {
  const ExpenseTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ThemeProvider()..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => CategoryProvider()..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => AccountProvider()..load(),
        ),
        // ExpenseProvider needs to reach into AccountProvider to keep wallet
        // balances in sync whenever an expense/income entry changes.
        ChangeNotifierProxyProvider<AccountProvider, ExpenseProvider>(
          create: (_) => ExpenseProvider()..load(),
          update: (_, accountProvider, expenseProvider) =>
              expenseProvider!..attachAccountProvider(accountProvider),
        ),
        ChangeNotifierProxyProvider<AccountProvider, PeopleProvider>(
          create: (_) => PeopleProvider()..load(),
          update: (_, accounts, people) => people!..accounts = accounts,
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp.router(
            title: 'Expense Tracker',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeProvider.mode,
            routerConfig: appRouter,
          );
        },
      ),
    );
  }
}
