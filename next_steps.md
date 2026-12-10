# Reading app roadmap

## Current state

- First launch collects the interface language (Arabic or English) and a daily
  goal (5, 10, or 20 pages).
- Settings, the last reading page, and today's completed-page set are stored
  locally.
- The Quran browser lists all 114 surahs. The reader uses a bundled 604-page
  Madinah page map and can show the English translation and its footnotes.
- The home progress circle counts a page when the reader advances with **Next**.
  **Continue later** saves the current location without marking that page
  complete. Re-reading a page does not inflate today's count.
- Telawa and Tafseer currently show a coming-soon state; neither playback nor
  commentary content is connected.

## Data layout

`assets/data/quran/` contains the paired `{surahTransliteration}AR.json` and
`{surahTransliteration}Eng.json` files. Verse records are joined by surah and
ayah IDs; keep the Arabic and English source contents unchanged.

- `chapter_index.json` supplies each surah's ID, Arabic name, transliteration,
  English name, and verse count.
- `madinah_pages.json` maps page numbers to inclusive start/end surah and ayah
  IDs. It covers the standard 604-page layout.
- `lib/quran_repository.dart` resolves the page map and chapter files, validates
  IDs/counts, then returns the Arabic and English text together.
- `lib/app_storage.dart` owns local settings and reading progress. Keep learner
  data separate from the bundled Quran content.

## Next work

1. Run the reader on Android and iOS, check Arabic shaping and right-to-left
   layout on real devices, and adjust text size and page spacing for
   accessibility.
2. Before implementing Telawa playback, establish a reliable surah-to-playlist
   item mapping and confirm the player approach works within YouTube's terms.
   Then save playback position and completion state separately from reading
   progress.
3. Choose a reputable Tafseer source and verify its license, attribution, and
   permitted offline distribution before adding its content.
4. Add an in-app attribution screen for Tanzil, QuranEnc, and the page-map
   source.

Keep the Arabic and English source text verbatim. See `README.md` for current
content sources and attribution requirements.
