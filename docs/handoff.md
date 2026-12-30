# ReadMe v2 Handoff

- **Branch:** `overhaul/v2` (created cleanly from `main`; legacy `origin/copilot/update-ios-issues-docs` preserved untouched in git history).
- **Status:** All overhaul phases (Phases 0–7) implemented and verified (`flutter analyze` clean + full `flutter test` suite green).

## Implemented Architecture
- **Portable Vault (`lib/data/vault/`, `lib/data/repositories/vault_repository.dart`):**
  - Source of truth in `<Vault>/.readme/` (`vault.json`, `config.json`, `collections.json`, `books/<bookId>.json`, `covers/<bookId>.png`, `fonts/`, `sessions/<deviceId>.jsonl`).
  - Move/rename-safe identity via partial SHA-256 (`computeBookId`: 64KB head + 64KB tail + size).
  - Local-only derived Drift SQLite + FTS5 index (`lib/data/index/`) with `PRAGMA foreign_keys = ON`.
  - Cross-platform `VaultFileSystem`: `dart:io` (`IoVaultFileSystem`), Android SAF (`SafVaultFileSystem` + `MainActivity.kt`), iOS security-scoped bookmarks (`IosVaultFileSystem` + `AppDelegate.swift`).
- **Reader Engines (`lib/features/reader/`):**
  - `FoliateReaderWidget` (`assets/foliate-js/` + `LoopbackBookServer` HTTP 206): EPUB 2/3, MOBI, AZW3/KF8, FB2, HTML.
  - `PdfReaderWidget` (`pdfrx 3.0.0` + `assets/shaders/pdf_theme.frag` + `ColorFilter.matrix` + auto-crop + text reflow): PDF in Light/Sepia/Dark/OLED/Custom themes.
  - `ComicReaderWidget`: lazy isolate CBZ (LTR/RTL/Webtoon/Spread).
  - `TextReaderWidget`: virtualized TXT/Markdown with chapter TOC.
- **UI/UX (`lib/app/`, `lib/features/{onboarding,library,vault_browser,insights,settings}/`):**
  - `go_router` `StatefulShellRoute.indexedStack` (responsive `NavigationBar` <600dp / `NavigationRail` ≥600dp).
  - Editorial Light/Dark/OLED themes, Continue Reading hero, Book Details/Metadata Editor, real folder CRUD, Insights (streaks, 12-week heatmap, goal rings, Markdown notes export).

## Key Gotchas
- **Linux host `flutter test`:** `pdfium_dart` native hook requires `clang` on `PATH`; use `PATH="/home/anish/development/android/ndk/28.2.13676358/toolchains/llvm/prebuilt/linux-x86_64/bin:$PATH" flutter test`.
- **`pdfrx` version:** Pinned `>=3.0.0 <3.1.0` for Dart `3.13.5` (`3.1+` requires Dart `3.14`).
- **Drift widget tests:** Pass `enableWatcher: false` to `VaultRepository` and drain Drift cleanup timers with `tester.pump(const Duration(seconds: 2))` before disposing DB in `tearDown`.

## Next Tasks (Optional On-Device Polish)
1. Run `flutter run --profile` on a physical Android/iOS device to verify real SAF tree picking, WebView `foliate-js` EPUB/MOBI rendering, and Impeller `pdf_theme.frag` shader feel.
2. Bundle OFL serif/sans/dyslexic `.ttf` font assets if desired (users can already drop `.ttf`/`.otf` files into `<Vault>/.readme/fonts/`).
3. Merge `overhaul/v2` into `main` when ready.
