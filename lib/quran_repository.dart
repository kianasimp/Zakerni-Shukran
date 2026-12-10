import 'dart:convert';

import 'package:flutter/services.dart';

class Surah {
  const Surah({
    required this.id,
    required this.nameArabic,
    required this.transliteration,
    required this.nameEnglish,
    required this.totalVerses,
    required this.fileBase,
  });

  final int id;
  final String nameArabic;
  final String transliteration;
  final String nameEnglish;
  final int totalVerses;
  final String fileBase;
}

class QuranVerse {
  const QuranVerse({
    required this.surahId,
    required this.id,
    required this.arabicText,
    required this.translation,
    required this.footnotes,
  });

  final int surahId;
  final int id;
  final String arabicText;
  final String translation;
  final String? footnotes;
}

class QuranPageRange {
  const QuranPageRange({
    required this.number,
    required this.startSurah,
    required this.startAyah,
    required this.endSurah,
    required this.endAyah,
  });

  final int number;
  final int startSurah;
  final int startAyah;
  final int endSurah;
  final int endAyah;
}

class QuranReadingPage {
  const QuranReadingPage({required this.range, required this.verses});

  final QuranPageRange range;
  final List<QuranVerse> verses;
}

class QuranRepository {
  QuranRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  Future<List<Surah>>? _surahsFuture;
  Future<List<QuranPageRange>>? _pagesFuture;
  final Map<int, Future<List<QuranVerse>>> _chapterCache = {};

  Future<List<Surah>> loadSurahs() {
    return _surahsFuture ??= _loadSurahs();
  }

  Future<List<QuranPageRange>> loadPageRanges() {
    return _pagesFuture ??= _loadPageRanges();
  }

  Future<QuranReadingPage> loadPage(int pageNumber) async {
    if (pageNumber < 1 || pageNumber > 604) {
      throw RangeError.range(pageNumber, 1, 604, 'pageNumber');
    }
    final ranges = await loadPageRanges();
    final range = ranges[pageNumber - 1];
    final surahs = await loadSurahs();
    final surahById = {for (final surah in surahs) surah.id: surah};
    final verses = <QuranVerse>[];

    for (var surahId = range.startSurah; surahId <= range.endSurah; surahId++) {
      final surah = surahById[surahId];
      if (surah == null) {
        throw FormatException('Missing chapter metadata for surah $surahId.');
      }
      final chapterVerses = await _loadChapter(surah);
      for (final verse in chapterVerses) {
        final beginsOnPage =
            surahId > range.startSurah || verse.id >= range.startAyah;
        final endsOnPage =
            surahId < range.endSurah || verse.id <= range.endAyah;
        if (beginsOnPage && endsOnPage) {
          verses.add(verse);
        }
      }
    }

    if (verses.isEmpty) {
      throw FormatException('Page $pageNumber contains no verses.');
    }
    return QuranReadingPage(range: range, verses: verses);
  }

  Future<int> firstPageForSurah(int surahId) async {
    final ranges = await loadPageRanges();
    for (final range in ranges) {
      final startsBeforeSurah =
          range.startSurah < surahId ||
          (range.startSurah == surahId && range.startAyah <= 1);
      final endsAfterSurah =
          range.endSurah > surahId ||
          (range.endSurah == surahId && range.endAyah >= 1);
      if (startsBeforeSurah && endsAfterSurah) {
        return range.number;
      }
    }
    throw FormatException('No Madinah page contains surah $surahId.');
  }

  Future<int> startSurahForPage(int pageNumber) async {
    if (pageNumber < 1 || pageNumber > 604) {
      throw RangeError.range(pageNumber, 1, 604, 'pageNumber');
    }
    final ranges = await loadPageRanges();
    return ranges[pageNumber - 1].startSurah;
  }

  Future<List<Surah>> _loadSurahs() async {
    final json = await _bundle.loadString(
      'assets/data/quran/chapter_index.json',
    );
    final decoded = jsonDecode(json);
    if (decoded is! List<dynamic> || decoded.length != 114) {
      throw const FormatException('Chapter index must contain 114 surahs.');
    }

    final surahs = decoded.map((value) {
      if (value is! Map<String, dynamic>) {
        throw const FormatException('Invalid chapter index entry.');
      }
      final id = value['id'];
      final totalVerses = value['total_verses'];
      final nameArabic = value['name'];
      final transliteration = value['transliteration'];
      final nameEnglish = value['translation'];
      if (id is! int ||
          totalVerses is! int ||
          nameArabic is! String ||
          transliteration is! String ||
          nameEnglish is! String) {
        throw const FormatException('Chapter index entry is incomplete.');
      }
      return Surah(
        id: id,
        nameArabic: nameArabic,
        transliteration: transliteration,
        nameEnglish: nameEnglish,
        totalVerses: totalVerses,
        fileBase: transliteration.replaceAll(RegExp(r"[^A-Za-z0-9'-]"), ''),
      );
    }).toList();

    for (var index = 0; index < surahs.length; index++) {
      if (surahs[index].id != index + 1 || surahs[index].fileBase.isEmpty) {
        throw const FormatException('Chapter index IDs are not sequential.');
      }
    }
    return surahs;
  }

