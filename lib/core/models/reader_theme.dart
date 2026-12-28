import 'dart:ui';

import 'package:equatable/equatable.dart';

/// Color palette preset applied inside reflowable, text, and PDF readers.
class ReaderTheme extends Equatable {
  const ReaderTheme({
    required this.id,
    required this.name,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.accentColor,
    required this.isDark,
    this.imageDimming = 0.0,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color accentColor;
  final bool isDark;

  /// Opacity reduction applied to embedded images in dark themes (`0.0..0.5`).
  final double imageDimming;
  final bool isCustom;

  static const ReaderTheme paperLight = ReaderTheme(
    id: 'paper_light',
    name: 'Paper Light',
    backgroundColor: Color(0xFFFAF8F5),
    foregroundColor: Color(0xFF1D1B18),
    accentColor: Color(0xFF2B6CB0),
    isDark: false,
  );

  static const ReaderTheme warmSepia = ReaderTheme(
    id: 'warm_sepia',
    name: 'Warm Sepia',
    backgroundColor: Color(0xFFF4ECD8),
    foregroundColor: Color(0xFF3B2F24),
    accentColor: Color(0xFF9C5221),
    isDark: false,
  );

  static const ReaderTheme parchment = ReaderTheme(
    id: 'parchment',
    name: 'Parchment',
    backgroundColor: Color(0xFFEFE7D6),
    foregroundColor: Color(0xFF2E2A24),
    accentColor: Color(0xFF6B5B3E),
    isDark: false,
  );

  static const ReaderTheme slateDark = ReaderTheme(
    id: 'slate_dark',
    name: 'Slate Dark',
    backgroundColor: Color(0xFF17191E),
    foregroundColor: Color(0xFFD8DCE3),
    accentColor: Color(0xFF68A8E8),
    isDark: true,
    imageDimming: 0.12,
  );

  static const ReaderTheme oledBlack = ReaderTheme(
    id: 'oled_black',
    name: 'OLED Black',
    backgroundColor: Color(0xFF000000),
    foregroundColor: Color(0xFFD6D4CF),
    accentColor: Color(0xFF68A8E8),
    isDark: true,
    imageDimming: 0.2,
  );

  static const ReaderTheme solarizedLight = ReaderTheme(
    id: 'solarized_light',
    name: 'Solarized Light',
    backgroundColor: Color(0xFFFDF6E3),
    foregroundColor: Color(0xFF586E75),
    accentColor: Color(0xFF268BD2),
    isDark: false,
  );

  static const ReaderTheme solarizedDark = ReaderTheme(
    id: 'solarized_dark',
    name: 'Solarized Dark',
    backgroundColor: Color(0xFF002B36),
    foregroundColor: Color(0xFF93A1A1),
    accentColor: Color(0xFF2AA198),
    isDark: true,
    imageDimming: 0.15,
  );

  /// Built-in reader themes available out of the box.
  static const List<ReaderTheme> builtIns = [
    paperLight,
    warmSepia,
    parchment,
    slateDark,
    oledBlack,
    solarizedLight,
    solarizedDark,
  ];

  /// Resolves a theme by [id] across [customThemes] and [builtIns].
  /// Falls back to [paperLight] when no matching theme exists.
  static ReaderTheme resolveById(String id, List<ReaderTheme> customThemes) {
    for (final theme in customThemes) {
      if (theme.id == id) return theme;
    }
    for (final theme in builtIns) {
      if (theme.id == id) return theme;
    }
    return paperLight;
  }

  /// Formats [color] strictly as a 6-digit uppercase `#RRGGBB` string.
  static String hexFromColor(Color color) {
    final r = (color.r * 255.0).round().clamp(0, 255);
    final g = (color.g * 255.0).round().clamp(0, 255);
    final b = (color.b * 255.0).round().clamp(0, 255);
    final rgb = (r << 16) | (g << 8) | b;
    return '#${rgb.toRadixString(16).toUpperCase().padLeft(6, '0')}';
  }

  /// Safely parses a `#RRGGBB` or `#AARRGGBB` hex string without integer overflow.
  static Color colorFromHex(String hex, {required Color fallback}) {
    var cleaned = hex.trim();
    if (cleaned.startsWith('#')) {
      cleaned = cleaned.substring(1);
    } else if (cleaned.startsWith('0x') || cleaned.startsWith('0X')) {
      cleaned = cleaned.substring(2);
    }

    if (cleaned.length == 6) {
      cleaned = 'FF$cleaned';
    } else if (cleaned.length != 8) {
      return fallback;
    }

    final parsed = int.tryParse(cleaned, radix: 16);
    if (parsed == null) return fallback;
    return Color(parsed & 0xFFFFFFFF);
  }

  ReaderTheme copyWith({
    String? id,
    String? name,
    Color? backgroundColor,
    Color? foregroundColor,
    Color? accentColor,
    bool? isDark,
    double? imageDimming,
    bool? isCustom,
  }) {
    return ReaderTheme(
      id: id ?? this.id,
      name: name ?? this.name,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      foregroundColor: foregroundColor ?? this.foregroundColor,
      accentColor: accentColor ?? this.accentColor,
      isDark: isDark ?? this.isDark,
      imageDimming: (imageDimming ?? this.imageDimming).clamp(0.0, 0.5),
      isCustom: isCustom ?? this.isCustom,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'backgroundColor': hexFromColor(backgroundColor),
        'foregroundColor': hexFromColor(foregroundColor),
        'accentColor': hexFromColor(accentColor),
        'isDark': isDark,
        'imageDimming': imageDimming.clamp(0.0, 0.5),
        'isCustom': isCustom,
      };

  factory ReaderTheme.fromJson(Map<String, dynamic> json) {
    final bgRaw = json['backgroundColor'];
    final fgRaw = json['foregroundColor'];
    final accentRaw = json['accentColor'];
    final isDark = json['isDark'] is bool ? json['isDark'] as bool : false;
    final dimmingRaw = json['imageDimming'];
    final dimming =
        dimmingRaw is num ? dimmingRaw.toDouble().clamp(0.0, 0.5) : 0.0;

    return ReaderTheme(
      id: json['id'] is String && (json['id'] as String).isNotEmpty
          ? json['id'] as String
          : 'custom_theme',
      name: json['name'] is String && (json['name'] as String).isNotEmpty
          ? json['name'] as String
          : 'Custom Theme',
      backgroundColor: bgRaw is String
          ? colorFromHex(
              bgRaw,
              fallback: isDark
                  ? slateDark.backgroundColor
                  : paperLight.backgroundColor,
            )
          : (isDark ? slateDark.backgroundColor : paperLight.backgroundColor),
      foregroundColor: fgRaw is String
          ? colorFromHex(
              fgRaw,
              fallback: isDark
                  ? slateDark.foregroundColor
                  : paperLight.foregroundColor,
            )
          : (isDark ? slateDark.foregroundColor : paperLight.foregroundColor),
      accentColor: accentRaw is String
          ? colorFromHex(
              accentRaw,
              fallback:
                  isDark ? slateDark.accentColor : paperLight.accentColor,
            )
          : (isDark ? slateDark.accentColor : paperLight.accentColor),
      isDark: isDark,
      imageDimming: dimming,
      isCustom: json['isCustom'] is bool ? json['isCustom'] as bool : true,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        backgroundColor,
        foregroundColor,
        accentColor,
        isDark,
        imageDimming,
        isCustom,
      ];
}
