import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reader_theme.dart';
import 'package:readme/features/reader/engines/pdf_crop_service.dart';
import 'package:readme/features/reader/engines/pdf_reflow_service.dart';
import 'package:readme/features/reader/engines/pdf_theme_filter.dart';

/// Applies a 4x5 Flutter [ColorFilter.matrix] to an opaque RGB pixel.
({int r, int g, int b}) applyMatrix(
  List<double> m,
  int r,
  int g,
  int b, {
  int a = 255,
}) {
  assert(m.length == 20, 'Color matrix must have exactly 20 elements');
  final outR = (m[0] * r + m[1] * g + m[2] * b + m[3] * a + m[4])
      .round()
      .clamp(0, 255);
  final outG = (m[5] * r + m[6] * g + m[7] * b + m[8] * a + m[9])
      .round()
      .clamp(0, 255);
  final outB = (m[10] * r + m[11] * g + m[12] * b + m[13] * a + m[14])
      .round()
      .clamp(0, 255);
  return (r: outR, g: outG, b: outB);
}

int _chan(double normalized) => (normalized * 255.0).round().clamp(0, 255);

void expectRgbClose(
  ({int r, int g, int b}) actual,
  Color expected, {
  int tolerance = 1,
  String? reason,
}) {
  expect(
    actual.r,
    closeTo(_chan(expected.r), tolerance),
    reason: '${reason ?? ''} (red channel)',
  );
  expect(
    actual.g,
    closeTo(_chan(expected.g), tolerance),
    reason: '${reason ?? ''} (green channel)',
  );
  expect(
    actual.b,
    closeTo(_chan(expected.b), tolerance),
    reason: '${reason ?? ''} (blue channel)',
  );
}

Uint8List _solidRgba(
  int width,
  int height, {
  int r = 255,
  int g = 255,
  int b = 255,
  int a = 255,
}) {
  final bytes = Uint8List(width * height * 4);
  for (var i = 0; i < bytes.length; i += 4) {
    bytes[i] = r;
    bytes[i + 1] = g;
    bytes[i + 2] = b;
    bytes[i + 3] = a;
  }
  return bytes;
}

