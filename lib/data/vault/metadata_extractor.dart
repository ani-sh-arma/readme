import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

import 'package:readme/core/models/book_format.dart';
import 'package:readme/core/utils/book_hasher.dart';

/// Best-effort bibliographic metadata and resized cover extracted from a book.
class ExtractedBookMeta {
  const ExtractedBookMeta({
    required this.title,
    this.author = '',
    this.series,
    this.seriesIndex,
    this.genre,
    this.description,
    this.totalPages = 0,
    this.coverBytes,
  });

  final String title;
  final String author;
  final String? series;
  final double? seriesIndex;
  final String? genre;
  final String? description;
  final int totalPages;
  final Uint8List? coverBytes;
}

const int _kMaxCoverWidth = 420;
const int _kWordsPerPage = 275;
const Set<String> _kImageExtensions = {
  '.jpg',
  '.jpeg',
  '.png',
  '.webp',
  '.gif',
  '.bmp',
};

/// Parses a book filename using a cleaned `Author - Title` heuristic.
({String title, String author}) parseFileNameMeta(String fileName) {
  var stem = p.basenameWithoutExtension(fileName).trim();
  if (stem.isEmpty) stem = fileName.trim();
  stem = stem.replaceAll('_', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

  final dashIndex = stem.indexOf(' - ');
  if (dashIndex > 0 && dashIndex < stem.length - 3) {
    final left = stem.substring(0, dashIndex).trim();
    final right = stem.substring(dashIndex + 3).trim();
    if (left.isNotEmpty && right.isNotEmpty) {
      return (title: right, author: left);
    }
  }

  return (title: stem.isEmpty ? 'Untitled' : stem, author: '');
}

/// Extracts metadata and a resized PNG cover (max width 420px) in a
/// background isolate so large EPUB/CBZ/FB2 files never jank the UI thread.
Future<ExtractedBookMeta> extractBookMetadata({
  required BookFormat format,
  required String fileName,
  required Uint8List? bytes,
  String? localPath,
}) {
  return Isolate.run(
    () => _extractSync(
      format: format,
      fileName: fileName,
      bytes: bytes,
      localPath: localPath,
    ),
  );
}

ExtractedBookMeta _extractSync({
  required BookFormat format,
  required String fileName,
  required Uint8List? bytes,
  String? localPath,
}) {
  final fallback = parseFileNameMeta(fileName);
  try {
    return switch (format) {
      BookFormat.epub => _extractEpub(fallback, bytes: bytes, localPath: localPath),
      BookFormat.cbz => _extractCbz(fallback, bytes: bytes, localPath: localPath),
      BookFormat.fb2 => _extractFb2(fallback, bytes: bytes, localPath: localPath),
      BookFormat.html => _extractHtml(fallback, bytes: bytes, localPath: localPath),
      BookFormat.markdown =>
        _extractMarkdown(fallback, bytes: bytes, localPath: localPath),
      BookFormat.txt => _extractTxt(fallback, bytes: bytes, localPath: localPath),
      _ => ExtractedBookMeta(title: fallback.title, author: fallback.author),
    };
  } catch (_) {
    return ExtractedBookMeta(title: fallback.title, author: fallback.author);
  }
}

T _withZip<T>({
  required T fallback,
  required T Function(Archive archive) body,
  Uint8List? bytes,
  String? localPath,
}) {
  if (localPath != null && localPath.isNotEmpty) {
    final input = InputFileStream(localPath);
    try {
      final archive = ZipDecoder().decodeStream(input);
      return body(archive);
    } finally {
      input.closeSync();
    }
  }
  if (bytes != null && bytes.isNotEmpty) {
    final archive = ZipDecoder().decodeBytes(bytes);
    return body(archive);
  }
  return fallback;
}

ArchiveFile? _findArchiveEntry(Archive archive, String targetPath) {
  final normalizedTarget = _cleanZipPath(targetPath);
  final lowerTarget = normalizedTarget.toLowerCase();
  for (final file in archive.files) {
    if (!file.isFile) continue;
    if (_cleanZipPath(file.name).toLowerCase() == lowerTarget) {
      return file;
    }
  }
  return null;
}

String _cleanZipPath(String raw) {
  var normalized = raw.replaceAll(r'\', '/');
  while (normalized.startsWith('/')) {
    normalized = normalized.substring(1);
  }
  return p.posix.normalize(normalized);
}

Uint8List? _readSourceBytes({Uint8List? bytes, String? localPath}) {
  if (bytes != null) return bytes;
  if (localPath != null && localPath.isNotEmpty) {
    return File(localPath).readAsBytesSync();
  }
  return null;
}

ExtractedBookMeta _extractEpub(
  ({String title, String author}) fallback, {
  Uint8List? bytes,
  String? localPath,
}) {
  final emptyMeta =
      ExtractedBookMeta(title: fallback.title, author: fallback.author);
  return _withZip<ExtractedBookMeta>(
    fallback: emptyMeta,
    bytes: bytes,
    localPath: localPath,
    body: (archive) {
      final containerEntry =
          _findArchiveEntry(archive, 'META-INF/container.xml');
      if (containerEntry == null) {
        return emptyMeta;
      }

      final containerXml = XmlDocument.parse(
        decodeTextBytes(containerEntry.content),
      );
      final rootfile = containerXml
          .findAllElements('rootfile', namespaceUri: '*')
          .firstOrNull;
      final opfPathRaw = rootfile?.getAttribute('full-path');
      if (opfPathRaw == null || opfPathRaw.isEmpty) {
        return emptyMeta;
      }

      final opfPath = _cleanZipPath(_safeDecodeComponent(opfPathRaw));
      final opfEntry = _findArchiveEntry(archive, opfPath);
      if (opfEntry == null) {
        return emptyMeta;
      }

      final opfDir = p.posix.dirname(opfPath);
      final opfXml = XmlDocument.parse(decodeTextBytes(opfEntry.content));

      String? firstText(String localName) {
        for (final el in opfXml.findAllElements(localName, namespaceUri: '*')) {
          final text = el.innerText.trim();
          if (text.isNotEmpty) return text;
        }
        return null;
      }

      final title = firstText('title') ?? fallback.title;
      final author = firstText('creator') ?? fallback.author;
      final description = _stripHtmlTags(firstText('description'));
      final genre = firstText('subject');

      String? series;
      double? seriesIndex;
      String? coverId;

      for (final meta in opfXml.findAllElements('meta', namespaceUri: '*')) {
        final name = meta.getAttribute('name')?.trim().toLowerCase();
        final content = meta.getAttribute('content')?.trim();
        final property = meta.getAttribute('property')?.trim().toLowerCase();

        if (name == 'calibre:series' && content != null && content.isNotEmpty) {
          series ??= content;
        } else if (name == 'calibre:series_index' && content != null) {
          seriesIndex ??= double.tryParse(content);
        } else if (name == 'cover' && content != null && content.isNotEmpty) {
          coverId ??= content;
        } else if (property == 'belongs-to-collection') {
          final text = meta.innerText.trim();
          if (text.isNotEmpty) series ??= text;
        } else if (property == 'group-position') {
          seriesIndex ??= double.tryParse(meta.innerText.trim());
        }
      }

      // Locate cover item in OPF manifest.
      String? coverHref;
      String? fallbackCoverHref;
      for (final item in opfXml.findAllElements('item', namespaceUri: '*')) {
        final id = item.getAttribute('id') ?? '';
        final href = item.getAttribute('href');
        final properties = item.getAttribute('properties') ?? '';
        final mediaType = item.getAttribute('media-type') ?? '';
        if (href == null || href.isEmpty) continue;

        if (coverId != null && id == coverId) {
          coverHref = href;
          break;
        }
        if (properties.split(RegExp(r'\s+')).contains('cover-image')) {
          coverHref = href;
          break;
        }
        if (mediaType.startsWith('image/') &&
            id.toLowerCase().contains('cover') &&
            fallbackCoverHref == null) {
          fallbackCoverHref = href;
        }
      }

      coverHref ??= fallbackCoverHref;
      Uint8List? coverBytes;
      if (coverHref != null) {
        final decodedHref = _safeDecodeComponent(coverHref);
        final resolvedCoverPath = opfDir == '.'
            ? _cleanZipPath(decodedHref)
            : _cleanZipPath(p.posix.join(opfDir, decodedHref));
        final coverEntry = _findArchiveEntry(archive, resolvedCoverPath);
        if (coverEntry != null) {
          coverBytes = _resizeCoverToPng(coverEntry.content);
        }
      }

      final spineCount =
          opfXml.findAllElements('itemref', namespaceUri: '*').length;

      return ExtractedBookMeta(
        title: title,
        author: author,
        series: series,
        seriesIndex: seriesIndex,
        genre: genre,
        description: description,
        totalPages: spineCount,
        coverBytes: coverBytes,
      );
    },
  );
}

ExtractedBookMeta _extractCbz(
  ({String title, String author}) fallback, {
  Uint8List? bytes,
  String? localPath,
}) {
  final emptyMeta =
      ExtractedBookMeta(title: fallback.title, author: fallback.author);
  return _withZip<ExtractedBookMeta>(
    fallback: emptyMeta,
    bytes: bytes,
    localPath: localPath,
    body: (archive) {
      final imageFiles = <ArchiveFile>[];
      for (final file in archive.files) {
        if (!file.isFile) continue;
        final clean = _cleanZipPath(file.name);
        if (clean.startsWith('__MACOSX/')) continue;
        final base = p.posix.basename(clean);
        if (base.startsWith('.')) continue;
        final ext = p.posix.extension(base).toLowerCase();
        if (_kImageExtensions.contains(ext)) {
          imageFiles.add(file);
        }
      }

      imageFiles.sort((a, b) => naturalCompare(a.name, b.name));

      Uint8List? coverBytes;
      if (imageFiles.isNotEmpty) {
        coverBytes = _resizeCoverToPng(imageFiles.first.content);
      }

      return ExtractedBookMeta(
        title: fallback.title,
        author: fallback.author,
        totalPages: imageFiles.length,
        coverBytes: coverBytes,
      );
    },
  );
}

ExtractedBookMeta _extractFb2(
  ({String title, String author}) fallback, {
  Uint8List? bytes,
  String? localPath,
}) {
  final rawBytes = _readSourceBytes(bytes: bytes, localPath: localPath);
  if (rawBytes == null || rawBytes.isEmpty) {
    return ExtractedBookMeta(title: fallback.title, author: fallback.author);
  }

  final doc = XmlDocument.parse(decodeTextBytes(rawBytes));
  final titleInfo =
      doc.findAllElements('title-info', namespaceUri: '*').firstOrNull;
  if (titleInfo == null) {
    return ExtractedBookMeta(title: fallback.title, author: fallback.author);
  }

  final title = titleInfo
          .findAllElements('book-title', namespaceUri: '*')
          .firstOrNull
          ?.innerText
          .trim() ??
      fallback.title;

  String author = fallback.author;
  final authorEl =
      titleInfo.findAllElements('author', namespaceUri: '*').firstOrNull;
  if (authorEl != null) {
    final parts = <String>[
      for (final tag in ['first-name', 'middle-name', 'last-name'])
        if ((authorEl
                    .findAllElements(tag, namespaceUri: '*')
                    .firstOrNull
                    ?.innerText
                    .trim() ??
                '')
            .isNotEmpty)
          authorEl
              .findAllElements(tag, namespaceUri: '*')
              .first
              .innerText
              .trim(),
    ];
    if (parts.isNotEmpty) {
      author = parts.join(' ');
    }
  }

  final genre = titleInfo
      .findAllElements('genre', namespaceUri: '*')
      .firstOrNull
      ?.innerText
      .trim();
  final annotation = titleInfo
      .findAllElements('annotation', namespaceUri: '*')
      .firstOrNull
      ?.innerText
      .trim();

  String? series;
  double? seriesIndex;
  final sequence =
      titleInfo.findAllElements('sequence', namespaceUri: '*').firstOrNull;
  if (sequence != null) {
    final seqName = sequence.getAttribute('name')?.trim();
    if (seqName != null && seqName.isNotEmpty) series = seqName;
    final seqNum = sequence.getAttribute('number')?.trim();
    if (seqNum != null) seriesIndex = double.tryParse(seqNum);
  }

  Uint8List? coverBytes;
  final coverPage =
      titleInfo.findAllElements('coverpage', namespaceUri: '*').firstOrNull;
  final coverImage =
      coverPage?.findAllElements('image', namespaceUri: '*').firstOrNull;
  if (coverImage != null) {
    String? href;
    for (final attr in coverImage.attributes) {
      if (attr.name.local == 'href') {
        href = attr.value.trim();
        break;
      }
    }
    if (href != null && href.isNotEmpty) {
      final binaryId = href.startsWith('#') ? href.substring(1) : href;
      for (final bin in doc.findAllElements('binary', namespaceUri: '*')) {
        if (bin.getAttribute('id') == binaryId) {
          final cleanedB64 = bin.innerText.replaceAll(RegExp(r'\s+'), '');
          if (cleanedB64.isNotEmpty) {
            final decoded = base64Decode(cleanedB64);
            coverBytes = _resizeCoverToPng(decoded);
          }
          break;
        }
      }
    }
  }

  final wordCount = _countWords(doc.rootElement.innerText);

  return ExtractedBookMeta(
    title: title.isEmpty ? fallback.title : title,
    author: author,
    series: series,
    seriesIndex: seriesIndex,
    genre: (genre != null && genre.isNotEmpty) ? genre : null,
    description:
        (annotation != null && annotation.isNotEmpty) ? annotation : null,
    totalPages: _estimatePages(wordCount),
    coverBytes: coverBytes,
  );
}

ExtractedBookMeta _extractHtml(
  ({String title, String author}) fallback, {
  Uint8List? bytes,
  String? localPath,
}) {
  final rawBytes = _readSourceBytes(bytes: bytes, localPath: localPath);
  if (rawBytes == null || rawBytes.isEmpty) {
    return ExtractedBookMeta(title: fallback.title, author: fallback.author);
  }

  final html = decodeTextBytes(rawBytes);
  final titleMatch = RegExp(
    r'<title[^>]*>(.*?)</title>',
    caseSensitive: false,
    dotAll: true,
  ).firstMatch(html);
  final title = _stripHtmlTags(titleMatch?.group(1)) ?? fallback.title;

  final authorMatch = RegExp(
    r'<meta[^>]+name\s*=\s*["\x27]author["\x27][^>]+content\s*=\s*["\x27]([^"\x27]+)["\x27]',
    caseSensitive: false,
  ).firstMatch(html);
  final author = authorMatch?.group(1)?.trim() ?? fallback.author;

  final plain = _stripHtmlTags(html) ?? '';
  return ExtractedBookMeta(
    title: title.isEmpty ? fallback.title : title,
    author: author,
    totalPages: _estimatePages(_countWords(plain)),
  );
}

ExtractedBookMeta _extractMarkdown(
  ({String title, String author}) fallback, {
  Uint8List? bytes,
  String? localPath,
}) {
  final rawBytes = _readSourceBytes(bytes: bytes, localPath: localPath);
  if (rawBytes == null || rawBytes.isEmpty) {
    return ExtractedBookMeta(title: fallback.title, author: fallback.author);
  }

  final text = decodeTextBytes(rawBytes);
  final headingMatch = RegExp(r'^\s*#\s+(.+)$', multiLine: true).firstMatch(text);
  final title = headingMatch?.group(1)?.trim() ?? fallback.title;

  return ExtractedBookMeta(
    title: title.isEmpty ? fallback.title : title,
    author: fallback.author,
    totalPages: _estimatePages(_countWords(text)),
  );
}

ExtractedBookMeta _extractTxt(
  ({String title, String author}) fallback, {
  Uint8List? bytes,
  String? localPath,
}) {
  final rawBytes = _readSourceBytes(bytes: bytes, localPath: localPath);
  if (rawBytes == null || rawBytes.isEmpty) {
    return ExtractedBookMeta(title: fallback.title, author: fallback.author);
  }

  final text = decodeTextBytes(rawBytes);
  return ExtractedBookMeta(
    title: fallback.title,
    author: fallback.author,
    totalPages: _estimatePages(_countWords(text)),
  );
}

Uint8List? _resizeCoverToPng(Uint8List rawBytes) {
  if (rawBytes.isEmpty) return null;
  final decoded = img.decodeImage(rawBytes);
  if (decoded == null) return null;
  final resized = decoded.width > _kMaxCoverWidth
      ? img.copyResize(decoded, width: _kMaxCoverWidth)
      : decoded;
  return img.encodePng(resized);
}

String _safeDecodeComponent(String value) {
  try {
    return Uri.decodeComponent(value);
  } on ArgumentError {
    return value;
  }
}

String? _stripHtmlTags(String? input) {
  if (input == null) return null;
  final stripped = input
      .replaceAll(RegExp(r'<script[^>]*>.*?</script>', dotAll: true, caseSensitive: false), ' ')
      .replaceAll(RegExp(r'<style[^>]*>.*?</style>', dotAll: true, caseSensitive: false), ' ')
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&nbsp;', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return stripped.isEmpty ? null : stripped;
}

int _countWords(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return 0;
  return trimmed.split(RegExp(r'\s+')).length;
}

int _estimatePages(int wordCount) {
  final pages = wordCount ~/ _kWordsPerPage;
  return pages < 1 ? 1 : pages;
}
