import 'package:path/path.dart' as p;

/// Supported ebook, document, comic, and plain-text formats handled by ReadMe.
enum BookFormat {
  epub,
  pdf,
  mobi,
  azw,
  azw3,
  fb2,
  cbz,
  txt,
  markdown,
  html,
  unknown;

  /// Lowercase file extensions (without leading dot) accepted by the vault scanner.
  static const Set<String> supportedExtensions = {
    'epub',
    'pdf',
    'mobi',
    'azw',
    'azw3',
    'fb2',
    'cbz',
    'txt',
    'md',
    'markdown',
    'html',
    'htm',
  };

  /// Maps a raw file extension (with or without leading dot) to a [BookFormat].
  static BookFormat fromExtension(String ext) {
    final normalized = ext.trim().toLowerCase().replaceFirst(RegExp(r'^\.+'), '');
    return switch (normalized) {
      'epub' => BookFormat.epub,
      'pdf' => BookFormat.pdf,
      'mobi' => BookFormat.mobi,
      'azw' => BookFormat.azw,
      'azw3' => BookFormat.azw3,
      'fb2' => BookFormat.fb2,
      'cbz' => BookFormat.cbz,
      'txt' => BookFormat.txt,
      'md' || 'markdown' => BookFormat.markdown,
      'html' || 'htm' => BookFormat.html,
      _ => BookFormat.unknown,
    };
  }

  /// Derives the [BookFormat] from a filesystem path or file name.
  static BookFormat fromPath(String path) => fromExtension(p.extension(path));

  /// Whether ReadMe can import and open this format.
  bool get isSupported => this != BookFormat.unknown;

  /// Whether this format is rendered by the embedded foliate-js WebView engine.
  bool get isFoliateFormat => switch (this) {
        BookFormat.epub ||
        BookFormat.mobi ||
        BookFormat.azw ||
        BookFormat.azw3 ||
        BookFormat.fb2 ||
        BookFormat.html =>
          true,
        _ => false,
      };

  /// Whether this format is a PDF document rendered by pdfrx.
  bool get isPdf => this == BookFormat.pdf;

  /// Whether this format is a comic archive rendered by the CBZ reader.
  bool get isComic => this == BookFormat.cbz;

  /// Whether this format is plain text or Markdown rendered natively.
  bool get isText => this == BookFormat.txt || this == BookFormat.markdown;

  /// Short uppercase badge label displayed on book covers and metadata rows.
  String get label => switch (this) {
        BookFormat.epub => 'EPUB',
        BookFormat.pdf => 'PDF',
        BookFormat.mobi => 'MOBI',
        BookFormat.azw => 'AZW',
        BookFormat.azw3 => 'AZW3',
        BookFormat.fb2 => 'FB2',
        BookFormat.cbz => 'CBZ',
        BookFormat.txt => 'TXT',
        BookFormat.markdown => 'MD',
        BookFormat.html => 'HTML',
        BookFormat.unknown => 'FILE',
      };
}
