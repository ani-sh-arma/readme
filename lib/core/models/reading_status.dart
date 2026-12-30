/// Reading lifecycle status assigned to a book in the user's library.
enum ReadingStatus {
  wantToRead,
  reading,
  paused,
  finished,
  dnf;

  /// Stable snake_case serialization key stored in JSON sidecars and Drift.
  String get key => switch (this) {
        ReadingStatus.wantToRead => 'want_to_read',
        ReadingStatus.reading => 'reading',
        ReadingStatus.paused => 'paused',
        ReadingStatus.finished => 'finished',
        ReadingStatus.dnf => 'dnf',
      };

  /// Human-readable status label for chips, menus, and filter controls.
  String get label => switch (this) {
        ReadingStatus.wantToRead => 'Want to Read',
        ReadingStatus.reading => 'Reading',
        ReadingStatus.paused => 'Paused',
        ReadingStatus.finished => 'Finished',
        ReadingStatus.dnf => 'DNF',
      };

  /// Parses a persisted status key, falling back to [ReadingStatus.wantToRead].
  static ReadingStatus fromKey(String? key) {
    final normalized = key?.trim().toLowerCase();
    return switch (normalized) {
      'want_to_read' || 'wanttoread' => ReadingStatus.wantToRead,
      'reading' => ReadingStatus.reading,
      'paused' => ReadingStatus.paused,
      'finished' => ReadingStatus.finished,
      'dnf' => ReadingStatus.dnf,
      _ => ReadingStatus.wantToRead,
    };
  }
}
