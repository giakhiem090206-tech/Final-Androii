import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/currency/domain/currency_model.dart';
import '../../../../core/currency/presentation/providers/currency_providers.dart';
import '../../../../core/currency/presentation/widgets/currency_switcher_widget.dart';
import '../../../../core/currency/presentation/widgets/rates_updated_badge.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(userSettingsProvider);
    final lockState = ref.watch(appLockProvider);
    final baseCurrency = ref.watch(baseCurrencyProvider);
    final displayCurrency = ref.watch(displayCurrencyProvider);
    final l10n = AppLocalizations.of(context);

    Widget section(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(text,
              style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsTitle),
        actions: const [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.0),
            child: Center(child: CurrencySwitcherWidget()),
          ),
        ],
      ),
      body: ListView(
        children: [
          section(l10n.appearanceLanguage),
          ListTile(
            title: Text(l10n.themeMode),
            trailing: DropdownButton<String>(
              value: settings.themeMode,
              onChanged: (mode) {
                if (mode != null) {
                  ref.read(userSettingsProvider.notifier).updateSettings(
                        settings.copyWith(themeMode: mode),
                      );
                }
              },
              items: [
                DropdownMenuItem(value: 'system', child: Text(l10n.system)),
                DropdownMenuItem(value: 'light', child: Text(l10n.light)),
                DropdownMenuItem(value: 'dark', child: Text(l10n.dark)),
              ],
            ),
          ),
          ListTile(
            title: Text(l10n.accentColor),
            trailing: DropdownButton<AppSeedColor>(
              value: AppSeedColor.values.firstWhere(
                (e) => e.name == settings.seedColor,
                orElse: () => AppSeedColor.green,
              ),
              onChanged: (color) {
                if (color != null) {
                  ref.read(userSettingsProvider.notifier).updateSettings(
                        settings.copyWith(seedColor: color.name),
                      );
                }
              },
              items: AppSeedColor.values.map((color) {
                return DropdownMenuItem(
                  value: color,
                  child: Text(color.name.toUpperCase()),
                );
              }).toList(),
            ),
          ),
          ListTile(
            title: Text(l10n.language),
            subtitle: Text(settings.language == 'vi' ? 'Tiếng Việt' : 'English'),
            trailing: DropdownButton<String>(
              value: settings.language,
              onChanged: (lang) {
                if (lang != null) {
                  ref.read(userSettingsProvider.notifier).updateSettings(
                        settings.copyWith(language: lang),
                      );
                }
              },
              items: const [
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'vi', child: Text('Tiếng Việt')),
              ],
            ),
          ),
          const Divider(),
          section(l10n.financialPreferences),
          ListTile(
            title: Text(l10n.baseCurrency),
            subtitle: Text(settings.baseCurrency),
            trailing: DropdownButton<String>(
              value: baseCurrency,
              onChanged: (code) {
                if (code != null) {
                  ref.read(baseCurrencyProvider.notifier).setBaseCurrency(code);
                  ref.read(userSettingsProvider.notifier).updateSettings(
                        settings.copyWith(baseCurrency: code),
                      );
                }
              },
              items: Currency.supportedCurrencies.map((c) {
                return DropdownMenuItem(value: c.code, child: Text('${c.code} (${c.symbol})'));
              }).toList(),
            ),
          ),
          ListTile(
            title: Text(l10n.displayCurrency),
            subtitle: Text(displayCurrency),
            trailing: DropdownButton<String>(
              value: displayCurrency,
              onChanged: (code) {
                if (code != null) {
                  ref.read(displayCurrencyProvider.notifier).setDisplayCurrency(code);
                }
              },
              items: Currency.supportedCurrencies.map((c) {
                return DropdownMenuItem(value: c.code, child: Text('${c.code} (${c.symbol})'));
              }).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.exchangeRatesStatus, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                const RatesUpdatedBadge(),
              ],
            ),
          ),
          ListTile(
            title: Text(l10n.firstDayOfWeek),
            trailing: DropdownButton<String>(
              value: settings.firstDayOfWeek,
              onChanged: (day) {
                if (day != null) {
                  ref.read(userSettingsProvider.notifier).updateSettings(
                        settings.copyWith(firstDayOfWeek: day),
                      );
                }
              },
              items: const [
                DropdownMenuItem(value: 'monday', child: Text('Monday')),
                DropdownMenuItem(value: 'sunday', child: Text('Sunday')),
              ],
            ),
          ),
          ListTile(
            title: Text(l10n.defaultWallet),
            trailing: DropdownButton<String>(
              value: settings.defaultWalletId,
              onChanged: (wallet) {
                if (wallet != null) {
                  ref.read(userSettingsProvider.notifier).updateSettings(
                        settings.copyWith(defaultWalletId: wallet),
                      );
                }
              },
              items: const [
                DropdownMenuItem(value: 'default', child: Text('Default Wallet')),
                DropdownMenuItem(value: 'cash', child: Text('Cash Wallet')),
                DropdownMenuItem(value: 'bank', child: Text('Bank Account')),
              ],
            ),
          ),
          ListTile(
            title: Text(l10n.numberFormat),
            trailing: DropdownButton<String>(
              value: settings.numberFormat,
              onChanged: (format) {
                if (format != null) {
                  ref.read(userSettingsProvider.notifier).updateSettings(
                        settings.copyWith(numberFormat: format),
                      );
                }
              },
              items: const [
                DropdownMenuItem(value: 'comma', child: Text('1,234.56 (US)')),
                DropdownMenuItem(value: 'dot', child: Text('1.234,56 (EU/VN)')),
              ],
            ),
          ),
          const Divider(),
          section(l10n.remindersNotifications),
          SwitchListTile(
            title: Text(l10n.dailyReminders),
            subtitle: Text(l10n.dailyRemindersDesc),
            value: settings.remindersEnabled,
            onChanged: (val) {
              ref.read(userSettingsProvider.notifier).updateSettings(
                    settings.copyWith(remindersEnabled: val),
                  );
            },
          ),
          ListTile(
            title: Text(l10n.reminderTime),
            subtitle: Text(settings.reminderTime),
            trailing: const Icon(Icons.access_time),
            onTap: () async {
              final time = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(
                  hour: int.parse(settings.reminderTime.split(':')[0]),
                  minute: int.parse(settings.reminderTime.split(':')[1]),
                ),
              );
              if (time != null && context.mounted) {
                final timeStr = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                ref.read(userSettingsProvider.notifier).updateSettings(
                      settings.copyWith(reminderTime: timeStr),
                    );
              }
            },
          ),
          const Divider(),
          section(l10n.securityPrivacy),
          SwitchListTile(
            title: Text(l10n.privateMode),
            subtitle: Text(l10n.privateModeDesc),
            value: settings.privateMode,
            onChanged: (val) {
              ref.read(userSettingsProvider.notifier).updateSettings(
                    settings.copyWith(privateMode: val),
                  );
            },
          ),
          SwitchListTile(
            title: Text(l10n.biometricAuth),
            subtitle: Text(l10n.biometricAuthDesc),
            value: lockState.isBiometricsEnabled,
            onChanged: (val) async {
              await ref.read(appLockProvider.notifier).setBiometricsEnabled(val);
              ref.read(userSettingsProvider.notifier).updateSettings(
                    settings.copyWith(biometricsEnabled: val),
                  );
            },
          ),
          ListTile(
            title: Text(l10n.changePin),
            subtitle: Text(lockState.hasPinSet ? l10n.pinConfigured : l10n.noPinSet),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showPinDialog(context, ref),
          ),
          const Divider(),
          section(l10n.recurringBills),
          ListTile(
            leading: const Icon(Icons.repeat, color: Colors.blue),
            title: Text(l10n.manageRecurringBills),
            subtitle: Text(l10n.manageRecurringBillsDesc),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/recurring'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.orange),
            title: Text(l10n.logout),
            onTap: () async {
              final signOutUseCase = ref.read(signOutUseCaseProvider);
              await signOutUseCase();
              if (context.mounted) {
                context.go('/login');
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: Text(l10n.deleteAccount, style: const TextStyle(color: Colors.red)),
            onTap: () => _confirmDeleteAccount(context, ref),
          ),
        ],
      ),
    );
  }

  void _showPinDialog(BuildContext context, WidgetRef ref) {
    final pinController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Set Security PIN'),
        content: TextField(
          controller: pinController,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 6,
          decoration: const InputDecoration(
            labelText: 'Enter 4 or 6-digit PIN',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final pin = pinController.text.trim();
              if (pin.length >= 4) {
                await ref.read(appLockProvider.notifier).setPin(pin);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('PIN updated successfully')),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAccount(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text('Are you sure you want to delete your account? All your data will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              try {
                final deleteUseCase = ref.read(deleteAccountUseCaseProvider);
                await deleteUseCase();
                if (context.mounted) {
                  Navigator.pop(context);
                  context.go('/login');
                }
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to delete account: $e')),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
