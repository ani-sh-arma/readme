import 'dart:ui';

import 'package:equatable/equatable.dart';

import 'reader_theme.dart';

/// Color transformation mode applied to PDF pages.
enum PdfThemeMode {
  smartTint,
  duotoneScan,
  highContrastInvert,
  original,
}

/// Page flow arrangement in the PDF viewer.
enum PdfLayoutMode {
  vertical,
  horizontal,
  facing,
}

/// Reading direction and layout mode for CBZ comic archives.
enum ComicReadingMode {
  ltr,
  rtl,
  webtoon,
  spread,
}

/// Pagination mode for reflowable books (EPUB, MOBI, FB2, HTML, TXT, MD).
enum ScrollFlowMode {
  paginated,
  scrolled,
}

/// Screen edge tap-zone mapping inside readers.
enum TapZoneMode {
  standard,
  leftHanded,
  disabled,
}

/// Application shell theme preference.
enum AppThemePreference {
  system,
  light,
  dark,
  oled,
}

/// Sort key applied to library book listings.
enum LibrarySortField {
  lastRead,
  dateAdded,
  title,
  author,
  progress,
  fileSize,
  rating,
}

/// Visual layout mode for the library shelf view.
enum LibraryViewMode {
  grid,
  compactGrid,
  list,
}

const Object _unset = Object();

T _enumByName<T extends Enum>(List<T> values, Object? raw, T fallback) {
  if (raw is String) {
    for (final value in values) {
      if (value.name == raw) return value;
    }
  }
  return fallback;
}

double _asDouble(Object? raw, double fallback) =>
    raw is num ? raw.toDouble() : fallback;

int _asInt(Object? raw, int fallback) => raw is num ? raw.toInt() : fallback;

bool _asBool(Object? raw, bool fallback) => raw is bool ? raw : fallback;

String? _asNullableString(Object? raw) => raw is String ? raw : null;

double? _asNullableDouble(Object? raw) => raw is num ? raw.toDouble() : null;

int? _asNullableInt(Object? raw) => raw is num ? raw.toInt() : null;

bool? _asNullableBool(Object? raw) => raw is bool ? raw : null;

T? _nullableEnumByName<T extends Enum>(List<T> values, Object? raw) {
  if (raw is String) {
    for (final value in values) {
      if (value.name == raw) return value;
    }
  }
  return null;
}

/// Typography and layout settings shared across reflowable formats.
class ReflowableSettings extends Equatable {
  const ReflowableSettings({
    this.themeId = 'paper_light',
    this.fontFamily = 'Serif',
    this.fontSize = 18.0,
    this.fontWeight = 400,
    this.lineHeight = 1.6,
    this.letterSpacing = 0.0,
    this.paragraphSpacing = 12.0,
    this.horizontalMargin = 22.0,
    this.verticalMargin = 24.0,
    this.textAlign = 'justify',
    this.hyphenation = true,
    this.overridePublisherStyles = false,
    this.flowMode = ScrollFlowMode.paginated,
    this.columns = 0,
    this.autoScrollSpeed = 30.0,
  });

  final String themeId;
  final String fontFamily;
  final double fontSize;
  final int fontWeight;
  final double lineHeight;
  final double letterSpacing;
  final double paragraphSpacing;
  final double horizontalMargin;
  final double verticalMargin;

  /// `'justify'` or `'left'`.
  final String textAlign;
  final bool hyphenation;
  final bool overridePublisherStyles;
  final ScrollFlowMode flowMode;

  /// `0` = automatic based on width, `1` = single column, `2` = two columns.
  final int columns;
  final double autoScrollSpeed;

