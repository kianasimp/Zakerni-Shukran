# Zakerni Shukran

An offline Quran reading app built with Flutter. Choose English or Arabic, set a daily reading goal, and continue reading from your saved place — all without an internet connection.

## Features

- Browse the Quran by surah or by the standard 604-page Madinah layout.
- Read Arabic Uthmani text with an optional English Saheeh translation and footnotes.
- Track daily progress toward a 5, 10, or 20-page goal.
- Save reading position, language, appearance, and translation preferences locally.
- Switch between light and dark themes; optionally read in continuous scrolling mode.

Telawa and Tafseer entry points are marked as coming soon; audio playback and Tafseer content are not integrated yet.

## Run locally


echo 'flutter pub get
flutter run
flutter analyze
flutter test'

## Quran data and attribution

- Arabic verse text: Tanzil Project. Required notices are retained in each `AR.json` file; the text must not be changed. See [Tanzil's license](https://tanzil.net/docs/text_license).
- English translation: Saheeh by Noor International Center, version 1.1.2, republished by [QuranEnc](https://quranenc.com/en/browse/english_saheeh/) through [Quran JSON](https://github.com/risan/quran-json). The bundled files are preserved verbatim; [QuranEnc's republishing conditions](https://quranenc.com/en/home/api) apply.
- Chapter metadata comes from Quran JSON. The 604-page boundaries in `madinah_pages.json` are derived from Quran.com API v4 page-number fields.

Keep each source's attribution and terms distinct when changing or extending the bundled content.
