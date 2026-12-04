import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/analytics/presentation/screens/analytics_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/budget/presentation/screens/budget_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/main/presentation/screens/main_scaffold_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/transaction/presentation/screens/transaction_screen.dart';
import '../../features/debt/domain/entities/debt_entity.dart';
import '../../features/debt/presentation/screens/debt_list_screen.dart';
import '../../features/debt/presentation/screens/debt_detail_screen.dart';
import '../../features/debt/presentation/screens/add_edit_debt_screen.dart';
import '../../features/recurring/presentation/screens/recurring_bills_screen.dart';
import '../../features/integration/presentation/screens/bank_integration_screen.dart';
import '../../features/integration/presentation/screens/open_banking_report_screen.dart';
import '../../features/integration/presentation/screens/investment_portfolio_screen.dart';
import '../../features/integration/presentation/screens/add_edit_investment_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  final isAuthenticated = ref.watch(authStateProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    redirect: (context, state) {
      final isLoggingIn = state.matchedLocation == '/login';
      if (!isAuthenticated && !isLoggingIn) {
        return '/login';
      }
      if (isAuthenticated && isLoggingIn) {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/debts',
        builder: (context, state) => const DebtListScreen(),
      ),
      GoRoute(
        path: '/debts/add',
        builder: (context, state) => const AddEditDebtScreen(),
      ),
      GoRoute(
        path: '/debts/detail',
        builder: (context, state) {
          final debt = state.extra as DebtEntity;
          return DebtDetailScreen(debt: debt);
        },
      ),
      GoRoute(
        path: '/recurring',
        builder: (context, state) => const RecurringBillsScreen(),
      ),
      GoRoute(
        path: '/integration',
        builder: (context, state) => const BankIntegrationScreen(),
      ),
      GoRoute(
        path: '/open-banking-report',
        builder: (context, state) => const OpenBankingReportScreen(),
      ),
      GoRoute(
        path: '/investments',
        builder: (context, state) => const InvestmentPortfolioScreen(),
      ),
      GoRoute(
        path: '/investments/add',
        builder: (context, state) => const AddEditInvestmentScreen(),
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) {
          return MainScaffoldScreen(child: child);
        },
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (context, state) => const NoTransitionPage(child: HomeScreen()),
          ),
          GoRoute(
            path: '/transactions',
            pageBuilder: (context, state) => const NoTransitionPage(child: TransactionScreen()),
          ),
          GoRoute(
            path: '/budgets',
            pageBuilder: (context, state) => const NoTransitionPage(child: BudgetScreen()),
          ),
          GoRoute(
            path: '/reports',
            pageBuilder: (context, state) => const NoTransitionPage(child: AnalyticsScreen()),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => const NoTransitionPage(child: SettingsScreen()),
          ),
        ],
      ),
    ],
  );
});
