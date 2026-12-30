import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reader_theme.dart';

/// Builds a 4x5 Flutter color matrix mapping PDF page pixels into [theme]
/// according to [mode].
///
/// Returns `null` for [PdfThemeMode.original] so callers can omit filtering.
List<double>? buildPdfColorMatrix({
  required ReaderTheme theme,
  required PdfThemeMode mode,
}) {
  if (mode == PdfThemeMode.original) return null;

  final bgR = theme.backgroundColor.r * 255.0;
  final bgG = theme.backgroundColor.g * 255.0;
  final bgB = theme.backgroundColor.b * 255.0;

  final fgR = theme.foregroundColor.r * 255.0;
  final fgG = theme.foregroundColor.g * 255.0;
  final fgB = theme.foregroundColor.b * 255.0;

  switch (mode) {
    case PdfThemeMode.original:
      return null;

    case PdfThemeMode.smartTint:
      // Linearly maps (0,0,0) -> (fgR,fgG,fgB) and (255,255,255) -> (bgR,bgG,bgB).
      final sR = (bgR - fgR) / 255.0;
      final sG = (bgG - fgG) / 255.0;
      final sB = (bgB - fgB) / 255.0;
      return <double>[
        sR, 0, 0, 0, fgR, //
        0, sG, 0, 0, fgG, //
        0, 0, sB, 0, fgB, //
        0, 0, 0, 1, 0, //
      ];

    case PdfThemeMode.duotoneScan:
      // Luminance-weighted duotone mapping ideal for scanned pages.
      final sR = (bgR - fgR) / 255.0;
      final sG = (bgG - fgG) / 255.0;
      final sB = (bgB - fgB) / 255.0;
      const lr = 0.2126;
      const lg = 0.7152;
      const lb = 0.0722;
      return <double>[
        lr * sR, lg * sR, lb * sR, 0, fgR, //
        lr * sG, lg * sG, lb * sG, 0, fgG, //
        lr * sB, lg * sB, lb * sB, 0, fgB, //
        0, 0, 0, 1, 0, //
      ];

    case PdfThemeMode.highContrastInvert:
      // Contrast-boosted theme mapping centered at mid-gray (127.5).
      const gain = 1.15;
      final sR = ((bgR - fgR) / 255.0) * gain;
      final sG = ((bgG - fgG) / 255.0) * gain;
      final sB = ((bgB - fgB) / 255.0) * gain;
      final oR = (fgR + bgR) * 0.5 - 127.5 * sR;
      final oG = (fgG + bgG) * 0.5 - 127.5 * sG;
      final oB = (fgB + bgB) * 0.5 - 127.5 * sB;
      return <double>[
        sR, 0, 0, 0, oR, //
        0, sG, 0, 0, oG, //
        0, 0, sB, 0, oB, //
        0, 0, 0, 1, 0, //
      ];
  }
}

/// Applies true theme recoloring (light, sepia, dark, OLED, custom RGB) to a
/// PDF viewer subtree.
///
/// Uses the custom GLSL shader (`assets/shaders/pdf_theme.frag`) via
/// [ui.ImageFilter.shader] when Impeller shader filters are supported, and
/// gracefully falls back to [ColorFiltered] with [buildPdfColorMatrix] on Skia,
/// desktop backends without Impeller, or in widget tests.
class PdfThemeFilteredWidget extends StatefulWidget {
  const PdfThemeFilteredWidget({
    super.key,
    required this.theme,
    required this.mode,
    required this.child,
  });

  final ReaderTheme theme;
  final PdfThemeMode mode;
  final Widget child;

  static const String _shaderAssetPath = 'assets/shaders/pdf_theme.frag';
  static Future<ui.FragmentProgram?>? _programFuture;

  static Future<ui.FragmentProgram?> _loadProgram() {
    return _programFuture ??= ui.FragmentProgram.fromAsset(_shaderAssetPath)
        .then<ui.FragmentProgram?>((program) => program)
        .catchError((Object _) => null);
  }

  @override
  State<PdfThemeFilteredWidget> createState() => _PdfThemeFilteredWidgetState();
}

class _PdfThemeFilteredWidgetState extends State<PdfThemeFilteredWidget> {
  ui.FragmentShader? _shader;
  bool _shaderLoadStarted = false;

  bool get _wantsShader =>
      ui.ImageFilter.isShaderFilterSupported &&
      (widget.mode == PdfThemeMode.smartTint ||
          widget.mode == PdfThemeMode.duotoneScan);

  @override
  void initState() {
    super.initState();
    _ensureShaderLoaded();
  }

  @override
  void didUpdateWidget(covariant PdfThemeFilteredWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_wantsShader && _shader == null && !_shaderLoadStarted) {
      _ensureShaderLoaded();
    }
  }

  @override
  void dispose() {
    _shader?.dispose();
    _shader = null;
    super.dispose();
  }

  void _ensureShaderLoaded() {
    if (!_wantsShader || _shaderLoadStarted) return;
    _shaderLoadStarted = true;
    unawaited(
      PdfThemeFilteredWidget._loadProgram().then((program) {
        if (!mounted || program == null) return;
        setState(() {
          _shader?.dispose();
          _shader = program.fragmentShader();
        });
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.mode == PdfThemeMode.original) {
      return widget.child;
    }

    final shader = _shader;
    if (_wantsShader && shader != null) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final fallbackSize = MediaQuery.maybeSizeOf(context);
          final width = constraints.hasBoundedWidth &&
                  constraints.maxWidth.isFinite &&
                  constraints.maxWidth > 0
              ? constraints.maxWidth
              : (fallbackSize?.width ?? 1.0);
          final height = constraints.hasBoundedHeight &&
                  constraints.maxHeight.isFinite &&
                  constraints.maxHeight > 0
              ? constraints.maxHeight
              : (fallbackSize?.height ?? 1.0);

          final bg = widget.theme.backgroundColor;
          final fg = widget.theme.foregroundColor;

          shader
            ..setFloat(0, width < 1.0 ? 1.0 : width)
            ..setFloat(1, height < 1.0 ? 1.0 : height)
            ..setFloat(2, bg.r)
            ..setFloat(3, bg.g)
            ..setFloat(4, bg.b)
            ..setFloat(5, fg.r)
            ..setFloat(6, fg.g)
            ..setFloat(7, fg.b)
            ..setFloat(8, widget.mode == PdfThemeMode.smartTint ? 1.0 : 0.0)
            ..setFloat(9, widget.theme.isDark ? 1.0 : 0.0);

          return ImageFiltered(
            imageFilter: ui.ImageFilter.shader(shader),
            child: widget.child,
          );
        },
      );
    }

    final matrix = buildPdfColorMatrix(
      theme: widget.theme,
      mode: widget.mode,
    );
    if (matrix == null) return widget.child;

    return ColorFiltered(
      colorFilter: ColorFilter.matrix(matrix),
      child: widget.child,
    );
  }
}