  ReflowableSettings copyWith({
    String? themeId,
    String? fontFamily,
    double? fontSize,
    int? fontWeight,
    double? lineHeight,
    double? letterSpacing,
    double? paragraphSpacing,
    double? horizontalMargin,
    double? verticalMargin,
    String? textAlign,
    bool? hyphenation,
    bool? overridePublisherStyles,
    ScrollFlowMode? flowMode,
    int? columns,
    double? autoScrollSpeed,
  }) {
    return ReflowableSettings(
      themeId: themeId ?? this.themeId,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: fontSize ?? this.fontSize,
      fontWeight: fontWeight ?? this.fontWeight,
      lineHeight: lineHeight ?? this.lineHeight,
      letterSpacing: letterSpacing ?? this.letterSpacing,
      paragraphSpacing: paragraphSpacing ?? this.paragraphSpacing,
      horizontalMargin: horizontalMargin ?? this.horizontalMargin,
      verticalMargin: verticalMargin ?? this.verticalMargin,
      textAlign: textAlign ?? this.textAlign,
      hyphenation: hyphenation ?? this.hyphenation,
      overridePublisherStyles:
          overridePublisherStyles ?? this.overridePublisherStyles,
      flowMode: flowMode ?? this.flowMode,
      columns: columns ?? this.columns,
      autoScrollSpeed: autoScrollSpeed ?? this.autoScrollSpeed,
    );
  }

  Map<String, dynamic> toJson() => {
        'themeId': themeId,
        'fontFamily': fontFamily,
        'fontSize': fontSize,
        'fontWeight': fontWeight,
        'lineHeight': lineHeight,
        'letterSpacing': letterSpacing,
        'paragraphSpacing': paragraphSpacing,
        'horizontalMargin': horizontalMargin,
        'verticalMargin': verticalMargin,
        'textAlign': textAlign,
        'hyphenation': hyphenation,
        'overridePublisherStyles': overridePublisherStyles,
        'flowMode': flowMode.name,
        'columns': columns,
        'autoScrollSpeed': autoScrollSpeed,
      };

  factory ReflowableSettings.fromJson(Map<String, dynamic> json) {
    final align = json['textAlign'];
    return ReflowableSettings(
      themeId: _asNullableString(json['themeId']) ?? 'paper_light',
      fontFamily: _asNullableString(json['fontFamily']) ?? 'Serif',
      fontSize: _asDouble(json['fontSize'], 18.0),
      fontWeight: _asInt(json['fontWeight'], 400),
      lineHeight: _asDouble(json['lineHeight'], 1.6),
      letterSpacing: _asDouble(json['letterSpacing'], 0.0),
      paragraphSpacing: _asDouble(json['paragraphSpacing'], 12.0),
      horizontalMargin: _asDouble(json['horizontalMargin'], 22.0),
      verticalMargin: _asDouble(json['verticalMargin'], 24.0),
      textAlign: align == 'left' ? 'left' : 'justify',
      hyphenation: _asBool(json['hyphenation'], true),
      overridePublisherStyles:
          _asBool(json['overridePublisherStyles'], false),
      flowMode: _enumByName(
        ScrollFlowMode.values,
        json['flowMode'],
        ScrollFlowMode.paginated,
      ),
      columns: _asInt(json['columns'], 0).clamp(0, 2),
      autoScrollSpeed: _asDouble(json['autoScrollSpeed'], 30.0),
    );
  }

  @override
  List<Object?> get props => [
        themeId,
        fontFamily,
        fontSize,
        fontWeight,
        lineHeight,
        letterSpacing,
        paragraphSpacing,
        horizontalMargin,
        verticalMargin,
        textAlign,
        hyphenation,
        overridePublisherStyles,
        flowMode,
        columns,
        autoScrollSpeed,
      ];
}

/// Viewer configuration for PDF documents.
class PdfSettings extends Equatable {
  const PdfSettings({
    this.themeId = 'paper_light',
    this.themeMode = PdfThemeMode.smartTint,
    this.layoutMode = PdfLayoutMode.vertical,
    this.autoCropMargins = false,
    this.reflowMode = false,
    this.reflowFontSize = 18.0,
  });

  final String themeId;
  final PdfThemeMode themeMode;
  final PdfLayoutMode layoutMode;
  final bool autoCropMargins;
  final bool reflowMode;
  final double reflowFontSize;

