import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_storage.dart';
import 'app_strings.dart';
import 'quran_repository.dart';
import 'screens.dart';

class ZakerniShukranApp extends StatefulWidget {
  const ZakerniShukranApp({super.key, this.storage});

  final AppStorage? storage;

  @override
  State<ZakerniShukranApp> createState() => _ZakerniShukranAppState();
}

class _ZakerniShukranAppState extends State<ZakerniShukranApp> {
  static const _forest = Color(0xFF176B58);
  static const _canvas = Color(0xFFF7F7F1);
  static const _darkCanvas = Color(0xFF121A17);

  late final AppStorage _storage =
      widget.storage ?? SharedPreferencesAppStorage();
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final QuranRepository _quranRepository = QuranRepository();
  AppSettings? _settings;
  ReadingProgress? _progress;
  Object? _loadError;
  bool _isLoading = true;
  bool _setupDialogScheduled = false;

  @override
  void initState() {
    super.initState();
    _loadAppState();
  }

  Future<void> _loadAppState() async {
    try {
      final settings = await _storage.loadSettings();
      final progress = await _storage.loadProgress();
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _progress = progress;
        _loadError = null;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _isLoading = false;
      });
    }
  }

  void _scheduleFirstLaunchSetup() {
    if (_settings == null ||
        _settings!.setupComplete ||
        _setupDialogScheduled) {
      return;
    }
    _setupDialogScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _showFirstLaunchSetup(),
    );
  }

  Future<void> _showFirstLaunchSetup() async {
    final dialogContext = _navigatorKey.currentContext;
    if (!mounted || _settings == null || dialogContext == null) return;

    final language = await showDialog<AppLanguage>(
      context: dialogContext,
      barrierDismissible: false,
      builder: (_) => const LanguageSetupDialog(),
    );
    if (!mounted) return;
    if (language == null) {
      _setupDialogScheduled = false;
      _scheduleFirstLaunchSetup();
      return;
    }
    setState(() => _settings = _settings!.copyWith(language: language));

    final goalContext = _navigatorKey.currentContext;
    if (!mounted || goalContext == null || !goalContext.mounted) return;
    final goal = await showDialog<int>(
      context: goalContext,
      barrierDismissible: false,
      builder: (_) => GoalSetupDialog(language: language),
    );
    if (!mounted) return;
    if (goal == null) {
      _setupDialogScheduled = false;
      _scheduleFirstLaunchSetup();
      return;
    }

    final settings = _settings!.copyWith(
      language: language,
      dailyGoal: goal,
      setupComplete: true,
    );
    try {
      await _saveSettings(settings);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _isLoading = false;
      });
    }
  }

  Future<void> _saveSettings(AppSettings settings) async {
    await _storage.saveSettings(settings);
    if (!mounted) return;
    setState(() => _settings = settings);
  }

  Future<void> _saveDarkMode(bool isDarkMode) async {
    final settings = _settings;
    if (settings == null) {
      throw StateError('Application settings are not loaded.');
    }
    await _saveSettings(settings.copyWith(isDarkMode: isDarkMode));
  }

  Future<void> _refreshProgress() async {
    final progress = await _storage.loadProgress();
    if (!mounted) return;
    setState(() => _progress = progress);
  }

  @override
  Widget build(BuildContext context) {
    final language = _settings?.language ?? AppLanguage.english;
    return MaterialApp(
      title: 'Zakerni Shukran',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      locale: Locale(language.code),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      themeMode: _settings?.isDarkMode == true
          ? ThemeMode.dark
          : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: _forest, surface: _canvas),
        scaffoldBackgroundColor: _canvas,
        appBarTheme: const AppBarTheme(
          backgroundColor: _canvas,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _forest,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: _darkCanvas,
        appBarTheme: const AppBarTheme(
          backgroundColor: _darkCanvas,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      builder: (context, child) => Directionality(
        textDirection: language == AppLanguage.arabic
            ? TextDirection.rtl
            : TextDirection.ltr,
        child: child ?? const SizedBox.shrink(),
      ),
      home: _buildHome(),
    );
  }

  Widget _buildHome() {
    if (_isLoading) {
      return const _StartupScreen();
    }
    if (_loadError case final error?) {
      return _StartupErrorScreen(error: error, onRetry: _retry);
    }
    final settings = _settings;
    final progress = _progress;
    if (settings == null || progress == null) {
      return const _StartupErrorScreen(
        error: 'Application settings were not loaded.',
      );
    }
    _scheduleFirstLaunchSetup();
    return HomeScreen(
      settings: settings,
      progress: progress,
      storage: _storage,
      repository: _quranRepository,
      onProgressChanged: _refreshProgress,
      onSettingsChanged: _saveSettings,
      onDarkModeChanged: _saveDarkMode,
    );
  }

  Future<void> _retry() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
      _setupDialogScheduled = false;
    });
    await _loadAppState();
  }
}

class _StartupScreen extends StatelessWidget {
  const _StartupScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = const AppStrings(AppLanguage.english);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(strings.errorTitle),
              const SizedBox(height: 8),
              Text(error.toString(), textAlign: TextAlign.center),
              if (onRetry != null) ...[
                const SizedBox(height: 16),
                FilledButton(onPressed: onRetry, child: Text(strings.retry)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
