# ReadMe

A portable, folder-as-vault multi-format ebook reader built with Flutter.

## Key Features
- **Portable Folder-as-Vault (`.readme/`):** Point ReadMe at any local or synced folder (Syncthing, Google Drive, iCloud Drive, Nextcloud, USB) — books stay in-place and are never duplicated. Real subdirectories are your Shelves; all custom metadata, tags, collections, covers, reading progress, bookmarks, highlights, notes, per-device session logs (`.jsonl`), and settings live inside `<Vault>/.readme/` and restore automatically on any device.
- **Multi-Format Reading Engines:**
  - **EPUB 2/3, MOBI, AZW3/KF8, FB2, HTML:** Vendored MIT `foliate-js` served via an ephemeral loopback HTTP `206 Partial Content` server with true CFI persistence, horizontal pagination & vertical scroll, TOC, full-text search, highlights/notes, footnotes, and custom fonts (`.readme/fonts/`).
  - **PDF (`pdfrx` / PDFium) with True Light/Sepia/Dark/OLED/Custom Themes:** Impeller HSL/luminance GLSL fragment shader (`assets/shaders/pdf_theme.frag`) with exact 4×5 `ColorFilter.matrix` fallback (`Smart Tint`, `Duotone Scan`, `High Contrast`, `Original`), auto-crop white margins, vertical/horizontal/facing layouts, full-text search, outlines, highlight overlays, and optional **PDF Text Reflow Mode**.
  - **Comics & Manga (CBZ):** Lazy isolate-indexed viewer with 6-page LRU memory cache, LTR, RTL Manga, Webtoon vertical strip, and double-page spread modes.
  - **Plain Text & Markdown (TXT, MD):** Virtualized chapter-detected reader with encoding fallback, full theming, search, and auto-scroll.
- **Reading Tracking & Insights:** Accurate idle-aware delta session tracking, reading streaks, 12-week calendar heatmap, daily/yearly goals, global searchable Highlights & Bookmarks hub with jump-to-location and Obsidian-friendly Markdown export.

## Development
```bash
flutter pub get
dart run build_runner build
flutter analyze
flutter test
```
*(On Linux hosts without system `clang`, prepend the Android NDK LLVM `bin/` directory to `PATH` when running `flutter test` for `pdfium_dart` native asset hooks.)*
