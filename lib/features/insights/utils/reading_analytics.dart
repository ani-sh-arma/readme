import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

import 'package:readme/core/models/book_format.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reading_status.dart';

/// A single local calendar day's reading total for charts and summaries.
class DailyReadingPoint extends Equatable {
  const DailyReadingPoint({
    required this.date,
    required this.minutes,
    required this.seconds,
  });

  final DateTime date;
  final int minutes;
  final int seconds;

  @override
  List<Object?> get props => [date, minutes, seconds];
}

/// Aggregated reading statistics computed purely from vault records.
class ReadingStatsSnapshot extends Equatable {
  const ReadingStatsSnapshot({
    required this.currentStreakDays,
    required this.longestStreakDays,
    required this.todayMinutes,
    required this.thisWeekMinutes,
    required this.thisMonthMinutes,
    required this.allTimeMinutes,
    required this.allTimeSeconds,
    required this.dailyMinutes,
    required this.last7Days,
    required this.booksFinishedThisYear,
    required this.totalBooksFinished,
    required this.finishedBooksThisYear,
    required this.totalPagesRead,
    required this.averagePagesPerHour,
    required this.formatCounts,
    required this.dailyGoalMinutes,
    required this.yearlyGoalBooks,
    required this.referenceDate,
  });

  final int currentStreakDays;
  final int longestStreakDays;
  final int todayMinutes;
  final int thisWeekMinutes;
  final int thisMonthMinutes;
  final int allTimeMinutes;
  final int allTimeSeconds;

  /// Local calendar dates (`DateTime(y, m, d)`) covering the last 84 days
  /// (12 weeks) ending on [referenceDate].
  final Map<DateTime, int> dailyMinutes;

  /// Seven daily buckets ordered oldest to newest, ending on [referenceDate].
  final List<DailyReadingPoint> last7Days;

  final int booksFinishedThisYear;
  final int totalBooksFinished;
  final List<BookRecord> finishedBooksThisYear;
  final int totalPagesRead;
  final double averagePagesPerHour;
  final Map<BookFormat, int> formatCounts;
  final int dailyGoalMinutes;
  final int yearlyGoalBooks;
  final DateTime referenceDate;

  double get dailyGoalProgress {
    if (dailyGoalMinutes <= 0) return 0.0;
    return (todayMinutes / dailyGoalMinutes).clamp(0.0, 1.0);
  }

  double get yearlyGoalProgress {
    if (yearlyGoalBooks <= 0) return 0.0;
    return (booksFinishedThisYear / yearlyGoalBooks).clamp(0.0, 1.0);
  }

  @override
  List<Object?> get props => [
        currentStreakDays,
        longestStreakDays,
        todayMinutes,
        thisWeekMinutes,
        thisMonthMinutes,
        allTimeMinutes,
        allTimeSeconds,
        dailyMinutes,
        last7Days,
        booksFinishedThisYear,
        totalBooksFinished,
        finishedBooksThisYear,
        totalPagesRead,
        averagePagesPerHour,
        formatCounts,
        dailyGoalMinutes,
        yearlyGoalBooks,
        referenceDate,
      ];
}

/// Pure, side-effect-free calculator for reading statistics and Markdown export.
class ReadingAnalytics {
  ReadingAnalytics._();

  static const int heatmapDays = 84;

