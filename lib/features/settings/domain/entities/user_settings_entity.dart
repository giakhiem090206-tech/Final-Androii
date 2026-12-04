class UserSettingsEntity {
  final String themeMode; // 'system', 'light', 'dark'
  final String seedColor; // 'green', 'blue', 'purple', 'orange', 'pink', 'teal'
  final String language; // 'vi', 'en'
  final String baseCurrency; // 'VND', 'USD', 'EUR', etc.
  final String firstDayOfWeek; // 'monday', 'sunday'
  final String defaultWalletId; // 'default' or wallet ID
  final String numberFormat; // 'comma' (1,234.56) or 'dot' (1.234,56)
  final bool remindersEnabled;
  final String reminderTime; // '09:00'
  final bool privateMode;
  final bool biometricsEnabled;

  const UserSettingsEntity({
    this.themeMode = 'system',
    this.seedColor = 'green',
    this.language = 'en',
    this.baseCurrency = 'VND',
    this.firstDayOfWeek = 'monday',
    this.defaultWalletId = 'default',
    this.numberFormat = 'comma',
    this.remindersEnabled = true,
    this.reminderTime = '09:00',
    this.privateMode = false,
    this.biometricsEnabled = false,
  });

  UserSettingsEntity copyWith({
    String? themeMode,
    String? seedColor,
    String? language,
    String? baseCurrency,
    String? firstDayOfWeek,
    String? defaultWalletId,
    String? numberFormat,
    bool? remindersEnabled,
    String? reminderTime,
    bool? privateMode,
    bool? biometricsEnabled,
  }) {
    return UserSettingsEntity(
      themeMode: themeMode ?? this.themeMode,
      seedColor: seedColor ?? this.seedColor,
      language: language ?? this.language,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      firstDayOfWeek: firstDayOfWeek ?? this.firstDayOfWeek,
      defaultWalletId: defaultWalletId ?? this.defaultWalletId,
      numberFormat: numberFormat ?? this.numberFormat,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      reminderTime: reminderTime ?? this.reminderTime,
      privateMode: privateMode ?? this.privateMode,
      biometricsEnabled: biometricsEnabled ?? this.biometricsEnabled,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'themeMode': themeMode,
      'seedColor': seedColor,
      'language': language,
      'baseCurrency': baseCurrency,
      'firstDayOfWeek': firstDayOfWeek,
      'defaultWalletId': defaultWalletId,
      'numberFormat': numberFormat,
      'remindersEnabled': remindersEnabled,
      'reminderTime': reminderTime,
      'privateMode': privateMode,
      'biometricsEnabled': biometricsEnabled,
    };
  }

  factory UserSettingsEntity.fromJson(Map<String, dynamic> json) {
    return UserSettingsEntity(
      themeMode: json['themeMode'] ?? 'system',
      seedColor: json['seedColor'] ?? 'green',
      language: json['language'] ?? 'en',
      baseCurrency: json['baseCurrency'] ?? 'VND',
      firstDayOfWeek: json['firstDayOfWeek'] ?? 'monday',
      defaultWalletId: json['defaultWalletId'] ?? 'default',
      numberFormat: json['numberFormat'] ?? 'comma',
      remindersEnabled: json['remindersEnabled'] ?? true,
      reminderTime: json['reminderTime'] ?? '09:00',
      privateMode: json['privateMode'] ?? false,
      biometricsEnabled: json['biometricsEnabled'] ?? false,
    );
  }
}