  PdfSettings copyWith({
    String? themeId,
    PdfThemeMode? themeMode,
    PdfLayoutMode? layoutMode,
    bool? autoCropMargins,
    bool? reflowMode,
    double? reflowFontSize,
  }) {
    return PdfSettings(
      themeId: themeId ?? this.themeId,
      themeMode: themeMode ?? this.themeMode,
      layoutMode: layoutMode ?? this.layoutMode,
      autoCropMargins: autoCropMargins ?? this.autoCropMargins,
      reflowMode: reflowMode ?? this.reflowMode,
      reflowFontSize: reflowFontSize ?? this.reflowFontSize,
    );
  }

  Map<String, dynamic> toJson() => {
        'themeId': themeId,
        'themeMode': themeMode.name,
        'layoutMode': layoutMode.name,
        'autoCropMargins': autoCropMargins,
        'reflowMode': reflowMode,
        'reflowFontSize': reflowFontSize,
      };

  factory PdfSettings.fromJson(Map<String, dynamic> json) {
    return PdfSettings(
      themeId: _asNullableString(json['themeId']) ?? 'paper_light',
      themeMode: _enumByName(
        PdfThemeMode.values,
        json['themeMode'],
        PdfThemeMode.smartTint,
      ),
      layoutMode: _enumByName(
        PdfLayoutMode.values,
        json['layoutMode'],
        PdfLayoutMode.vertical,
      ),
      autoCropMargins: _asBool(json['autoCropMargins'], false),
      reflowMode: _asBool(json['reflowMode'], false),
      reflowFontSize: _asDouble(json['reflowFontSize'], 18.0),
    );
  }

  @override
  List<Object?> get props => [
        themeId,
        themeMode,
        layoutMode,
        autoCropMargins,
        reflowMode,
        reflowFontSize,
      ];
}

/// Viewer configuration for CBZ comic archives.
class ComicSettings extends Equatable {
  const ComicSettings({
    this.readingMode = ComicReadingMode.ltr,
    this.nightDimming = 0.0,
    this.sepiaTint = false,
    this.fitWidth = true,
  });

  final ComicReadingMode readingMode;
  final double nightDimming;
  final bool sepiaTint;
  final bool fitWidth;

  ComicSettings copyWith({
    ComicReadingMode? readingMode,
    double? nightDimming,
    bool? sepiaTint,
    bool? fitWidth,
  }) {
    return ComicSettings(
      readingMode: readingMode ?? this.readingMode,
      nightDimming: (nightDimming ?? this.nightDimming).clamp(0.0, 0.7),
      sepiaTint: sepiaTint ?? this.sepiaTint,
      fitWidth: fitWidth ?? this.fitWidth,
    );
  }

  Map<String, dynamic> toJson() => {
        'readingMode': readingMode.name,
        'nightDimming': nightDimming,
        'sepiaTint': sepiaTint,
        'fitWidth': fitWidth,
      };

  factory ComicSettings.fromJson(Map<String, dynamic> json) {
    return ComicSettings(
      readingMode: _enumByName(
        ComicReadingMode.values,
        json['readingMode'],
        ComicReadingMode.ltr,
      ),
      nightDimming: _asDouble(json['nightDimming'], 0.0).clamp(0.0, 0.7),
      sepiaTint: _asBool(json['sepiaTint'], false),
      fitWidth: _asBool(json['fitWidth'], true),
    );
  }

  @override
  List<Object?> get props => [readingMode, nightDimming, sepiaTint, fitWidth];
}

/// User-defined reading cadence targets and pace estimation baseline.
class ReadingGoals extends Equatable {
  const ReadingGoals({
    this.dailyMinutesTarget = 30,
    this.yearlyBooksTarget = 12,
    this.readingSpeedWpm = 220,
  });

  final int dailyMinutesTarget;
  final int yearlyBooksTarget;
  final int readingSpeedWpm;

  ReadingGoals copyWith({
    int? dailyMinutesTarget,
    int? yearlyBooksTarget,
    int? readingSpeedWpm,
  }) {
    return ReadingGoals(
      dailyMinutesTarget: dailyMinutesTarget ?? this.dailyMinutesTarget,
      yearlyBooksTarget: yearlyBooksTarget ?? this.yearlyBooksTarget,
      readingSpeedWpm: readingSpeedWpm ?? this.readingSpeedWpm,
    );
  }

