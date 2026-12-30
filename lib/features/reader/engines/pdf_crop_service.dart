import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Normalized bounding rectangle (`0.0..1.0`) of non-white content on a PDF page.
class PdfContentRect extends Equatable {
  const PdfContentRect({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;

  /// Full uncropped page bounds.
  static const PdfContentRect full = PdfContentRect(
    left: 0.0,
    top: 0.0,
    right: 1.0,
    bottom: 1.0,
  );

  double get width => (right - left).clamp(0.0, 1.0);
  double get height => (bottom - top).clamp(0.0, 1.0);
  double get centerX => (left + right) * 0.5;
  double get centerY => (top + bottom) * 0.5;

  bool get isFullPage =>
      left <= 0.001 && top <= 0.001 && right >= 0.999 && bottom >= 0.999;

  @override
  List<Object?> get props => [left, top, right, bottom];
}

/// Scans an RGBA8888 pixel buffer and computes the tight normalized bounding box
/// of non-white content with [paddingFraction] safety margin on each edge.
///
/// Returns [PdfContentRect.full] when dimensions are invalid, the page is
/// completely blank, or the padded content already covers more than 95% of the
/// page area.
PdfContentRect computeContentBoundsFromRgba(
  Uint8List rgba,
  int width,
  int height, {
  int whiteThreshold = 242,
  double paddingFraction = 0.02,
}) {
  return _computeBounds(
    rgba,
    width,
    height,
    whiteThreshold: whiteThreshold,
    paddingFraction: paddingFraction,
  );
}

/// Variant of [computeContentBoundsFromRgba] for BGRA8888 buffers such as
/// `PdfImage.pixels` produced by `pdfrx`.
PdfContentRect computeContentBoundsFromBgra(
  Uint8List bgra,
  int width,
  int height, {
  int whiteThreshold = 242,
  double paddingFraction = 0.02,
}) {
  // White thresholding checks all three RGB channels identically and alpha is
  // at byte offset +3 in both RGBA8888 and BGRA8888.
  return _computeBounds(
    bgra,
    width,
    height,
    whiteThreshold: whiteThreshold,
    paddingFraction: paddingFraction,
  );
}

PdfContentRect _computeBounds(
  Uint8List pixels,
  int width,
  int height, {
  required int whiteThreshold,
  required double paddingFraction,
}) {
  if (width <= 0 || height <= 0 || pixels.length < width * height * 4) {
    return PdfContentRect.full;
  }

  var minX = width;
  var minY = height;
  var maxX = -1;
  var maxY = -1;

  for (var y = 0; y < height; y++) {
    final rowOffset = y * width * 4;
    for (var x = 0; x < width; x++) {
      final i = rowOffset + x * 4;
      final a = pixels[i + 3];
      if (a <= 16) continue;

      final c0 = pixels[i];
      final c1 = pixels[i + 1];
      final c2 = pixels[i + 2];
      if (c0 < whiteThreshold || c1 < whiteThreshold || c2 < whiteThreshold) {
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
  }

  if (maxX < minX || maxY < minY) {
    return PdfContentRect.full;
  }

  final left = ((minX / width) - paddingFraction).clamp(0.0, 1.0);
  final top = ((minY / height) - paddingFraction).clamp(0.0, 1.0);
  final right = (((maxX + 1) / width) + paddingFraction).clamp(0.0, 1.0);
  final bottom = (((maxY + 1) / height) + paddingFraction).clamp(0.0, 1.0);

  if (right <= left || bottom <= top) {
    return PdfContentRect.full;
  }

  final area = (right - left) * (bottom - top);
  if (area > 0.95) {
    return PdfContentRect.full;
  }

  return PdfContentRect(
    left: left,
    top: top,
    right: right,
    bottom: bottom,
  );
}
