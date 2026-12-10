import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage {
  arabic('ar'),
  english('en');

  const AppLanguage(this.code);

  final String code;

  static AppLanguage fromCode(String code) => switch (code) {
    'ar' => AppLanguage.arabic,
    'en' => AppLanguage.english,
    _ => throw FormatException('Unsupported app language: $code'),
  };
}

class AppSettings {
  const AppSettings({
    required this.language,
    required this.dailyGoal,
    required this.setupComplete,
    this.isDarkMode = false,
    this.isContinuousScroll = false,
  });

  final AppLanguage language;
  final int dailyGoal;
  final bool setupComplete;
  final bool isDarkMode;
  final bool isContinuousScroll;

  AppSettings copyWith({
    AppLanguage? language,
    int? dailyGoal,
    bool? setupComplete,
    bool? isDarkMode,
    bool? isContinuousScroll,
  }) {
    return AppSettings(
      language: language ?? this.language,
      dailyGoal: dailyGoal ?? this.dailyGoal,
      setupComplete: setupComplete ?? this.setupComplete,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      isContinuousScroll: isContinuousScroll ?? this.isContinuousScroll,
    );
  }
}

class ReadingProgress {
  const ReadingProgress({required this.lastPage, required this.pagesReadToday});

  final int lastPage;
  final Set<int> pagesReadToday;
}

abstract interface class AppStorage {
  Future<AppSettings> loadSettings();

  Future<void> saveSettings(AppSettings settings);

  Future<bool> loadTranslationPreference();

  Future<void> saveTranslationPreference(bool enabled);

  Future<ReadingProgress> loadProgress();

  Future<void> saveLastPage(int page);

  Future<void> markPageRead(int page);
}

class SharedPreferencesAppStorage implements AppStorage {
  SharedPreferencesAppStorage({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _languageKey = 'reader.language';
  static const _goalKey = 'reader.dailyGoal';
  static const _setupKey = 'reader.setupComplete';
  static const _darkModeKey = 'reader.darkMode';
  static const _continuousScrollKey = 'reader.continuousScroll';
  static const _translationKey = 'reader.translationEnabled';
  static const _lastPageKey = 'reader.lastPage';
  static const _pagesReadKey = 'reader.pagesReadToday';
  static const _pagesReadDateKey = 'reader.pagesReadDate';

  final SharedPreferencesAsync _preferences;

  @override
  Future<AppSettings> loadSettings() async {
    final languageCode = await _preferences.getString(_languageKey) ?? 'en';
    final dailyGoal = await _preferences.getInt(_goalKey) ?? 5;
    if (![5, 10, 20].contains(dailyGoal)) {
      throw FormatException('Unsupported daily reading goal: $dailyGoal');
    }

    return AppSettings(
      language: AppLanguage.fromCode(languageCode),
      dailyGoal: dailyGoal,
      setupComplete: await _preferences.getBool(_setupKey) ?? false,
      isDarkMode: await _preferences.getBool(_darkModeKey) ?? false,
      isContinuousScroll:
          await _preferences.getBool(_continuousScrollKey) ?? false,
    );
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    if (![5, 10, 20].contains(settings.dailyGoal)) {
      throw ArgumentError.value(settings.dailyGoal, 'dailyGoal');
    }
    await _preferences.setString(_languageKey, settings.language.code);
    await _preferences.setInt(_goalKey, settings.dailyGoal);
    await _preferences.setBool(_setupKey, settings.setupComplete);
    await _preferences.setBool(_darkModeKey, settings.isDarkMode);
    await _preferences.setBool(
      _continuousScrollKey,
      settings.isContinuousScroll,
    );
  }

  @override
  Future<bool> loadTranslationPreference() async {
    final enabled = await _preferences.getBool(_translationKey);
    return enabled ?? false;
  }

  @override
  Future<void> saveTranslationPreference(bool enabled) async {
    await _preferences.setBool(_translationKey, enabled);
  }

  @override
  Future<ReadingProgress> loadProgress() async {
    final lastPage = await _preferences.getInt(_lastPageKey) ?? 1;
    if (lastPage < 1 || lastPage > 604) {
      throw FormatException('Saved Quran page is out of range: $lastPage');
    }
    return ReadingProgress(
      lastPage: lastPage,
      pagesReadToday: await _readPagesReadToday(),
    );
  }

  @override
  Future<void> saveLastPage(int page) async {
    _validatePage(page);
    await _preferences.setInt(_lastPageKey, page);
  }

  @override
  Future<void> markPageRead(int page) async {
    _validatePage(page);
    final pages = await _readPagesReadToday();
    pages.add(page);
    await _preferences.setString(_pagesReadDateKey, _todayKey());
    await _preferences.setString(
      _pagesReadKey,
      jsonEncode(pages.toList()..sort()),
    );
  }

  Future<Set<int>> _readPagesReadToday() async {
    final savedDate = await _preferences.getString(_pagesReadDateKey);
    if (savedDate != _todayKey()) {
      return <int>{};
    }

    final encoded = await _preferences.getString(_pagesReadKey);
    if (encoded == null) {
      return <int>{};
    }
    final decoded = jsonDecode(encoded);
    if (decoded is! List<dynamic>) {
      throw const FormatException('Saved daily page progress is not a list.');
    }

    final pages = <int>{};
    for (final value in decoded) {
      if (value is! int || value < 1 || value > 604) {
        throw const FormatException('Saved daily page progress is invalid.');
      }
      pages.add(value);
    }
    return pages;
  }

  static String _todayKey() {
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return '${now.year}-$month-$day';
  }

  static void _validatePage(int page) {
    if (page < 1 || page > 604) {
      throw ArgumentError.value(page, 'page', 'Must be between 1 and 604.');
    }
  }
}