  /// Normalizes a [DateTime] to a local calendar date with zeroed time fields.
  static DateTime localDay(DateTime dateTime) {
    final local = dateTime.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  /// Adds [deltaDays] to a local calendar date safely across DST boundaries.
  static DateTime addDays(DateTime day, int deltaDays) {
    return DateTime(day.year, day.month, day.day + deltaDays);
  }

  static int _secondsToDisplayMinutes(int seconds) {
    if (seconds <= 0) return 0;
    final rounded = (seconds / 60.0).round();
    return rounded == 0 ? 1 : rounded;
  }

  /// Computes a complete [ReadingStatsSnapshot] from sessions, books, and goals.
  static ReadingStatsSnapshot compute({
    required List<ReadingSessionRecord> sessions,
    required List<BookRecord> books,
    required ReadingGoals goals,
    DateTime? now,
  }) {
    final today = localDay(now ?? DateTime.now());
    final weekStart = addDays(today, -(today.weekday - DateTime.monday));
    final monthStart = DateTime(today.year, today.month, 1);

    final secondsByDay = <DateTime, int>{};
    final activeDays = <DateTime>{};

    var allTimeSeconds = 0;
    var thisWeekSeconds = 0;
    var thisMonthSeconds = 0;
    var totalPagesRead = 0;

    for (final session in sessions) {
      final day = localDay(session.startedAt);
      final duration = math.max(0, session.durationSeconds);

      activeDays.add(day);
      secondsByDay[day] = (secondsByDay[day] ?? 0) + duration;

      allTimeSeconds += duration;
      if (!day.isBefore(weekStart) && !day.isAfter(today)) {
        thisWeekSeconds += duration;
      }
      if (!day.isBefore(monthStart) && !day.isAfter(today)) {
        thisMonthSeconds += duration;
      }
      if (session.pagesDelta > 0) {
        totalPagesRead += session.pagesDelta;
      }
    }

    final sortedActiveDays = activeDays.toList()..sort();
    var longestStreakDays = 0;
    var runningStreak = 0;
    DateTime? previousDay;
    for (final day in sortedActiveDays) {
      if (previousDay != null && day == addDays(previousDay, 1)) {
        runningStreak += 1;
      } else {
        runningStreak = 1;
      }
      if (runningStreak > longestStreakDays) {
        longestStreakDays = runningStreak;
      }
      previousDay = day;
    }

    var currentStreakDays = 0;
    final yesterday = addDays(today, -1);
    DateTime? cursor;
    if (activeDays.contains(today)) {
      cursor = today;
    } else if (activeDays.contains(yesterday)) {
      cursor = yesterday;
    }
    while (cursor != null && activeDays.contains(cursor)) {
      currentStreakDays += 1;
      cursor = addDays(cursor, -1);
    }

    final dailyMinutes = <DateTime, int>{};
    for (var offset = heatmapDays - 1; offset >= 0; offset--) {
      final day = addDays(today, -offset);
      final secs = secondsByDay[day] ?? 0;
      dailyMinutes[day] = _secondsToDisplayMinutes(secs);
    }

    final last7Days = <DailyReadingPoint>[];
    for (var offset = 6; offset >= 0; offset--) {
      final day = addDays(today, -offset);
      final secs = secondsByDay[day] ?? 0;
      last7Days.add(
        DailyReadingPoint(
          date: day,
          minutes: _secondsToDisplayMinutes(secs),
          seconds: secs,
        ),
      );
    }

    final todaySeconds = secondsByDay[today] ?? 0;
    final formatCounts = <BookFormat, int>{};
    final finishedThisYear = <BookRecord>[];
    var totalBooksFinished = 0;

    for (final book in books) {
      if (book.isMissing) continue;
      formatCounts[book.format] = (formatCounts[book.format] ?? 0) + 1;
      if (book.readingStatus == ReadingStatus.finished) {
        totalBooksFinished += 1;
        final finishedDate = (book.lastOpenedAt ?? book.updatedAt).toLocal();
        if (finishedDate.year == today.year) {
          finishedThisYear.add(book);
        }
      }
    }

    finishedThisYear.sort((a, b) {
      final aDate = a.lastOpenedAt ?? a.updatedAt;
      final bDate = b.lastOpenedAt ?? b.updatedAt;
      return bDate.compareTo(aDate);
    });

    final averagePagesPerHour = allTimeSeconds > 0
        ? totalPagesRead / (allTimeSeconds / 3600.0)
        : 0.0;

    return ReadingStatsSnapshot(
      currentStreakDays: currentStreakDays,
      longestStreakDays: longestStreakDays,
      todayMinutes: _secondsToDisplayMinutes(todaySeconds),
      thisWeekMinutes: _secondsToDisplayMinutes(thisWeekSeconds),
      thisMonthMinutes: _secondsToDisplayMinutes(thisMonthSeconds),
      allTimeMinutes: _secondsToDisplayMinutes(allTimeSeconds),
      allTimeSeconds: allTimeSeconds,
      dailyMinutes: Map.unmodifiable(dailyMinutes),
      last7Days: List.unmodifiable(last7Days),
      booksFinishedThisYear: finishedThisYear.length,
      totalBooksFinished: totalBooksFinished,
      finishedBooksThisYear: List.unmodifiable(finishedThisYear),
      totalPagesRead: totalPagesRead,
      averagePagesPerHour: averagePagesPerHour,
      formatCounts: Map.unmodifiable(formatCounts),
      dailyGoalMinutes: goals.dailyMinutesTarget,
      yearlyGoalBooks: goals.yearlyBooksTarget,
      referenceDate: today,
    );
  }

  /// Generates clean, Obsidian-friendly Markdown grouped by Book → Chapter.
  static String exportAnnotationsToMarkdown({
    required List<({HighlightRecord highlight, BookRecord book})> highlights,
    required List<({BookmarkRecord bookmark, BookRecord book})> bookmarks,
    String? filterBookTitle,
  }) {
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm');
    final buf = StringBuffer();

    final heading = (filterBookTitle != null && filterBookTitle.trim().isNotEmpty)
        ? '# Reading Notes — ${filterBookTitle.trim()}'
        : '# Reading Notes';
    buf
      ..writeln(heading)
      ..writeln()
      ..writeln('*Exported from ReadMe on ${dateFmt.format(DateTime.now().toLocal())}*')
      ..writeln();

    if (highlights.isEmpty && bookmarks.isEmpty) {
      buf.writeln('_No highlights or bookmarks matched the current filter._');
      return buf.toString();
    }

    final booksById = <String, BookRecord>{};
    final highlightsByBook = <String, List<HighlightRecord>>{};
    final bookmarksByBook = <String, List<BookmarkRecord>>{};

    for (final entry in highlights) {
      booksById[entry.book.bookId] = entry.book;
      highlightsByBook
          .putIfAbsent(entry.book.bookId, () => [])
          .add(entry.highlight);
    }
    for (final entry in bookmarks) {
      booksById[entry.book.bookId] = entry.book;
      bookmarksByBook
          .putIfAbsent(entry.book.bookId, () => [])
          .add(entry.bookmark);
    }

    final sortedBooks = booksById.values.toList()
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));