  Map<String, dynamic> toJson() => {
        'dailyMinutesTarget': dailyMinutesTarget,
        'yearlyBooksTarget': yearlyBooksTarget,
        'readingSpeedWpm': readingSpeedWpm,
      };

  factory ReadingGoals.fromJson(Map<String, dynamic> json) {
    return ReadingGoals(
      dailyMinutesTarget: _asInt(json['dailyMinutesTarget'], 30),
      yearlyBooksTarget: _asInt(json['yearlyBooksTarget'], 12),
      readingSpeedWpm: _asInt(json['readingSpeedWpm'], 220),
    );
  }

  @override
  List<Object?> get props => [
        dailyMinutesTarget,
        yearlyBooksTarget,
        readingSpeedWpm,
      ];
}

/// Persisted display preferences for the library screen.
class LibraryPrefs extends Equatable {
  const LibraryPrefs({
    this.sortField = LibrarySortField.lastRead,
    this.ascending = false,
    this.viewMode = LibraryViewMode.grid,
    this.showReadingHero = true,
  });

  final LibrarySortField sortField;
  final bool ascending;
  final LibraryViewMode viewMode;
  final bool showReadingHero;

  LibraryPrefs copyWith({
    LibrarySortField? sortField,
    bool? ascending,
    LibraryViewMode? viewMode,
    bool? showReadingHero,
  }) {
    return LibraryPrefs(
      sortField: sortField ?? this.sortField,
      ascending: ascending ?? this.ascending,
      viewMode: viewMode ?? this.viewMode,
      showReadingHero: showReadingHero ?? this.showReadingHero,
    );
  }

  Map<String, dynamic> toJson() => {
        'sortField': sortField.name,
        'ascending': ascending,
        'viewMode': viewMode.name,
        'showReadingHero': showReadingHero,
      };

  factory LibraryPrefs.fromJson(Map<String, dynamic> json) {
    return LibraryPrefs(
      sortField: _enumByName(
        LibrarySortField.values,
        json['sortField'],
        LibrarySortField.lastRead,
      ),
      ascending: _asBool(json['ascending'], false),
      viewMode: _enumByName(
        LibraryViewMode.values,
        json['viewMode'],
        LibraryViewMode.grid,
      ),
      showReadingHero: _asBool(json['showReadingHero'], true),
    );
  }

  @override
  List<Object?> get props => [sortField, ascending, viewMode, showReadingHero];
}

/// Portable global application and reader configuration stored in the vault.
class GlobalReaderConfig extends Equatable {
  const GlobalReaderConfig({
    this.schemaVersion = 1,
    this.appTheme = AppThemePreference.system,
    this.appAccentHex = '#2B6CB0',
    this.autoMatchSystemTheme = true,
    this.dayThemeId = 'paper_light',
    this.nightThemeId = 'slate_dark',
    this.customThemes = const [],
    this.reflowable = const ReflowableSettings(),
    this.pdf = const PdfSettings(),
    this.comic = const ComicSettings(),
    this.tapZoneMode = TapZoneMode.standard,
    this.volumeKeysEnabled = true,
    this.keepScreenAwake = true,
    this.showHeaderFooter = true,
    this.readingRulerEnabled = false,
    this.idleTimeoutSeconds = 90,
    this.goals = const ReadingGoals(),
    this.libraryPrefs = const LibraryPrefs(),
    required this.updatedAt,
  });

  factory GlobalReaderConfig.defaults({DateTime? updatedAt}) {
    return GlobalReaderConfig(
      updatedAt: (updatedAt ?? DateTime.now()).toUtc(),
    );
  }

  final int schemaVersion;
  final AppThemePreference appTheme;
  final String appAccentHex;
  final bool autoMatchSystemTheme;
  final String dayThemeId;
  final String nightThemeId;
  final List<ReaderTheme> customThemes;
  final ReflowableSettings reflowable;
  final PdfSettings pdf;
  final ComicSettings comic;
  final TapZoneMode tapZoneMode;
  final bool volumeKeysEnabled;
  final bool keepScreenAwake;
  final bool showHeaderFooter;
  final bool readingRulerEnabled;
  final int idleTimeoutSeconds;
  final ReadingGoals goals;
  final LibraryPrefs libraryPrefs;
  final DateTime updatedAt;

