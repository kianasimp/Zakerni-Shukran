import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import 'app_storage.dart';
import 'app_strings.dart';
import 'quran_repository.dart';

class LanguageSetupDialog extends StatefulWidget {
  const LanguageSetupDialog({super.key});

  @override
  State<LanguageSetupDialog> createState() => _LanguageSetupDialogState();
}

class _LanguageSetupDialogState extends State<LanguageSetupDialog> {
  AppLanguage _language = AppLanguage.english;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Choose your language / اختر لغتك'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RadioGroup<AppLanguage>(
            groupValue: _language,
            onChanged: (value) {
              if (value != null) setState(() => _language = value);
            },
            child: const Column(
              children: [
                RadioListTile<AppLanguage>(
                  value: AppLanguage.english,
                  title: Text('English'),
                ),
                RadioListTile<AppLanguage>(
                  value: AppLanguage.arabic,
                  title: Text('العربية'),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context, _language),
          child: const Text('Continue'),
        ),
      ],
    );
  }
}

class GoalSetupDialog extends StatefulWidget {
  const GoalSetupDialog({required this.language, super.key});

  final AppLanguage language;

  @override
  State<GoalSetupDialog> createState() => _GoalSetupDialogState();
}

class _GoalSetupDialogState extends State<GoalSetupDialog> {
  int _goal = 5;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(widget.language);
    return AlertDialog(
      title: Text(strings.goalPrompt),
      content: Wrap(
        spacing: 8,
        children: [5, 10, 20]
            .map(
              (goal) => ChoiceChip(
                label: Text('$goal'),
                selected: _goal == goal,
                onSelected: (_) => setState(() => _goal = goal),
              ),
            )
            .toList(),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context, _goal),
          child: Text(strings.save),
        ),
      ],
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.settings,
    required this.progress,
    required this.storage,
    required this.repository,
    required this.onProgressChanged,
    required this.onSettingsChanged,
    required this.onDarkModeChanged,
    super.key,
  });

  final AppSettings settings;
  final ReadingProgress progress;
  final AppStorage storage;
  final QuranRepository repository;
  final Future<void> Function() onProgressChanged;
  final Future<void> Function(AppSettings) onSettingsChanged;
  final Future<void> Function(bool) onDarkModeChanged;

  Future<void> _openReader(
    BuildContext context, {
    required int page,
    required bool dailyReading,
  }) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => QuranReaderScreen(
          initialPage: page,
          dailyReading: dailyReading,
          dailyGoal: settings.dailyGoal,
          language: settings.language,
          continuousScroll: settings.isContinuousScroll,
          storage: storage,
          repository: repository,
        ),
      ),
    );
    await onProgressChanged();
  }

  Future<void> _openSettings(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          settings: settings,
          onSave: onSettingsChanged,
          onDarkModeChanged: onDarkModeChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(settings.language);
    final pagesRead = progress.pagesReadToday.length;
    final progressValue = (pagesRead / settings.dailyGoal).clamp(0.0, 1.0);
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, _) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: const Color(0xFF176B58),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(
                            Icons.menu_book_rounded,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            strings.appName,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          tooltip: strings.settings,
                          onPressed: () => _openSettings(context),
                          icon: const Icon(Icons.settings_outlined),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Text(
                      strings.greeting,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 18),
                    _DailyProgressCard(
                      strings: strings,
                      pagesRead: pagesRead,
                      goal: settings.dailyGoal,
                      progress: progressValue,
                      currentPage: progress.lastPage,
                      onTap: () => _openReader(
                        context,
                        page: progress.lastPage,
                        dailyReading: true,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: _FeatureCard(
                            icon: Icons.menu_book_rounded,
                            title: strings.quran,
                            onTap: () => Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (_) => SurahListScreen(
                                  language: settings.language,
                                  repository: repository,
                                  lastVisitedPage: progress.lastPage,
                                  onSurahSelected: (page) async {
                                    try {
                                      await storage.saveLastPage(page);
                                      if (!context.mounted) return;
                                      await Navigator.of(context).push<void>(
                                        MaterialPageRoute<void>(
                                          builder: (_) => QuranReaderScreen(
                                            initialPage: page,
                                            dailyReading: false,
                                            dailyGoal: settings.dailyGoal,
                                            language: settings.language,
                                            continuousScroll:
                                                settings.isContinuousScroll,
                                            storage: storage,
                                            repository: repository,
                                          ),
                                        ),
                                      );
                                      await onProgressChanged();
                                    } catch (error) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                              SnackBar(
                                                content: Text(error.toString()),
                                              ),
                                            );
                                      }
                                    }
                                  },
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _FeatureCard(
                            icon: Icons.graphic_eq_rounded,
                            title: strings.telawa,
                            onTap: () => Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (_) => FeaturePlaceholderScreen(
                                  language: settings.language,
                                  title: strings.telawa,
                                  message: strings.telawaInfo,
                                  icon: Icons.graphic_eq_rounded,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _FeatureCard(
                      icon: Icons.record_voice_over_rounded,
                      title: strings.tafseer,
                      onTap: () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => FeaturePlaceholderScreen(
                            language: settings.language,
                            title: strings.tafseer,
                            message: strings.tafseerInfo,
                            icon: Icons.record_voice_over_rounded,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DailyProgressCard extends StatelessWidget {
  const _DailyProgressCard({
    required this.strings,
    required this.pagesRead,
    required this.goal,
    required this.progress,
    required this.currentPage,
    required this.onTap,
  });

  final AppStrings strings;
  final int pagesRead;
  final int goal;
  final double progress;
  final int currentPage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF176B58),
      borderRadius: BorderRadius.circular(26),
      child: SizedBox(
        width: double.infinity,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            child: Column(
              children: [
                Text(
                  strings.dailyReading,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: 166,
                  height: 166,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 10,
                          backgroundColor: Colors.white24,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$pagesRead / $goal',
                            textDirection: TextDirection.ltr,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          Text(
                            strings.pagesToday,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: Colors.white70),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  '${strings.continueReading} · ${strings.page} $currentPage',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(icon, color: colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SurahListScreen extends StatefulWidget {
  const SurahListScreen({
    required this.language,
    required this.repository,
    required this.lastVisitedPage,
    required this.onSurahSelected,
    super.key,
  });

  final AppLanguage language;
  final QuranRepository repository;
  final int lastVisitedPage;
  final ValueChanged<int> onSurahSelected;

  @override
  State<SurahListScreen> createState() => _SurahListScreenState();
}

class _SurahListScreenState extends State<SurahListScreen> {
  late final Future<_SurahListData> _surahDataFuture = _loadSurahData();
  String _query = '';

  Future<_SurahListData> _loadSurahData() async {
    final surahsFuture = widget.repository.loadSurahs();
    final lastVisitedSurahFuture = widget.repository.startSurahForPage(
      widget.lastVisitedPage,
    );
    return _SurahListData(
      surahs: await surahsFuture,
      lastVisitedSurahId: await lastVisitedSurahFuture,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(widget.language);
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(strings.quran)),
      body: FutureBuilder<_SurahListData>(
        future: _surahDataFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _ErrorPanel(error: snapshot.error!);
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data!;
          final surahs = data.surahs.where((surah) {
            final query = _query.trim().toLowerCase();
            return query.isEmpty ||
                surah.nameArabic.contains(query) ||
                surah.transliteration.toLowerCase().contains(query) ||
                surah.nameEnglish.toLowerCase().contains(query);
          }).toList();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: strings.surahs,
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: colorScheme.surfaceContainerHighest,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: surahs.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, indent: 72),
                  itemBuilder: (context, index) {
                    final surah = surahs[index];
                    final isLastVisited = surah.id == data.lastVisitedSurahId;
                    return Material(
                      color: isLastVisited
                          ? colorScheme.primaryContainer
                          : Colors.transparent,
                      child: InkWell(
                        onTap: () async {
                          final page = await widget.repository
                              .firstPageForSurah(surah.id);
                          if (context.mounted) {
                            widget.onSurahSelected(page);
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            textDirection: TextDirection.ltr,
                            children: [
                              Expanded(
                                child: Text(
                                  surah.nameEnglish,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.left,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      surah.nameArabic,
                                      textDirection: TextDirection.rtl,
                                      textAlign: TextAlign.right,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${surah.totalVerses} ${strings.verses}',
                                      textDirection: TextDirection.rtl,
                                      textAlign: TextAlign.right,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              CircleAvatar(
                                backgroundColor: colorScheme.primaryContainer,
                                foregroundColor: colorScheme.onPrimaryContainer,
                                child: Text('${surah.id}'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SurahListData {
  const _SurahListData({
    required this.surahs,
    required this.lastVisitedSurahId,
  });

  final List<Surah> surahs;
  final int lastVisitedSurahId;
}

class QuranReaderScreen extends StatefulWidget {
  const QuranReaderScreen({
    required this.initialPage,
    required this.dailyReading,
    required this.dailyGoal,
    required this.language,
    required this.continuousScroll,
    required this.storage,
    required this.repository,
    super.key,
  });

  final int initialPage;
  final bool dailyReading;
  final int dailyGoal;
  final AppLanguage language;
  final bool continuousScroll;
  final AppStorage storage;
  final QuranRepository repository;

  @override
  State<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends State<QuranReaderScreen> {
  late int _pageNumber = widget.initialPage;
  late int _lastPersistedPage = widget.initialPage;
  late int _continuousScrollCursor = widget.initialPage;
  final Map<int, Future<_ReaderContent>> _pageContentCache = {};
  Future<void> _pageReadQueue = Future<void>.value();
  late Future<_ReaderContent> _contentFuture = _contentForPage(_pageNumber);
  final ItemScrollController _continuousScrollController =
      ItemScrollController();
  final ItemPositionsListener _itemPositionsListener =
      ItemPositionsListener.create();
  double? _sliderPreviewPage;
  bool _showTranslation = false;
  bool _translationPreferenceLoaded = false;
  bool _savingTranslationPreference = false;
  bool _userScrollOccurred = false;
  bool _saving = false;
  bool _goalReached = false;

  @override
  void initState() {
    super.initState();
    _itemPositionsListener.itemPositions.addListener(
      _handleContinuousPositionChange,
    );
    _loadTranslationPreference();
  }

  @override
  void dispose() {
    _itemPositionsListener.itemPositions.removeListener(
      _handleContinuousPositionChange,
    );
    super.dispose();
  }

  Future<void> _loadTranslationPreference() async {
    try {
      final enabled = await widget.storage.loadTranslationPreference();
      if (!mounted) return;
      setState(() {
        _showTranslation = enabled;
        _translationPreferenceLoaded = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _translationPreferenceLoaded = true);
      _showError(error);
    }
  }

  Future<void> _toggleTranslation() async {
    if (!_translationPreferenceLoaded || _savingTranslationPreference) return;
    final previousValue = _showTranslation;
    final enabled = !previousValue;
    setState(() {
      _showTranslation = enabled;
      _savingTranslationPreference = true;
    });
    try {
      await widget.storage.saveTranslationPreference(enabled);
    } catch (error) {
      if (mounted) {
        setState(() => _showTranslation = previousValue);
        _showError(error);
      }
    } finally {
      if (mounted) setState(() => _savingTranslationPreference = false);
    }
  }

  Future<_ReaderContent> _loadContent(int page) async {
    final readingPage = await widget.repository.loadPage(page);
    final surahs = await widget.repository.loadSurahs();
    return _ReaderContent(page: readingPage, surahs: surahs);
  }

  Future<_ReaderContent> _contentForPage(int page) {
    return _pageContentCache.putIfAbsent(page, () => _loadContent(page));
  }

  int? _visibleContinuousPage() {
    ItemPosition? closest;
    var closestDistance = double.infinity;
    for (final position in _itemPositionsListener.itemPositions.value) {
      if (position.itemTrailingEdge <= 0 || position.itemLeadingEdge >= 1) {
        continue;
      }
      final distance = position.itemLeadingEdge > 0.5
          ? position.itemLeadingEdge - 0.5
          : position.itemTrailingEdge < 0.5
          ? 0.5 - position.itemTrailingEdge
          : 0.0;
      if (distance < closestDistance) {
        closest = position;
        closestDistance = distance;
      }
    }
    return closest == null ? null : closest.index + 1;
  }

  void _handleContinuousPositionChange() {
    if (!widget.continuousScroll) return;
    final visiblePage = _visibleContinuousPage();
    if (visiblePage == null || visiblePage == _pageNumber) return;
    if (_userScrollOccurred) {
      if (visiblePage > _continuousScrollCursor) {
        for (var page = _continuousScrollCursor; page < visiblePage; page++) {
          _queuePageRead(page);
        }
      }
      _continuousScrollCursor = visiblePage;
    }
    setState(() => _pageNumber = visiblePage);
  }

  bool _handleContinuousScrollNotification(ScrollNotification notification) {
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _userScrollOccurred = true;
    }
    if (notification is UserScrollNotification &&
        notification.direction != ScrollDirection.idle) {
      _userScrollOccurred = true;
    }
    if (notification is ScrollEndNotification) {
      final visiblePage = _visibleContinuousPage();
      if (visiblePage != null && _userScrollOccurred) {
        _queuePageRead(visiblePage);
        _handleContinuousPositionChange();
        unawaited(_saveContinuousPosition(visiblePage));
      }
      _userScrollOccurred = false;
    }
    return false;
  }

  void _queuePageRead(int page) {
    _pageReadQueue = _pageReadQueue.then((_) async {
      try {
        await widget.storage.markPageRead(page);
        final progress = await widget.storage.loadProgress();
        if (mounted &&
            progress.pagesReadToday.length >= widget.dailyGoal &&
            !_goalReached) {
          setState(() => _goalReached = true);
        }
      } catch (error) {
        _showError(error);
      }
    });
  }

  Future<void> _saveContinuousPosition(int page) async {
    if (page == _lastPersistedPage) return;
    try {
      await widget.storage.saveLastPage(page);
      _lastPersistedPage = page;
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _seekToPage(int page) async {
    setState(() => _sliderPreviewPage = null);
    if (_saving) return;
    try {
      await widget.storage.saveLastPage(page);
      _lastPersistedPage = page;
      if (!mounted) return;
      if (widget.continuousScroll) {
        _continuousScrollCursor = page;
        _userScrollOccurred = false;
        if (_continuousScrollController.isAttached) {
          _continuousScrollController.jumpTo(index: page - 1);
        }
        setState(() {
          _pageNumber = page;
          _goalReached = false;
        });
      } else {
        _goToPage(page);
      }
    } catch (error) {
      _showError(error);
    }
  }

  void _goToPage(int page) {
    _continuousScrollCursor = page;
    _userScrollOccurred = false;
    if (widget.continuousScroll && _continuousScrollController.isAttached) {
      _continuousScrollController.jumpTo(index: page - 1);
    }
    setState(() {
      _pageNumber = page;
      _goalReached = false;
      _sliderPreviewPage = null;
      _contentFuture = _contentForPage(page);
    });
  }

  Future<void> _previousPage() async {
    if (_pageNumber <= 1 || _saving) return;
    await _saveProgress(_pageNumber - 1);
    if (mounted) _goToPage(_pageNumber - 1);
  }

  Future<void> _nextPage() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.storage.markPageRead(_pageNumber);
      final pagesReadToday =
          (await widget.storage.loadProgress()).pagesReadToday.length;
      if (_pageNumber < 604) {
        final nextPage = _pageNumber + 1;
        await widget.storage.saveLastPage(nextPage);
        _lastPersistedPage = nextPage;
        if (mounted) {
          _goToPage(nextPage);
          if (pagesReadToday >= widget.dailyGoal) {
            setState(() => _goalReached = true);
          }
        }
      } else {
        await widget.storage.saveLastPage(_pageNumber);
        _lastPersistedPage = _pageNumber;
        if (mounted) {
          setState(() => _goalReached = pagesReadToday >= widget.dailyGoal);
        }
      }
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted && _saving) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _saveProgress(int page) async {
    try {
      await widget.storage.saveLastPage(page);
      _lastPersistedPage = page;
    } catch (error) {
      _showError(error);
    }
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(error.toString())));
  }

  Future<void> _openSurahPicker() async {
    final page = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (_) => SurahListScreen(
          language: widget.language,
          repository: widget.repository,
          lastVisitedPage: _pageNumber,
          onSurahSelected: (page) => Navigator.of(context).pop(page),
        ),
      ),
    );
    if (page == null || !mounted) return;
    await _saveProgress(page);
    _goToPage(page);
  }

  Widget _buildPageContent(int page, {bool continuous = false}) {
    return FutureBuilder<_ReaderContent>(
      future: continuous ? _contentForPage(page) : _contentFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _ErrorPanel(error: snapshot.error!);
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return _ReadingPageView(
          content: snapshot.data!,
          language: widget.language,
          showTranslation: _showTranslation,
          continuousScroll: continuous,
        );
      },
    );
  }

  Widget _buildContinuousPages() {
    return NotificationListener<ScrollNotification>(
      onNotification: _handleContinuousScrollNotification,
      child: ScrollablePositionedList.builder(
        initialScrollIndex: _pageNumber - 1,
        itemCount: 604,
        itemScrollController: _continuousScrollController,
        itemPositionsListener: _itemPositionsListener,
        padding: EdgeInsets.fromLTRB(
          0,
          8,
          0,
          MediaQuery.sizeOf(context).height / 2,
        ),
        itemBuilder: (context, index) =>
            _buildPageContent(index + 1, continuous: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(widget.language);
    final colorScheme = Theme.of(context).colorScheme;
    final displayedPage = _sliderPreviewPage?.round() ?? _pageNumber;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.dailyReading ? strings.dailyReading : strings.quran),
        actions: [
          IconButton(
            tooltip: strings.surahs,
            onPressed: _openSurahPicker,
            icon: const Icon(Icons.list_rounded),
          ),
          if (widget.language == AppLanguage.english)
            IconButton(
              tooltip: _showTranslation
                  ? strings.hideTranslation
                  : strings.showTranslation,
              onPressed:
                  _translationPreferenceLoaded && !_savingTranslationPreference
                  ? _toggleTranslation
                  : null,
              icon: Icon(
                _showTranslation ? Icons.translate_rounded : Icons.g_translate,
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Slider(
                          value: displayedPage.toDouble(),
                          min: 1,
                          max: 604,
                          divisions: 603,
                          label: '$displayedPage',
                          onChanged: _saving
                              ? null
                              : (value) =>
                                    setState(() => _sliderPreviewPage = value),
                          onChangeEnd: _saving
                              ? null
                              : (value) => _seekToPage(value.round()),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${strings.page} '),
                          Text(
                            '$displayedPage / 604',
                            textDirection: TextDirection.ltr,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_goalReached)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    strings.goalComplete,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: widget.continuousScroll
                  ? _buildContinuousPages()
                  : _buildPageContent(_pageNumber),
            ),
            if (!widget.continuousScroll)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _pageNumber > 1 && !_saving
                            ? _previousPage
                            : null,
                        child: Text(strings.previous),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _saving ? null : _nextPage,
                        child: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(strings.next),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ReaderContent {
  const _ReaderContent({required this.page, required this.surahs});

  final QuranReadingPage page;
  final List<Surah> surahs;
}

class _ReadingPageView extends StatelessWidget {
  const _ReadingPageView({
    required this.content,
    required this.language,
    required this.showTranslation,
    required this.continuousScroll,
  });

  final _ReaderContent content;
  final AppLanguage language;
  final bool showTranslation;
  final bool continuousScroll;

  @override
  Widget build(BuildContext context) {
    final range = content.page.range;
    final colorScheme = Theme.of(context).colorScheme;
    final surahs = {for (final surah in content.surahs) surah.id: surah};
    final firstSurah = surahs[range.startSurah];
    final header = firstSurah == null
        ? ''
        : language == AppLanguage.arabic
        ? firstSurah.nameArabic
        : '${firstSurah.transliteration} · ${firstSurah.nameEnglish}';

    final pageCard = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 26),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Text(
            header,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          for (var index = 0; index < content.page.verses.length; index++)
            _VerseBlock(
              verse: content.page.verses[index],
              surah: content.page.verses[index].surahId,
              surahs: surahs,
              language: language,
              showTranslation: showTranslation,
              isFirst: index == 0,
            ),
        ],
      ),
    );
    if (continuousScroll) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: pageCard,
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: pageCard,
    );
  }
}

class _VerseBlock extends StatelessWidget {
  const _VerseBlock({
    required this.verse,
    required this.surah,
    required this.surahs,
    required this.language,
    required this.showTranslation,
    required this.isFirst,
  });

  final QuranVerse verse;
  final int surah;
  final Map<int, Surah> surahs;
  final AppLanguage language;
  final bool showTranslation;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final startsSurah = verse.id == 1;
    final surahInfo = surahs[surah];
    return Column(
      children: [
        if (startsSurah && !isFirst) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(),
          ),
          if (surahInfo != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                language == AppLanguage.arabic
                    ? surahInfo.nameArabic
                    : '${surahInfo.transliteration} · ${surahInfo.nameEnglish}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
        Text(
          verse.arabicText,
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: const TextStyle(fontSize: 26, height: 2.0),
        ),
        Align(
          alignment: Alignment.center,
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              '$surah:${verse.id}',
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ),
        ),
        if (showTranslation) ...[
          const SizedBox(height: 8),
          Text(
            verse.translation,
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.6),
          ),
          if (verse.footnotes case final footnotes?) ...[
            const SizedBox(height: 6),
            Text(
              footnotes,
              textAlign: TextAlign.start,
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colorScheme.onSurfaceVariant, height: 1.4),
            ),
          ],
        ],
        const SizedBox(height: 18),
      ],
    );
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.settings,
    required this.onSave,
    required this.onDarkModeChanged,
    super.key,
  });

  final AppSettings settings;
  final Future<void> Function(AppSettings) onSave;
  final Future<void> Function(bool) onDarkModeChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late AppLanguage _language = widget.settings.language;
  late int _goal = widget.settings.dailyGoal;
  late bool _isDarkMode = widget.settings.isDarkMode;
  late bool _isContinuousScroll = widget.settings.isContinuousScroll;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(_language);
    return Scaffold(
      appBar: AppBar(title: Text(strings.settings)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            strings.languageLabel,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<AppLanguage>(
            initialValue: _language,
            decoration: const InputDecoration(
              filled: true,
              border: OutlineInputBorder(),
            ),
            items: [
              DropdownMenuItem(
                value: AppLanguage.english,
                child: Text(strings.english),
              ),
              DropdownMenuItem(
                value: AppLanguage.arabic,
                child: Text(strings.arabic),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _language = value);
            },
          ),
          const SizedBox(height: 24),
          Text(
            strings.dailyGoal,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [5, 10, 20]
                .map(
                  (goal) => ChoiceChip(
                    label: Text('$goal'),
                    selected: _goal == goal,
                    onSelected: (_) => setState(() => _goal = goal),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(strings.darkMode),
            value: _isDarkMode,
            onChanged: _saving ? null : _setDarkMode,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(strings.continuousScroll),
            value: _isContinuousScroll,
            onChanged: _saving
                ? null
                : (value) => setState(() => _isContinuousScroll = value),
          ),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(strings.save),
          ),
        ],
      ),
    );
  }

  Future<void> _setDarkMode(bool value) async {
    final previousValue = _isDarkMode;
    setState(() {
      _isDarkMode = value;
      _saving = true;
    });
    try {
      await widget.onDarkModeChanged(value);
    } catch (error) {
      if (mounted) {
        setState(() => _isDarkMode = previousValue);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await widget.onSave(
        AppSettings(
          language: _language,
          dailyGoal: _goal,
          setupComplete: true,
          isDarkMode: _isDarkMode,
          isContinuousScroll: _isContinuousScroll,
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class FeaturePlaceholderScreen extends StatelessWidget {
  const FeaturePlaceholderScreen({
    required this.language,
    required this.title,
    required this.message,
    required this.icon,
    super.key,
  });

  final AppLanguage language;
  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(language);
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 52, color: colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                strings.comingSoon,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(error.toString(), textAlign: TextAlign.center),
      ),
    );
  }
}
