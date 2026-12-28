import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reading_status.dart';

/// Formats accumulated reading seconds into a concise string like `1h 20m` or `14m`.
String? formatReadingDuration(int seconds) {
  if (seconds <= 0) return null;
  if (seconds < 60) return '<1m';
  final totalMinutes = seconds ~/ 60;
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours == 0) return '${minutes}m';
  if (minutes == 0) return '${hours}h';
  return '${hours}h ${minutes}m';
}

/// Formats an estimated remaining [Duration] like `2h 15m left` or `14 min left`.
String formatDurationEta(Duration duration) {
  final totalMinutes = duration.inMinutes;
  if (totalMinutes <= 1) return '1 min left';
  if (totalMinutes < 60) return '$totalMinutes min left';
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (minutes == 0) return '${hours}h left';
  return '${hours}h ${minutes}m left';
}

/// Formats byte sizes cleanly for metadata summaries.
String formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(kb >= 100 ? 0 : 1)} KB';
  final mb = kb / 1024;
  if (mb < 1024) return '${mb.toStringAsFixed(mb >= 100 ? 0 : 1)} MB';
  final gb = mb / 1024;
  return '${gb.toStringAsFixed(1)} GB';
}

/// Formats a timestamp into a compact editorial date string.
String formatShortDate(DateTime dateTime) {
  return DateFormat.yMMMd().format(dateTime.toLocal());
}

/// Human-readable label for each [LibrarySortField].
String sortFieldLabel(LibrarySortField field) => switch (field) {
      LibrarySortField.lastRead => 'Last Read',
      LibrarySortField.dateAdded => 'Date Added',
      LibrarySortField.title => 'Title',
      LibrarySortField.author => 'Author',
      LibrarySortField.progress => 'Progress',
      LibrarySortField.fileSize => 'File Size',
      LibrarySortField.rating => 'Rating',
    };

/// Semantic accent color for a [ReadingStatus] badge.
Color readingStatusColor(ReadingStatus status, ColorScheme colors) =>
    switch (status) {
      ReadingStatus.wantToRead => colors.onSurfaceVariant,
      ReadingStatus.reading => colors.primary,
      ReadingStatus.paused => const Color(0xFFB7791F),
      ReadingStatus.finished => const Color(0xFF2F855A),
      ReadingStatus.dnf => colors.error,
    };

/// Maps highlight color keys to crisp editorial swatch colors.
Color highlightColorSwatch(String key) => switch (key) {
      'green' => const Color(0xFF48BB78),
      'blue' => const Color(0xFF4299E1),
      'pink' => const Color(0xFFED64A6),
      'purple' => const Color(0xFF9F7AEA),
      _ => const Color(0xFFECC94B),
    };
