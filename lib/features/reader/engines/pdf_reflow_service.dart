import 'package:equatable/equatable.dart';
import 'package:pdfrx/pdfrx.dart';

/// Reflowed text paragraphs extracted from a single PDF page.
class PdfReflowPage extends Equatable {
  const PdfReflowPage({
    required this.pageNumber,
    required this.paragraphs,
  });

  /// 1-based page number.
  final int pageNumber;
  final List<String> paragraphs;

  bool get isEmpty => paragraphs.isEmpty;

  @override
  List<Object?> get props => [pageNumber, paragraphs];
}

final RegExp _trailingHyphenWord = RegExp(r'[A-Za-z]-$');
final RegExp _leadingLowerWord = RegExp(r'^[a-z]');
final RegExp _listItemPrefix = RegExp(r'^(?:[-*•●◦–—]|\d+[.)])\s+');
final RegExp _headingKeyword = RegExp(
  r'^(?:chapter|part|book|section|prologue|epilogue|appendix|preface|introduction|conclusion)\b',
  caseSensitive: false,
);
final RegExp _endsWithSentencePunctuation = RegExp(r'[.!?;:,"”’)\]]\s*$');
final RegExp _multiSpace = RegExp(r'[ \t]{2,}');

bool _looksLikeHeading(String line) {
  if (line.isEmpty || line.length > 84) return false;
  if (_listItemPrefix.hasMatch(line)) return false;
  if (_headingKeyword.hasMatch(line)) return true;

  // Short uppercase title lines (e.g., "INTRODUCTION").
  final hasLetter = RegExp(r'[A-Za-z]').hasMatch(line);
  if (hasLetter && line == line.toUpperCase() && line.length <= 64) {
    return true;
  }

  // Short title without terminal sentence punctuation.
  if (line.length <= 60 && !_endsWithSentencePunctuation.hasMatch(line)) {
    final words = line.split(' ');
    if (words.length <= 8) return true;
  }
  return false;
}

/// Converts raw extracted PDF page text into clean, readable paragraphs.
///
/// Pure helper (no PDFium dependency) that:
/// - normalizes CRLF/CR line endings
/// - rejoins hyphenated line breaks (`word-\nnext` -> `wordnext`)
/// - preserves blank-line paragraph breaks, list items, and likely headings
/// - merges wrapped single-column lines into cohesive paragraphs
List<String> reflowRawPageText(String rawText) {
  if (rawText.trim().isEmpty) return const [];

  final normalized = rawText.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final rawLines = normalized.split('\n');

  final paragraphs = <String>[];
  final buffer = StringBuffer();
  var previousWasHyphenJoin = false;

  void flush() {
    final text = buffer.toString().replaceAll(_multiSpace, ' ').trim();
    buffer.clear();
    previousWasHyphenJoin = false;
    if (text.isNotEmpty) {
      paragraphs.add(text);
    }
  }

  for (var i = 0; i < rawLines.length; i++) {
    final line = rawLines[i].replaceAll('\u00A0', ' ').trim();
    if (line.isEmpty) {
      flush();
      continue;
    }

    final nextLine = i + 1 < rawLines.length ? rawLines[i + 1].trim() : '';

    // Standalone heading surrounded by blank lines or starting a block.
    if (buffer.isEmpty &&
        _looksLikeHeading(line) &&
        (nextLine.isEmpty || _looksLikeHeading(nextLine))) {
      paragraphs.add(line.replaceAll(_multiSpace, ' '));
      continue;
    }

    // List item starts its own paragraph entry.
    if (_listItemPrefix.hasMatch(line)) {
      flush();
      buffer.write(line);
      previousWasHyphenJoin = false;
      continue;
    }

    if (buffer.isEmpty) {
      buffer.write(line);
      continue;
    }

    final current = buffer.toString();
    if (_trailingHyphenWord.hasMatch(current) &&
        _leadingLowerWord.hasMatch(line)) {
      // Rejoin hyphenated word broken across lines: "read-\ning" -> "reading".
      final trimmedCurrent = current.substring(0, current.length - 1);
      buffer
        ..clear()
        ..write(trimmedCurrent)
        ..write(line);
      previousWasHyphenJoin = true;
      continue;
    }

    if (previousWasHyphenJoin) {
      buffer
        ..write(' ')
        ..write(line);
      previousWasHyphenJoin = false;
      continue;
    }

    buffer
      ..write(' ')
      ..write(line);
  }

  flush();
  return List.unmodifiable(paragraphs);
}

/// Extracts and reflows text from a single [PdfPage].
Future<PdfReflowPage> extractReflowPage(PdfPage page) async {
  final loaded = page.isLoaded ? page : await page.waitForLoaded();
  if (loaded == null) {
    return PdfReflowPage(pageNumber: page.pageNumber, paragraphs: const []);
  }
  final rawText = await loaded.loadText();
  final paragraphs = reflowRawPageText(rawText?.fullText ?? '');
  return PdfReflowPage(
    pageNumber: page.pageNumber,
    paragraphs: paragraphs,
  );
}