    for (var bookIdx = 0; bookIdx < sortedBooks.length; bookIdx++) {
      final book = sortedBooks[bookIdx];
      final bookHighlights = highlightsByBook[book.bookId] ?? const [];
      final bookBookmarks = bookmarksByBook[book.bookId] ?? const [];

      buf.writeln('## ${book.title}');
      if (book.author.trim().isNotEmpty) {
        buf.writeln('*by ${book.author.trim()}*');
      }
      buf.writeln();

      if (bookHighlights.isNotEmpty) {
        final byChapter = <String, List<HighlightRecord>>{};
        for (final h in bookHighlights) {
          final chapter = h.chapterTitle.trim().isNotEmpty
              ? h.chapterTitle.trim()
              : (h.location.chapterTitle?.trim().isNotEmpty ?? false)
                  ? h.location.chapterTitle!.trim()
                  : 'General';
          byChapter.putIfAbsent(chapter, () => []).add(h);
        }

        for (final chapterEntry in byChapter.entries) {
          buf
            ..writeln('### ${chapterEntry.key}')
            ..writeln();

          final chapterItems = List<HighlightRecord>.from(chapterEntry.value)
            ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

          for (final h in chapterItems) {
            final quoteLines = h.selectedText.trim().split('\n');
            for (final line in quoteLines) {
              buf.writeln('> $line');
            }
            buf
              ..writeln()
              ..writeln('- **Color:** #${h.color}')
              ..writeln('- **Location:** ${h.location.displayLabel}')
              ..writeln('- **Date:** ${dateFmt.format(h.createdAt.toLocal())}');
            if (h.note.trim().isNotEmpty) {
              buf.writeln('- **Note:** ${h.note.trim()}');
            }
            buf.writeln();
          }
        }
      }

      if (bookBookmarks.isNotEmpty) {
        buf
          ..writeln('### Bookmarks')
          ..writeln();
        final sortedBookmarks = List<BookmarkRecord>.from(bookBookmarks)
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        for (final b in sortedBookmarks) {
          final label = b.label.trim().isNotEmpty
              ? b.label.trim()
              : b.chapterTitle.trim().isNotEmpty
                  ? b.chapterTitle.trim()
                  : 'Bookmark';
          buf.writeln(
            '- **$label** — ${b.location.displayLabel} '
            '(${dateFmt.format(b.createdAt.toLocal())})',
          );
        }
        buf.writeln();
      }

      if (bookIdx < sortedBooks.length - 1) {
        buf
          ..writeln('---')
          ..writeln();
      }
    }

    return '${buf.toString().trimRight()}\n';
  }

  /// Formats a duration in minutes into a compact readable string (`1h 24m` or `42m`).
  static String formatMinutes(int minutes) {
    if (minutes < 60) return '${minutes}m';
    final hours = minutes ~/ 60;
    final rem = minutes % 60;
    if (rem == 0) return '${hours}h';
    return '${hours}h ${rem}m';
  }

  /// Formats a duration in seconds into a readable string (`24 min`, `1h 12m`, `<1 min`).
  static String formatDurationSeconds(int seconds) {
    if (seconds <= 0) return '0 min';
    if (seconds < 60) return '<1 min';
    final totalMinutes = (seconds / 60.0).round();
    if (totalMinutes < 60) return '$totalMinutes min';
    final hours = totalMinutes ~/ 60;
    final rem = totalMinutes % 60;
    if (rem == 0) return '${hours}h';
    return '${hours}h ${rem}m';
  }
}
