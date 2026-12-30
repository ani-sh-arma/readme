import 'package:flutter_test/flutter_test.dart';
import 'package:readme/core/models/book_format.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reading_status.dart';
import 'package:readme/features/insights/utils/reading_analytics.dart';

BookRecord _book({
  required String id,
  required String title,
  String author = 'Author',
  BookFormat format = BookFormat.epub,
  ReadingStatus status = ReadingStatus.reading,
  DateTime? lastOpenedAt,
  DateTime? updatedAt,
  bool isMissing = false,
}) {
  final stamp = updatedAt ?? DateTime(2026, 12, 18, 12, 0);
  return BookRecord(
    bookId: id,
    relativePath: '$title.${format.name}',
    fileName: '$title.${format.name}',
    format: format,
    fileSize: 1024,
    mtimeMs: stamp.millisecondsSinceEpoch,
    title: title,
    author: author,
    readingStatus: status,
    dateAdded: stamp,
    lastOpenedAt: lastOpenedAt,
    updatedAt: stamp,
    isMissing: isMissing,
  );
}

ReadingSessionRecord _session({
  required String id,
  required String bookId,
  required String deviceId,
  required DateTime day,
  required int durationSeconds,
  int pagesDelta = 0,
  double progressDelta = 0.0,
}) {
  final start = DateTime(day.year, day.month, day.day, 10, 0);
  return ReadingSessionRecord(
    id: id,
    bookId: bookId,
    deviceId: deviceId,
    startedAt: start,
    endedAt: start.add(Duration(seconds: durationSeconds)),
    durationSeconds: durationSeconds,
    pagesDelta: pagesDelta,
    progressDelta: progressDelta,
  );
}