  Future<List<QuranPageRange>> _loadPageRanges() async {
    final json = await _bundle.loadString(
      'assets/data/quran/madinah_pages.json',
    );
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, dynamic> ||
        decoded['pageCount'] != 604 ||
        decoded['pages'] is! List<dynamic>) {
      throw const FormatException('Invalid Madinah page map.');
    }

    final entries = decoded['pages'] as List<dynamic>;
    if (entries.length != 604) {
      throw const FormatException('Madinah page map must contain 604 pages.');
    }
    final ranges = entries.map((value) {
      if (value is! Map<String, dynamic>) {
        throw const FormatException('Invalid page map entry.');
      }
      final number = value['number'];
      final startSurah = value['startSurah'];
      final startAyah = value['startAyah'];
      final endSurah = value['endSurah'];
      final endAyah = value['endAyah'];
      if (number is! int ||
          startSurah is! int ||
          startAyah is! int ||
          endSurah is! int ||
          endAyah is! int) {
        throw const FormatException('Page map entry is incomplete.');
      }
      return QuranPageRange(
        number: number,
        startSurah: startSurah,
        startAyah: startAyah,
        endSurah: endSurah,
        endAyah: endAyah,
      );
    }).toList();

    for (var index = 0; index < ranges.length; index++) {
      final range = ranges[index];
      if (range.number != index + 1 ||
          range.startSurah > range.endSurah ||
          (range.startSurah == range.endSurah &&
              range.startAyah > range.endAyah)) {
        throw const FormatException('Page numbers are not sequential.');
      }
      if (index == 0) {
        if (range.startSurah != 1 || range.startAyah != 1) {
          throw const FormatException('Page map does not start at 1:1.');
        }
        continue;
      }

      final previous = ranges[index - 1];
      final followsWithinSurah =
          range.startSurah == previous.endSurah &&
          range.startAyah == previous.endAyah + 1;
      final followsNextSurah =
          range.startSurah == previous.endSurah + 1 && range.startAyah == 1;
      if (!followsWithinSurah && !followsNextSurah) {
        throw const FormatException('Page map has a gap or overlap.');
      }
    }
    final lastRange = ranges.last;
    if (lastRange.endSurah != 114 || lastRange.endAyah != 6) {
      throw const FormatException('Page map does not end at 114:6.');
    }
    return ranges;
  }

  Future<List<QuranVerse>> _loadChapter(Surah surah) {
    return _chapterCache.putIfAbsent(surah.id, () => _readChapter(surah));
  }

  Future<List<QuranVerse>> _readChapter(Surah surah) async {
    final arabicJson = await _bundle.loadString(
      'assets/data/quran/${surah.fileBase}AR.json',
    );
    final englishJson = await _bundle.loadString(
      'assets/data/quran/${surah.fileBase}Eng.json',
    );
    final arabicChapter = jsonDecode(arabicJson);
    final englishChapter = jsonDecode(englishJson);
    if (arabicChapter is! Map<String, dynamic> ||
        englishChapter is! Map<String, dynamic> ||
        arabicChapter['id'] != surah.id ||
        englishChapter['id'] != surah.id ||
        arabicChapter['verses'] is! List<dynamic> ||
        englishChapter['verses'] is! List<dynamic>) {
      throw FormatException('Invalid verse data for surah ${surah.id}.');
    }
    final arabicVerses = arabicChapter['verses'] as List<dynamic>;
    final englishVerses = englishChapter['verses'] as List<dynamic>;
    if (arabicVerses.length != surah.totalVerses ||
        englishVerses.length != surah.totalVerses) {
      throw FormatException('Verse count mismatch for surah ${surah.id}.');
    }

    final verses = <QuranVerse>[];
    for (var index = 0; index < surah.totalVerses; index++) {
      final arabic = arabicVerses[index];
      final english = englishVerses[index];
      if (arabic is! Map<String, dynamic> ||
          english is! Map<String, dynamic> ||
          arabic['id'] != index + 1 ||
          english['id'] != index + 1 ||
          arabic['text'] is! String ||
          english['translation'] is! String) {
        throw FormatException(
          'Invalid verse ${index + 1} in surah ${surah.id}.',
        );
      }
      verses.add(
        QuranVerse(
          surahId: surah.id,
          id: index + 1,
          arabicText: arabic['text'] as String,
          translation: english['translation'] as String,
          footnotes: english['footnotes'] as String?,
        ),
      );
    }
    return verses;
  }
}
