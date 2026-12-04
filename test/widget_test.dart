import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:final_app/core/widgets/empty_state.dart';
import 'package:final_app/features/budget/domain/entities/budget_entity.dart';
import 'package:final_app/features/budget/domain/entities/budget_period.dart';
import 'package:final_app/features/budget/domain/services/budget_calculation_service.dart';
import 'package:final_app/features/budget/presentation/screens/budget_detail_screen.dart';
import 'package:final_app/l10n/app_localizations.dart';

void main() {
  testWidgets('EmptyState shows title, message and fires its action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: EmptyState(
          title: 'No Budgets',
          message: 'Create one to start tracking',
          actionLabel: 'Add Budget',
          onAction: () => tapped = true,
        ),
      ),
    ));

    expect(find.text('No Budgets'), findsOneWidget);
    expect(find.text('Create one to start tracking'), findsOneWidget);
    await tester.tap(find.text('Add Budget'));
    expect(tapped, isTrue);
  });

  testWidgets('BudgetDetailScreen renders spending figures and suggestions', (tester) async {
    final budget = BudgetEntity(
      id: 'b1',
      categoryId: 'Food',
      limitAmount: 1000000,
      period: BudgetPeriod.monthly,
      startDate: DateTime(2025, 5, 1),
      endDate: DateTime(2025, 5, 31),
    );
    final summary = BudgetCalculationService().calculateSummary(budget: budget, transactions: const []);

    await tester.pumpWidget(ProviderScope(child: MaterialApp(home: BudgetDetailScreen(summary: summary))));

    expect(find.text('Food'), findsOneWidget);
    expect(find.text('1.000.000 ₫'), findsWidgets); // formatted with thousands separators
    expect(find.text('Spending adjustment suggestions'), findsOneWidget);
    expect(find.byIcon(Icons.lightbulb_outline), findsWidgets);
  });

  testWidgets('Vietnamese locale translates navigation labels', (tester) async {
    late AppLocalizations l10n;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('vi'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Builder(builder: (context) {
        l10n = AppLocalizations.of(context);
        return Text(l10n.homeTab);
      }),
    ));

    expect(find.text('Trang chủ'), findsOneWidget);
    expect(l10n.budgetsTab, 'Ngân sách');
  });
}