void main() {
  group('ReadingAnalytics.compute', () {
    // 2026-12-18 is a Friday, so Mon–Fri of that week is Dec 14–18.
    final now = DateTime(2026, 12, 18, 15, 0);
    const goals = ReadingGoals(
      dailyMinutesTarget: 30,
      yearlyBooksTarget: 10,
      readingSpeedWpm: 250,
    );

    test('empty sessions produce zero metrics, 84 heatmap days, 7 weekly bars',
        () {
      final stats = ReadingAnalytics.compute(
        sessions: const [],
        books: const [],
        goals: goals,
        now: now,
      );

      expect(stats.currentStreakDays, 0);
      expect(stats.longestStreakDays, 0);
      expect(stats.todayMinutes, 0);
      expect(stats.thisWeekMinutes, 0);
      expect(stats.thisMonthMinutes, 0);
      expect(stats.allTimeMinutes, 0);
      expect(stats.allTimeSeconds, 0);
      expect(stats.dailyMinutes.length, 84);
      expect(stats.dailyMinutes.values.every((m) => m == 0), isTrue);
      expect(stats.last7Days.length, 7);
      expect(stats.last7Days.every((p) => p.minutes == 0 && p.seconds == 0),
          isTrue);
      expect(stats.totalPagesRead, 0);
      expect(stats.averagePagesPerHour, 0.0);
      expect(stats.booksFinishedThisYear, 0);
      expect(stats.totalBooksFinished, 0);
      expect(stats.formatCounts, isEmpty);
      expect(stats.dailyGoalProgress, 0.0);
      expect(stats.yearlyGoalProgress, 0.0);
    });

    test(
      'computes streaks, minutes, pages, finished books, and format counts across two devices',
      () {
        final books = [
          _book(
            id: 'b1',
            title: 'Dune',
            format: BookFormat.epub,
            status: ReadingStatus.finished,
            lastOpenedAt: DateTime(2026, 12, 10),
          ),
          _book(
            id: 'b2',
            title: 'Linear Algebra',
            format: BookFormat.pdf,
            status: ReadingStatus.reading,
            lastOpenedAt: DateTime(2026, 12, 18),
          ),
          _book(
            id: 'b3',
            title: 'Notes',
            format: BookFormat.markdown,
            status: ReadingStatus.finished,
            lastOpenedAt: DateTime(2026, 6, 3),
          ),
          _book(
            id: 'b4',
            title: 'Old Classic',
            format: BookFormat.epub,
            status: ReadingStatus.finished,
            lastOpenedAt: DateTime(2025, 11, 20),
            updatedAt: DateTime(2025, 11, 20),
          ),
          _book(
            id: 'b5',
            title: 'Missing Book',
            format: BookFormat.cbz,
            status: ReadingStatus.finished,
            lastOpenedAt: DateTime(2026, 12, 12),
            isMissing: true,
          ),
        ];

        final sessions = <ReadingSessionRecord>[
          // Earlier 6-day consecutive streak (Dec 1..6) across both devices.
          for (var i = 0; i < 6; i++)
            _session(
              id: 'early-$i',
              bookId: 'b1',
              deviceId: i.isEven ? 'dev-phone' : 'dev-tablet',
              day: DateTime(2026, 12, 1 + i),
              durationSeconds: 10 * 60,
              pagesDelta: 5,
            ),
          // Gap from Dec 7..14.
          // Current 4-day consecutive streak ending today (Dec 15..18).
          _session(
            id: 'cur-15',
            bookId: 'b2',
            deviceId: 'dev-phone',
            day: DateTime(2026, 12, 15),
            durationSeconds: 15 * 60,
            pagesDelta: 8,
          ),
          _session(
            id: 'cur-16',
            bookId: 'b2',
            deviceId: 'dev-tablet',
            day: DateTime(2026, 12, 16),
            durationSeconds: 20 * 60,
            pagesDelta: 12,
          ),
          _session(
            id: 'cur-17',
            bookId: 'b2',
            deviceId: 'dev-phone',
            day: DateTime(2026, 12, 17),
            durationSeconds: 25 * 60,
            pagesDelta: 10,
          ),
          // Two sessions on today (Dec 18) across two devices.
          _session(
            id: 'cur-18-phone',
            bookId: 'b2',
            deviceId: 'dev-phone',
            day: DateTime(2026, 12, 18),
            durationSeconds: 10 * 60,
            pagesDelta: 6,
          ),
          _session(
            id: 'cur-18-tablet',
            bookId: 'b3',
            deviceId: 'dev-tablet',
            day: DateTime(2026, 12, 18),
            durationSeconds: 20 * 60,
            pagesDelta: 14,
          ),
        ];

        final stats = ReadingAnalytics.compute(
          sessions: sessions,
          books: books,
          goals: goals,
          now: now,
        );

        // Today: 10 + 20 = 30 min.
        // This week (Mon Dec 14..Fri Dec 18): 15 + 20 + 25 + 30 = 90 min.
        // All time: (6 * 10) + 90 = 150 min (9000 s).
        // Total pages: (6 * 5) + 8 + 12 + 10 + 6 + 14 = 80 pages.
        expect(stats.currentStreakDays, 4);
        expect(stats.longestStreakDays, 6);
        expect(stats.todayMinutes, 30);
        expect(stats.thisWeekMinutes, 90);
        expect(stats.thisMonthMinutes, 150);
        expect(stats.allTimeMinutes, 150);
        expect(stats.allTimeSeconds, 9000);
        expect(stats.totalPagesRead, 80);
        expect(stats.averagePagesPerHour, closeTo(32.0, 0.001));
        expect(stats.dailyMinutes.length, 84);
        expect(stats.last7Days.length, 7);
        expect(stats.last7Days.last.minutes, 30);
        expect(stats.booksFinishedThisYear, 2);
        expect(stats.totalBooksFinished, 3);
        expect(stats.formatCounts, {
          BookFormat.epub: 2,
          BookFormat.pdf: 1,
          BookFormat.markdown: 1,
        });
        expect(stats.dailyGoalProgress, 1.0);
        expect(stats.yearlyGoalProgress, closeTo(0.2, 0.001));
      },
    );

    test('keeps current streak alive when most recent session was yesterday',
        () {
      final sessions = [
        _session(
          id: 'y1',
          bookId: 'b1',
          deviceId: 'dev-phone',
          day: DateTime(2026, 12, 16),
          durationSeconds: 600,
        ),
        _session(
          id: 'y2',
          bookId: 'b1',
          deviceId: 'dev-tablet',
          day: DateTime(2026, 12, 17),
          durationSeconds: 600,
        ),
      ];

      final stats = ReadingAnalytics.compute(
        sessions: sessions,
        books: const [],
        goals: goals,
        now: now,
      );

      expect(stats.todayMinutes, 0);
      expect(stats.currentStreakDays, 2);
      expect(stats.longestStreakDays, 2);
    });
  });

  group('ReadingAnalytics.exportAnnotationsToMarkdown', () {
    test('formats book heading, chapter heading, blockquote, note, and bookmark',
        () {
      final book = _book(
        id: 'dune',
        title: 'Dune',
        author: 'Frank Herbert',
      );
      final highlight = HighlightRecord(
        id: 'h1',
        bookId: book.bookId,
        location: const BookLocation(
          page: 14,
          totalPages: 412,
          fraction: 0.03,
          chapterTitle: 'Chapter 1',
        ),
        chapterTitle: 'Chapter 1',
        selectedText: 'I must not fear.\nFear is the mind-killer.',
        note: 'Key litany motif.',
        color: 'yellow',
        createdAt: DateTime.utc(2026, 12, 18, 9, 30),
        updatedAt: DateTime.utc(2026, 12, 18, 9, 30),
      );
      final bookmark = BookmarkRecord(
        id: 'bm1',
        bookId: book.bookId,
        location: const BookLocation(
          page: 42,
          totalPages: 412,
          fraction: 0.10,
        ),
        chapterTitle: 'Chapter 3',
        label: 'Gom Jabbar Test',
        createdAt: DateTime.utc(2026, 12, 18, 10, 0),
        updatedAt: DateTime.utc(2026, 12, 18, 10, 0),
      );

      final markdown = ReadingAnalytics.exportAnnotationsToMarkdown(
        highlights: [(highlight: highlight, book: book)],
        bookmarks: [(bookmark: bookmark, book: book)],
        filterBookTitle: 'Dune',
      );

      expect(markdown, contains('# Reading Notes — Dune'));
      expect(markdown, contains('## Dune'));
      expect(markdown, contains('*by Frank Herbert*'));
      expect(markdown, contains('### Chapter 1'));
      expect(markdown, contains('> I must not fear.'));
      expect(markdown, contains('> Fear is the mind-killer.'));
      expect(markdown, contains('- **Note:** Key litany motif.'));
      expect(markdown, contains('- **Color:** #yellow'));
      expect(markdown, contains('- **Location:** Page 14 of 412'));
      expect(markdown, contains('### Bookmarks'));
      expect(markdown, contains('- **Gom Jabbar Test** — Page 42 of 412'));
    });

    test('handles empty annotations gracefully', () {
      final markdown = ReadingAnalytics.exportAnnotationsToMarkdown(
        highlights: const [],
        bookmarks: const [],
      );

      expect(markdown, contains('# Reading Notes'));
      expect(
        markdown,
        contains('_No highlights or bookmarks matched the current filter._'),
      );
    });
  });
}
