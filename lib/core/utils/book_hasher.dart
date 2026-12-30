import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Byte window sampled from both the head and tail of a book file when hashing.
const int kPartialHashWindowBytes = 65536;

/// Computes a stable, content-addressed book ID from file size plus its
/// leading and trailing byte windows using SHA-256 over
/// `uint64_le(fileSize) || headBytes || tailBytes`.
String computeBookId({
  required int fileSize,
  required Uint8List headBytes,
  required Uint8List tailBytes,
}) {
  final sizeBytes = Uint8List(8);
  var remaining = fileSize < 0 ? 0 : fileSize;
  for (var i = 0; i < 8; i++) {
    sizeBytes[i] = remaining & 0xFF;
    remaining = remaining ~/ 256;
  }

  final builder = BytesBuilder(copy: false)
    ..add(sizeBytes)
    ..add(headBytes)
    ..add(tailBytes);

  final digest = sha256.convert(builder.takeBytes());
  return 'b_${digest.toString().substring(0, 24)}';
}

/// Compares two strings using natural numeric ordering so that
/// `'page2.jpg'` sorts before `'page10.jpg'`.
int naturalCompare(String a, String b) {
  var ia = 0;
  var ib = 0;
  final lenA = a.length;
  final lenB = b.length;

  while (ia < lenA && ib < lenB) {
    final ca = a.codeUnitAt(ia);
    final cb = b.codeUnitAt(ib);
    final aIsDigit = ca >= 48 && ca <= 57;
    final bIsDigit = cb >= 48 && cb <= 57;

    if (aIsDigit && bIsDigit) {
      final startA = ia;
      final startB = ib;
      while (ia < lenA && a.codeUnitAt(ia) >= 48 && a.codeUnitAt(ia) <= 57) {
        ia++;
      }
      while (ib < lenB && b.codeUnitAt(ib) >= 48 && b.codeUnitAt(ib) <= 57) {
        ib++;
      }

      // Skip leading zeros for numeric magnitude comparison.
      var nzA = startA;
      while (nzA < ia && a.codeUnitAt(nzA) == 48) {
        nzA++;
      }
      var nzB = startB;
      while (nzB < ib && b.codeUnitAt(nzB) == 48) {
        nzB++;
      }

      final sigLenA = ia - nzA;
      final sigLenB = ib - nzB;
      if (sigLenA != sigLenB) {
        return sigLenA.compareTo(sigLenB);
      }

      for (var k = 0; k < sigLenA; k++) {
        final diff = a.codeUnitAt(nzA + k) - b.codeUnitAt(nzB + k);
        if (diff != 0) return diff;
      }

      // Same numeric value: shorter raw digit run comes first ('1' < '01').
      final rawLenA = ia - startA;
      final rawLenB = ib - startB;
      if (rawLenA != rawLenB) {
        return rawLenA.compareTo(rawLenB);
      }
      continue;
    }

    final lowerA = a.substring(ia, ia + 1).toLowerCase();
    final lowerB = b.substring(ib, ib + 1).toLowerCase();
    final lowerDiff = lowerA.compareTo(lowerB);
    if (lowerDiff != 0) return lowerDiff;

    if (ca != cb) {
      return ca.compareTo(cb);
    }

    ia++;
    ib++;
  }

  return lenA.compareTo(lenB);
}

/// Decodes raw text bytes as UTF-8 (stripping a leading BOM if present),
/// falling back to Latin-1 if the input contains invalid UTF-8 sequences.
String decodeTextBytes(Uint8List bytes) {
  final slice = bytes.length >= 3 &&
          bytes[0] == 0xEF &&
          bytes[1] == 0xBB &&
          bytes[2] == 0xBF
      ? Uint8List.sublistView(bytes, 3)
      : bytes;

  try {
    return utf8.decode(slice);
  } on FormatException {
    return latin1.decode(slice);
  }
}