void main() {
  const customTheme = ReaderTheme(
    id: 'custom_forest',
    name: 'Custom Forest',
    backgroundColor: Color(0xFF10241A),
    foregroundColor: Color(0xFFE6D5B8),
    accentColor: Color(0xFF4FB286),
    isDark: true,
    isCustom: true,
  );

  group('buildPdfColorMatrix', () {
    test('original mode returns null', () {
      for (final theme in [...ReaderTheme.builtIns, customTheme]) {
        expect(
          buildPdfColorMatrix(theme: theme, mode: PdfThemeMode.original),
          isNull,
        );
      }
    });

    test('smartTint maps white->bg and black->fg within +-1 across themes', () {
      final themes = <ReaderTheme>[
        ReaderTheme.oledBlack,
        ReaderTheme.slateDark,
        ReaderTheme.warmSepia,
        ReaderTheme.solarizedDark,
        customTheme,
      ];

      for (final theme in themes) {
        final matrix = buildPdfColorMatrix(
          theme: theme,
          mode: PdfThemeMode.smartTint,
        );
        expect(matrix, isNotNull, reason: 'theme=${theme.id}');
        expect(matrix!.length, 20, reason: 'theme=${theme.id}');

        final mappedWhite = applyMatrix(matrix, 255, 255, 255);
        final mappedBlack = applyMatrix(matrix, 0, 0, 0);

        expectRgbClose(
          mappedWhite,
          theme.backgroundColor,
          tolerance: 1,
          reason: '${theme.id} white paper -> background',
        );
        expectRgbClose(
          mappedBlack,
          theme.foregroundColor,
          tolerance: 1,
          reason: '${theme.id} black ink -> foreground',
        );
      }
    });

    test(
      'duotoneScan maps white->bg, black->fg, and colors to luminance duotone',
      () {
        const themes = [
          ReaderTheme.oledBlack,
          ReaderTheme.warmSepia,
          ReaderTheme.solarizedDark,
          customTheme,
        ];
        const samplePixels = [
          (255, 0, 0),
          (0, 255, 0),
          (0, 0, 255),
          (200, 120, 40),
          (60, 180, 220),
        ];

        for (final theme in themes) {
          final matrix = buildPdfColorMatrix(
            theme: theme,
            mode: PdfThemeMode.duotoneScan,
          );
          expect(matrix, isNotNull);
          expect(matrix!.length, 20);

          expectRgbClose(
            applyMatrix(matrix, 255, 255, 255),
            theme.backgroundColor,
            tolerance: 1,
            reason: '${theme.id} duotone white -> bg',
          );
          expectRgbClose(
            applyMatrix(matrix, 0, 0, 0),
            theme.foregroundColor,
            tolerance: 1,
            reason: '${theme.id} duotone black -> fg',
          );

          final bgR = theme.backgroundColor.r * 255.0;
          final bgG = theme.backgroundColor.g * 255.0;
          final bgB = theme.backgroundColor.b * 255.0;
          final fgR = theme.foregroundColor.r * 255.0;
          final fgG = theme.foregroundColor.g * 255.0;
          final fgB = theme.foregroundColor.b * 255.0;

          for (final (r, g, b) in samplePixels) {
            final actual = applyMatrix(matrix, r, g, b);
            final lum = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255.0;
            final expR = (fgR + lum * (bgR - fgR)).round().clamp(0, 255);
            final expG = (fgG + lum * (bgG - fgG)).round().clamp(0, 255);
            final expB = (fgB + lum * (bgB - fgB)).round().clamp(0, 255);

            expect(
              actual.r,
              closeTo(expR, 1),
              reason: '${theme.id} pixel=($r,$g,$b) red',
            );
            expect(
              actual.g,
              closeTo(expG, 1),
              reason: '${theme.id} pixel=($r,$g,$b) green',
            );
            expect(
              actual.b,
              closeTo(expB, 1),
              reason: '${theme.id} pixel=($r,$g,$b) blue',
            );
          }
        }
      },
    );

    test(
      'highContrastInvert returns 20-element matrix with strong separation',
      () {
        final themes = [
          ReaderTheme.oledBlack,
          ReaderTheme.slateDark,
          ReaderTheme.warmSepia,
          customTheme,
        ];

        for (final theme in themes) {
          final matrix = buildPdfColorMatrix(
            theme: theme,
            mode: PdfThemeMode.highContrastInvert,
          );
          expect(matrix, isNotNull);
          expect(matrix!.length, 20);
          for (final value in matrix) {
            expect(value.isFinite, isTrue);
          }

          final mappedWhite = applyMatrix(matrix, 255, 255, 255);
          final mappedBlack = applyMatrix(matrix, 0, 0, 0);

          final lumaWhite =
              0.2126 * mappedWhite.r + 0.7152 * mappedWhite.g + 0.0722 * mappedWhite.b;
          final lumaBlack =
              0.2126 * mappedBlack.r + 0.7152 * mappedBlack.g + 0.0722 * mappedBlack.b;
          final separation = (lumaWhite - lumaBlack).abs();

          expect(
            separation,
            greaterThan(150),
            reason: '${theme.id} should maintain high contrast separation',
          );

          if (theme.isDark) {
            expect(
              lumaBlack,
              greaterThan(lumaWhite),
              reason: '${theme.id} dark theme should invert ink brighter than paper',
            );
          } else {
            expect(
              lumaWhite,
              greaterThan(lumaBlack),
              reason: '${theme.id} light theme keeps paper brighter than ink',
            );
          }
        }
      },
    );
  });

  group('reflowRawPageText', () {
    test('returns empty list for blank input', () {
      expect(reflowRawPageText(''), isEmpty);
      expect(reflowRawPageText('   \n\r\n\t  '), isEmpty);
    });

    test(
      'rejoins hyphenated breaks, merges wrapped lines, preserves breaks & headings',
      () {
        const raw = 'Chapter 1: Loomings\r\n'
            '\r\n'
            'It was an unexpectedly calm afternoon across the harbor and extra-\r\n'
            'ordinary clouds drifted quietly past the lighthouse until\r\n'
            'evening finally arrived.\r\n'
            '\r\n'
            'INTRODUCTION\n'
            '\n'
            'The crew gathered quietly near the lantern while the rain began to fall\n'
            'outside the cabin and listened closely to the captain.\n'
            '\n'
            '- First item\n'
            '- Second item\n';

        final paragraphs = reflowRawPageText(raw);

        expect(paragraphs, [
          'Chapter 1: Loomings',
          'It was an unexpectedly calm afternoon across the harbor and extraordinary clouds drifted quietly past the lighthouse until evening finally arrived.',
          'INTRODUCTION',
          'The crew gathered quietly near the lantern while the rain began to fall outside the cabin and listened closely to the captain.',
          '- First item',
          '- Second item',
        ]);
      },
    );

    test('handles hyphen join followed by another wrapped line', () {
      const raw =
          'The sailors set out early this morning on a truly remark-\n'
          'able journey across the open sea\n'
          'continues forward.';
      expect(reflowRawPageText(raw), [
        'The sailors set out early this morning on a truly remarkable journey across the open sea continues forward.',
      ]);
    });
  });

  group('computeContentBoundsFromRgba', () {
    test('returns tight padded bounds for centered dark ink box', () {
      const width = 100;
      const height = 100;
      final rgba = _solidRgba(width, height, r: 255, g: 255, b: 255, a: 255);

      for (var y = 30; y < 70; y++) {
        for (var x = 20; x < 80; x++) {
          final i = (y * width + x) * 4;
          rgba[i] = 16;
          rgba[i + 1] = 16;
          rgba[i + 2] = 16;
          rgba[i + 3] = 255;
        }
      }

      final bounds = computeContentBoundsFromRgba(rgba, width, height);

      expect(bounds.isFullPage, isFalse);
      expect(bounds.left, lessThanOrEqualTo(0.2));
      expect(bounds.right, greaterThanOrEqualTo(0.8));
      expect(bounds.top, lessThanOrEqualTo(0.3));
      expect(bounds.bottom, greaterThanOrEqualTo(0.7));

      // Default paddingFraction is 0.02 around [0.2..0.8, 0.3..0.7].
      expect(bounds.left, closeTo(0.18, 0.001));
      expect(bounds.right, closeTo(0.82, 0.001));
      expect(bounds.top, closeTo(0.28, 0.001));
      expect(bounds.bottom, closeTo(0.72, 0.001));
    });

    test('returns full page bounds for all-white blank page', () {
      final white = _solidRgba(100, 100, r: 255, g: 255, b: 255, a: 255);
      final bounds = computeContentBoundsFromRgba(white, 100, 100);

      expect(bounds, PdfContentRect.full);
      expect(bounds.left, 0.0);
      expect(bounds.top, 0.0);
      expect(bounds.right, 1.0);
      expect(bounds.bottom, 1.0);
      expect(bounds.isFullPage, isTrue);
    });

    test('returns full page bounds for invalid dimensions or truncated buffer', () {
      expect(
        computeContentBoundsFromRgba(Uint8List(0), 100, 100),
        PdfContentRect.full,
      );
      expect(
        computeContentBoundsFromRgba(Uint8List(16), 0, 2),
        PdfContentRect.full,
      );
    });
  });

  group('ReaderTheme hex serialization', () {
    test('6-digit #RRGGBB and 8-digit #FFRRGGBB roundtrip without overflow', () {
      const colors = [
        Color(0xFF000000),
        Color(0xFFFFFFFF),
        Color(0xFF2B6CB0),
        Color(0xFF10241A),
        Color(0xFFE6D5B8),
        Color(0xFF9C5221),
      ];

      for (final color in colors) {
        final hex6 = ReaderTheme.hexFromColor(color);
        expect(hex6.length, 7, reason: 'Expected #RRGGBB, got $hex6');
        expect(hex6, matches(RegExp(r'^#[0-9A-F]{6}$')));

        final parsed6 = ReaderTheme.colorFromHex(
          hex6,
          fallback: const Color(0xFF123456),
        );
        expect(parsed6.toARGB32(), color.toARGB32());

        final hex8 = '#FF${hex6.substring(1)}';
        expect(hex8.length, 9);
        final parsed8 = ReaderTheme.colorFromHex(
          hex8,
          fallback: const Color(0xFF123456),
        );
        expect(parsed8.toARGB32(), color.toARGB32());
      }
    });

    test('handles 0x prefix, lowercase, and falls back on malformed hex', () {
      const fallback = Color(0xFFABCDEF);
      expect(
        ReaderTheme.colorFromHex('0xFF2b6cb0', fallback: fallback).toARGB32(),
        const Color(0xFF2B6CB0).toARGB32(),
      );
      expect(
        ReaderTheme.colorFromHex('#f4ecd8', fallback: fallback).toARGB32(),
        const Color(0xFFF4ECD8).toARGB32(),
      );
      expect(
        ReaderTheme.colorFromHex('#FFFFFFFFFF', fallback: fallback).toARGB32(),
        fallback.toARGB32(),
      );
      expect(
        ReaderTheme.colorFromHex('#ZZZZZZ', fallback: fallback).toARGB32(),
        fallback.toARGB32(),
      );
      expect(
        ReaderTheme.colorFromHex('#1234', fallback: fallback).toARGB32(),
        fallback.toARGB32(),
      );
    });

    test('ReaderTheme JSON roundtrip keeps strict 6-digit hex strings', () {
      final json = customTheme.toJson();
      expect(json['backgroundColor'], '#10241A');
      expect(json['foregroundColor'], '#E6D5B8');
      expect(json['accentColor'], '#4FB286');

      final restored = ReaderTheme.fromJson(json);
      expect(restored, customTheme);
    });
  });

  group('BookSettingsOverride sparse inheritance & resolution', () {
    final global = GlobalReaderConfig(
      autoMatchSystemTheme: true,
      dayThemeId: 'warm_sepia',
      nightThemeId: 'oled_black',
      reflowable: const ReflowableSettings(
        themeId: 'parchment',
        fontFamily: 'Literata',
        fontSize: 19.0,
      ),
      pdf: const PdfSettings(
        themeId: 'paper_light',
        themeMode: PdfThemeMode.smartTint,
      ),
      updatedAt: DateTime.utc(2026, 12, 18),
    );

    test('autoMatchSystemTheme picks day/night theme when no override is set', () {
      const sparse = BookSettingsOverride();
      expect(sparse.hasOverrides, isFalse);

      expect(
        sparse.resolveEffectiveThemeId(
          global,
          platformBrightness: Brightness.light,
        ),
        'warm_sepia',
      );
      expect(
        sparse.resolveEffectiveThemeId(
          global,
          platformBrightness: Brightness.dark,
        ),
        'oled_black',
      );
      expect(
        sparse
            .resolvePdf(global, platformBrightness: Brightness.dark)
            .themeId,
        'oled_black',
      );
      expect(
        sparse
            .resolveReflowable(global, platformBrightness: Brightness.light)
            .themeId,
        'warm_sepia',
      );
    });

    test('per-book themeId override takes precedence over global day/night', () {
      const bookOverride = BookSettingsOverride(
        themeId: 'solarized_dark',
        fontSize: 22.0,
        pdfThemeMode: PdfThemeMode.duotoneScan,
      );
      expect(bookOverride.hasOverrides, isTrue);

      for (final brightness in Brightness.values) {
        expect(
          bookOverride.resolveEffectiveThemeId(
            global,
            platformBrightness: brightness,
          ),
          'solarized_dark',
        );
        expect(
          bookOverride
              .resolvePdf(global, platformBrightness: brightness)
              .themeId,
          'solarized_dark',
        );
      }

      final resolvedReflow = bookOverride.resolveReflowable(
        global,
        platformBrightness: Brightness.light,
      );
      expect(resolvedReflow.themeId, 'solarized_dark');
      expect(resolvedReflow.fontSize, 22.0);
      expect(resolvedReflow.fontFamily, 'Literata');

      final resolvedPdf = bookOverride.resolvePdf(
        global,
        platformBrightness: Brightness.light,
      );
      expect(resolvedPdf.themeMode, PdfThemeMode.duotoneScan);
    });

    test('clearing overrides restores sparse inheritance', () {
      const custom = BookSettingsOverride(
        themeId: 'solarized_dark',
        fontSize: 24.0,
      );
      expect(custom.hasOverrides, isTrue);

      final clearedFields = custom.copyWith(themeId: null, fontSize: null);
      expect(clearedFields.hasOverrides, isFalse);
      expect(clearedFields.toJson(), isEmpty);

      const reset = BookSettingsOverride();
      expect(reset.hasOverrides, isFalse);
      expect(
        reset.resolveEffectiveThemeId(
          global,
          platformBrightness: Brightness.light,
        ),
        'warm_sepia',
      );
      expect(
        reset.resolveEffectiveThemeId(
          global,
          platformBrightness: Brightness.dark,
        ),
        'oled_black',
      );
    });

    test('sparse JSON roundtrip only serializes overridden fields', () {
      const sparse = BookSettingsOverride(
        themeId: 'slate_dark',
        pdfAutoCrop: true,
      );
      final json = sparse.toJson();
      expect(json.keys.toSet(), {'themeId', 'pdfAutoCrop'});
      expect(BookSettingsOverride.fromJson(json), sparse);
    });
  });
}