  GlobalReaderConfig copyWith({
    int? schemaVersion,
    AppThemePreference? appTheme,
    String? appAccentHex,
    bool? autoMatchSystemTheme,
    String? dayThemeId,
    String? nightThemeId,
    List<ReaderTheme>? customThemes,
    ReflowableSettings? reflowable,
    PdfSettings? pdf,
    ComicSettings? comic,
    TapZoneMode? tapZoneMode,
    bool? volumeKeysEnabled,
    bool? keepScreenAwake,
    bool? showHeaderFooter,
    bool? readingRulerEnabled,
    int? idleTimeoutSeconds,
    ReadingGoals? goals,
    LibraryPrefs? libraryPrefs,
    DateTime? updatedAt,
  }) {
    return GlobalReaderConfig(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      appTheme: appTheme ?? this.appTheme,
      appAccentHex: appAccentHex ?? this.appAccentHex,
      autoMatchSystemTheme:
          autoMatchSystemTheme ?? this.autoMatchSystemTheme,
      dayThemeId: dayThemeId ?? this.dayThemeId,
      nightThemeId: nightThemeId ?? this.nightThemeId,
      customThemes: customThemes ?? this.customThemes,
      reflowable: reflowable ?? this.reflowable,
      pdf: pdf ?? this.pdf,
      comic: comic ?? this.comic,
      tapZoneMode: tapZoneMode ?? this.tapZoneMode,
      volumeKeysEnabled: volumeKeysEnabled ?? this.volumeKeysEnabled,
      keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
      showHeaderFooter: showHeaderFooter ?? this.showHeaderFooter,
      readingRulerEnabled: readingRulerEnabled ?? this.readingRulerEnabled,
      idleTimeoutSeconds: idleTimeoutSeconds ?? this.idleTimeoutSeconds,
      goals: goals ?? this.goals,
      libraryPrefs: libraryPrefs ?? this.libraryPrefs,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'appTheme': appTheme.name,
        'appAccentHex': appAccentHex,
        'autoMatchSystemTheme': autoMatchSystemTheme,
        'dayThemeId': dayThemeId,
        'nightThemeId': nightThemeId,
        'customThemes': customThemes.map((t) => t.toJson()).toList(),
        'reflowable': reflowable.toJson(),
        'pdf': pdf.toJson(),
        'comic': comic.toJson(),
        'tapZoneMode': tapZoneMode.name,
        'volumeKeysEnabled': volumeKeysEnabled,
        'keepScreenAwake': keepScreenAwake,
        'showHeaderFooter': showHeaderFooter,
        'readingRulerEnabled': readingRulerEnabled,
        'idleTimeoutSeconds': idleTimeoutSeconds,
        'goals': goals.toJson(),
        'libraryPrefs': libraryPrefs.toJson(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory GlobalReaderConfig.fromJson(Map<String, dynamic> json) {
    final themesRaw = json['customThemes'];
    final customThemes = <ReaderTheme>[];
    if (themesRaw is List) {
      for (final item in themesRaw) {
        if (item is Map<String, dynamic>) {
          customThemes.add(ReaderTheme.fromJson(item));
        } else if (item is Map) {
          customThemes.add(
            ReaderTheme.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final reflowRaw = json['reflowable'];
    final pdfRaw = json['pdf'];
    final comicRaw = json['comic'];
    final goalsRaw = json['goals'];
    final libraryRaw = json['libraryPrefs'];
    final updatedRaw = json['updatedAt'];

    return GlobalReaderConfig(
      schemaVersion: _asInt(json['schemaVersion'], 1),
      appTheme: _enumByName(
        AppThemePreference.values,
        json['appTheme'],
        AppThemePreference.system,
      ),
      appAccentHex: _asNullableString(json['appAccentHex']) ?? '#2B6CB0',
      autoMatchSystemTheme: _asBool(json['autoMatchSystemTheme'], true),
      dayThemeId: _asNullableString(json['dayThemeId']) ?? 'paper_light',
      nightThemeId: _asNullableString(json['nightThemeId']) ?? 'slate_dark',
      customThemes: List.unmodifiable(customThemes),
      reflowable: reflowRaw is Map
          ? ReflowableSettings.fromJson(Map<String, dynamic>.from(reflowRaw))
          : const ReflowableSettings(),
      pdf: pdfRaw is Map
          ? PdfSettings.fromJson(Map<String, dynamic>.from(pdfRaw))
          : const PdfSettings(),
      comic: comicRaw is Map
          ? ComicSettings.fromJson(Map<String, dynamic>.from(comicRaw))
          : const ComicSettings(),
      tapZoneMode: _enumByName(
        TapZoneMode.values,
        json['tapZoneMode'],
        TapZoneMode.standard,
      ),
      volumeKeysEnabled: _asBool(json['volumeKeysEnabled'], true),
      keepScreenAwake: _asBool(json['keepScreenAwake'], true),
      showHeaderFooter: _asBool(json['showHeaderFooter'], true),
      readingRulerEnabled: _asBool(json['readingRulerEnabled'], false),
      idleTimeoutSeconds: _asInt(json['idleTimeoutSeconds'], 90),
      goals: goalsRaw is Map
          ? ReadingGoals.fromJson(Map<String, dynamic>.from(goalsRaw))
          : const ReadingGoals(),
      libraryPrefs: libraryRaw is Map
          ? LibraryPrefs.fromJson(Map<String, dynamic>.from(libraryRaw))
          : const LibraryPrefs(),
      updatedAt: updatedRaw is String
          ? (DateTime.tryParse(updatedRaw)?.toUtc() ??
              DateTime.fromMillisecondsSinceEpoch(0, isUtc: true))
          : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  @override
  List<Object?> get props => [
        schemaVersion,
        appTheme,
        appAccentHex,
        autoMatchSystemTheme,
        dayThemeId,
        nightThemeId,
        customThemes,
        reflowable,
        pdf,
        comic,
        tapZoneMode,
        volumeKeysEnabled,
        keepScreenAwake,
        showHeaderFooter,
        readingRulerEnabled,
        idleTimeoutSeconds,
        goals,
        libraryPrefs,
        updatedAt,
      ];
}

/// Optional per-book overrides layered on top of [GlobalReaderConfig].
class BookSettingsOverride extends Equatable {
  const BookSettingsOverride({
    this.themeId,
    this.fontFamily,
    this.fontSize,
    this.lineHeight,
    this.horizontalMargin,
    this.flowMode,
    this.textAlign,
    this.overridePublisherStyles,
    this.pdfThemeMode,
    this.pdfLayoutMode,
    this.pdfAutoCrop,
    this.pdfReflowMode,
    this.comicReadingMode,
    this.comicNightDimming,
    this.sleepTimerMinutes,
  });

  final String? themeId;
  final String? fontFamily;
  final double? fontSize;
  final double? lineHeight;
  final double? horizontalMargin;
  final ScrollFlowMode? flowMode;
  final String? textAlign;
  final bool? overridePublisherStyles;
  final PdfThemeMode? pdfThemeMode;
  final PdfLayoutMode? pdfLayoutMode;
  final bool? pdfAutoCrop;
  final bool? pdfReflowMode;
  final ComicReadingMode? comicReadingMode;
  final double? comicNightDimming;
  final int? sleepTimerMinutes;

  /// Whether at least one per-book override field is set.
  bool get hasOverrides =>
      themeId != null ||
      fontFamily != null ||
      fontSize != null ||
      lineHeight != null ||
      horizontalMargin != null ||
      flowMode != null ||
      textAlign != null ||
      overridePublisherStyles != null ||
      pdfThemeMode != null ||
      pdfLayoutMode != null ||
      pdfAutoCrop != null ||
      pdfReflowMode != null ||
      comicReadingMode != null ||
      comicNightDimming != null ||
      sleepTimerMinutes != null;

  /// Resolves the effective reader theme ID considering book overrides and
  /// automatic system light/dark matching.
  String resolveEffectiveThemeId(
    GlobalReaderConfig global, {
    required Brightness platformBrightness,
    bool isPdf = false,
  }) {
    final override = themeId;
    if (override != null && override.isNotEmpty) return override;
    if (global.autoMatchSystemTheme) {
      return platformBrightness == Brightness.dark
          ? global.nightThemeId
          : global.dayThemeId;
    }
    return isPdf ? global.pdf.themeId : global.reflowable.themeId;
  }

  /// Resolves effective reflowable typography and layout settings.
  ReflowableSettings resolveReflowable(
    GlobalReaderConfig global, {
    required Brightness platformBrightness,
  }) {
    final base = global.reflowable;
    return base.copyWith(
      themeId: resolveEffectiveThemeId(
        global,
        platformBrightness: platformBrightness,
      ),
      fontFamily: fontFamily ?? base.fontFamily,
      fontSize: fontSize ?? base.fontSize,
      lineHeight: lineHeight ?? base.lineHeight,
      horizontalMargin: horizontalMargin ?? base.horizontalMargin,
      flowMode: flowMode ?? base.flowMode,
      textAlign: textAlign ?? base.textAlign,
      overridePublisherStyles:
          overridePublisherStyles ?? base.overridePublisherStyles,
    );
  }

  /// Resolves effective PDF viewer settings.
  PdfSettings resolvePdf(
    GlobalReaderConfig global, {
    required Brightness platformBrightness,
  }) {
    final base = global.pdf;
    return base.copyWith(
      themeId: resolveEffectiveThemeId(
        global,
        platformBrightness: platformBrightness,
        isPdf: true,
      ),
      themeMode: pdfThemeMode ?? base.themeMode,
      layoutMode: pdfLayoutMode ?? base.layoutMode,
      autoCropMargins: pdfAutoCrop ?? base.autoCropMargins,
      reflowMode: pdfReflowMode ?? base.reflowMode,
    );
  }

  /// Resolves effective comic archive viewer settings.
  ComicSettings resolveComic(GlobalReaderConfig global) {
    final base = global.comic;
    return base.copyWith(
      readingMode: comicReadingMode ?? base.readingMode,
      nightDimming: comicNightDimming ?? base.nightDimming,
    );
  }

  /// Creates a copy. Pass explicit `null` for any field to clear that override.
  BookSettingsOverride copyWith({
    Object? themeId = _unset,
    Object? fontFamily = _unset,
    Object? fontSize = _unset,
    Object? lineHeight = _unset,
    Object? horizontalMargin = _unset,
    Object? flowMode = _unset,
    Object? textAlign = _unset,
    Object? overridePublisherStyles = _unset,
    Object? pdfThemeMode = _unset,
    Object? pdfLayoutMode = _unset,
    Object? pdfAutoCrop = _unset,
    Object? pdfReflowMode = _unset,
    Object? comicReadingMode = _unset,
    Object? comicNightDimming = _unset,
    Object? sleepTimerMinutes = _unset,
  }) {
    return BookSettingsOverride(
      themeId: identical(themeId, _unset) ? this.themeId : themeId as String?,
      fontFamily: identical(fontFamily, _unset)
          ? this.fontFamily
          : fontFamily as String?,
      fontSize:
          identical(fontSize, _unset) ? this.fontSize : fontSize as double?,
      lineHeight: identical(lineHeight, _unset)
          ? this.lineHeight
          : lineHeight as double?,
      horizontalMargin: identical(horizontalMargin, _unset)
          ? this.horizontalMargin
          : horizontalMargin as double?,
      flowMode: identical(flowMode, _unset)
          ? this.flowMode
          : flowMode as ScrollFlowMode?,
      textAlign:
          identical(textAlign, _unset) ? this.textAlign : textAlign as String?,
      overridePublisherStyles: identical(overridePublisherStyles, _unset)
          ? this.overridePublisherStyles
          : overridePublisherStyles as bool?,
      pdfThemeMode: identical(pdfThemeMode, _unset)
          ? this.pdfThemeMode
          : pdfThemeMode as PdfThemeMode?,
      pdfLayoutMode: identical(pdfLayoutMode, _unset)
          ? this.pdfLayoutMode
          : pdfLayoutMode as PdfLayoutMode?,
      pdfAutoCrop: identical(pdfAutoCrop, _unset)
          ? this.pdfAutoCrop
          : pdfAutoCrop as bool?,
      pdfReflowMode: identical(pdfReflowMode, _unset)
          ? this.pdfReflowMode
          : pdfReflowMode as bool?,
      comicReadingMode: identical(comicReadingMode, _unset)
          ? this.comicReadingMode
          : comicReadingMode as ComicReadingMode?,
      comicNightDimming: identical(comicNightDimming, _unset)
          ? this.comicNightDimming
          : comicNightDimming as double?,
      sleepTimerMinutes: identical(sleepTimerMinutes, _unset)
          ? this.sleepTimerMinutes
          : sleepTimerMinutes as int?,
    );
  }

  Map<String, dynamic> toJson() => {
        if (themeId != null) 'themeId': themeId,
        if (fontFamily != null) 'fontFamily': fontFamily,
        if (fontSize != null) 'fontSize': fontSize,
        if (lineHeight != null) 'lineHeight': lineHeight,
        if (horizontalMargin != null) 'horizontalMargin': horizontalMargin,
        if (flowMode != null) 'flowMode': flowMode!.name,
        if (textAlign != null) 'textAlign': textAlign,
        if (overridePublisherStyles != null)
          'overridePublisherStyles': overridePublisherStyles,
        if (pdfThemeMode != null) 'pdfThemeMode': pdfThemeMode!.name,
        if (pdfLayoutMode != null) 'pdfLayoutMode': pdfLayoutMode!.name,
        if (pdfAutoCrop != null) 'pdfAutoCrop': pdfAutoCrop,
        if (pdfReflowMode != null) 'pdfReflowMode': pdfReflowMode,
        if (comicReadingMode != null)
          'comicReadingMode': comicReadingMode!.name,
        if (comicNightDimming != null) 'comicNightDimming': comicNightDimming,
        if (sleepTimerMinutes != null) 'sleepTimerMinutes': sleepTimerMinutes,
      };

  factory BookSettingsOverride.fromJson(Map<String, dynamic> json) {
    final align = _asNullableString(json['textAlign']);
    return BookSettingsOverride(
      themeId: _asNullableString(json['themeId']),
      fontFamily: _asNullableString(json['fontFamily']),
      fontSize: _asNullableDouble(json['fontSize']),
      lineHeight: _asNullableDouble(json['lineHeight']),
      horizontalMargin: _asNullableDouble(json['horizontalMargin']),
      flowMode: _nullableEnumByName(ScrollFlowMode.values, json['flowMode']),
      textAlign: align == 'left' || align == 'justify' ? align : null,
      overridePublisherStyles:
          _asNullableBool(json['overridePublisherStyles']),
      pdfThemeMode:
          _nullableEnumByName(PdfThemeMode.values, json['pdfThemeMode']),
      pdfLayoutMode:
          _nullableEnumByName(PdfLayoutMode.values, json['pdfLayoutMode']),
      pdfAutoCrop: _asNullableBool(json['pdfAutoCrop']),
      pdfReflowMode: _asNullableBool(json['pdfReflowMode']),
      comicReadingMode: _nullableEnumByName(
        ComicReadingMode.values,
        json['comicReadingMode'],
      ),
      comicNightDimming: _asNullableDouble(json['comicNightDimming']),
      sleepTimerMinutes: _asNullableInt(json['sleepTimerMinutes']),
    );
  }

  @override
  List<Object?> get props => [
        themeId,
        fontFamily,
        fontSize,
        lineHeight,
        horizontalMargin,
        flowMode,
        textAlign,
        overridePublisherStyles,
        pdfThemeMode,
        pdfLayoutMode,
        pdfAutoCrop,
        pdfReflowMode,
        comicReadingMode,
        comicNightDimming,
        sleepTimerMinutes,
      ];
}
