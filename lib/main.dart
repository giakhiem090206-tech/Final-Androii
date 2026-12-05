import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/localization/locale_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'features/auth/presentation/screens/app_lock_screen.dart';
import 'features/auth/presentation/widgets/security_lifecycle_observer.dart';
import 'features/budget/domain/services/budget_calculation_service.dart';
import 'features/budget/domain/usecases/evaluate_budget_thresholds_use_case.dart';
import 'features/budget/presentation/providers/budget_providers.dart';
import 'features/data_management/data/firestore_persistence_config.dart';
import 'features/transaction/presentation/providers/transaction_providers.dart';
import 'firebase_options.dart';
import 'l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    // Most common cause: android/app/google-services.json (or iOS plist) has not been generated yet.
    runApp(FirebaseSetupRequiredApp(error: e));
    return;
  }
  // F15: offline-first – reads/writes work without network and sync when it returns.
  FirestorePersistenceConfig.initializePersistence();

  final sharedPreferences = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
      ],
      child: const FinalApp(),
    ),
  );
}

class FinalApp extends ConsumerWidget {
  const FinalApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeSettings = ref.watch(themeControllerProvider);
    final locale = ref.watch(localeControllerProvider);
    final router = ref.watch(appRouterProvider);

    // F10: fire a local notification the first time a budget crosses 80% / 100% in a period.
    ref.listen<AsyncValue<List<BudgetSummary>>>(budgetSummariesProvider, (_, next) {
      final summaries = next.valueOrNull;
      if (summaries == null) return;
      final prefs = ref.read(sharedPreferencesProvider);
      final useCase = EvaluateBudgetThresholdsUseCase();
      final categories = ref.read(categoriesStreamProvider).valueOrNull ?? const [];
      for (final summary in summaries) {
        final name = categories.where((c) => c.id == summary.budget.categoryId).map((c) => c.name).firstOrNull;
        useCase.execute(summary: summary, prefs: prefs, categoryName: name);
      }
    });

    return MaterialApp.router(
      title: 'Final Expense Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(themeSettings.seedColor),
      darkTheme: AppTheme.darkTheme(themeSettings.seedColor),
      themeMode: themeSettings.themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return SecurityLifecycleObserver(
          child: AppLockScreen(
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      routerConfig: router,
    );
  }
}

/// Shown instead of crashing when Firebase has not been configured for this build.
class FirebaseSetupRequiredApp extends StatelessWidget {
  final Object error;

  const FirebaseSetupRequiredApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.cloud_off, size: 48, color: Colors.orange),
                const SizedBox(height: 16),
                const Text('Firebase is not configured',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                const Text(
                  'Run these commands in the project folder, then rebuild:\n\n'
                  '  dart pub global activate flutterfire_cli\n'
                  '  flutterfire configure\n\n'
                  'This creates android/app/google-services.json for your Firebase project.',
                ),
                const SizedBox(height: 16),
                Text('Details: $error', style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
