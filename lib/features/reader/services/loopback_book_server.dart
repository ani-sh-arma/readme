import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:readme/features/reader/engines/reader_engine.dart';

/// Optional loader returning font file bytes stored in `<Vault>/.readme/fonts/`.
typedef CustomFontLoader = Future<Uint8List?> Function(String fontFileName);

class _ByteRange {
  const _ByteRange(this.start, this.end);

  final int start;
  final int end; // inclusive

  int get length => end - start + 1;
}

/// Ephemeral loopback HTTP server backing `foliate-js` inside a WebView.
///
/// Binds strictly to `127.0.0.1` on an OS-assigned port and gates every route
/// behind a random 32-character hex session token. Streams book bytes from a
/// [BookByteSource] with full HTTP `206 Partial Content` range support so large
/// EPUB/CBZ/MOBI files are never buffered wholly in RAM.
class LoopbackBookServer {
  LoopbackBookServer._({
    required this._server,
    required this._token,
    required this._byteSource,
    this._customFontLoader,
  }) {
    _server.listen(
      _handleRequest,
      onError: (_) {},
      cancelOnError: false,
    );
  }

  static const int _streamChunkSize = 256 * 1024;
  static const String _assetPrefix = 'assets/foliate-js/';

  final HttpServer _server;
  final String _token;
  final BookByteSource _byteSource;
  final CustomFontLoader? _customFontLoader;
  bool _closed = false;

  /// Binds a new loopback server serving [byteSource] and bundled `foliate-js`
  /// assets, optionally resolving custom fonts via [customFontLoader].
  static Future<LoopbackBookServer> start({
    required BookByteSource byteSource,
    CustomFontLoader? customFontLoader,
  }) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final token = _generateSessionToken();
    return LoopbackBookServer._(
      server: server,
      token: token,
      byteSource: byteSource,
      customFontLoader: customFontLoader,
    );
  }

  int get port => _server.port;

  String get _origin => 'http://127.0.0.1:${_server.port}';

  /// Base origin allowed for in-WebView navigation requests.
  Uri get baseUri => Uri.parse('$_origin/$_token/');

  /// Entry HTML host URL loaded by the reader WebView.
  Uri get readerHostUri => Uri.parse('$_origin/$_token/assets/reader_host.html');

  /// Range-capable URL serving [fileName] from the configured [BookByteSource].
  Uri bookUri(String fileName) =>
      Uri.parse('$_origin/$_token/book/${Uri.encodeComponent(fileName)}');

  /// URL serving a custom vault font file by [fontName].
  Uri fontUri(String fontName) =>
      Uri.parse('$_origin/$_token/fonts/${Uri.encodeComponent(fontName)}');

  /// Stops the server and releases its listening socket.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _server.close(force: true);
  }

  static String _generateSessionToken() {
    final random = Random.secure();
    final buffer = StringBuffer();
    for (var i = 0; i < 16; i++) {
      buffer.write(random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  void _setCorsHeaders(HttpResponse response) {
    response.headers.set('Access-Control-Allow-Origin', '*');
    response.headers.set('Access-Control-Allow-Methods', 'GET, HEAD, OPTIONS');
    response.headers.set(
      'Access-Control-Allow-Headers',
      'Range, Content-Type, Accept',
    );
    response.headers.set(
      'Access-Control-Expose-Headers',
      'Content-Range, Content-Length, Accept-Ranges',
    );
  }

  Future<void> _handleRequest(HttpRequest request) async {
    final response = request.response;
    try {
      _setCorsHeaders(response);

      if (request.method == 'OPTIONS') {
        response.statusCode = HttpStatus.noContent;
        await response.close();
        return;
      }

      if (request.method != 'GET' && request.method != 'HEAD') {
        response.statusCode = HttpStatus.methodNotAllowed;
        await response.close();
        return;
      }

      final segments = request.uri.pathSegments;
      if (segments.length < 2 || segments[0] != _token) {
        response.statusCode = HttpStatus.forbidden;
        await response.close();
        return;
      }

      final category = segments[1];
      final restSegments = segments.sublist(2);

      if (restSegments.any((s) => s.isEmpty || s == '.' || s == '..')) {
        response.statusCode = HttpStatus.badRequest;
        await response.close();
        return;
      }

      switch (category) {
        case 'assets':
          await _serveAsset(request, restSegments.join('/'));
        case 'book':
          await _serveBook(request);
        case 'fonts':
          final fontName =
              restSegments.isEmpty ? '' : Uri.decodeComponent(restSegments.join('/'));
          await _serveFont(request, fontName);
        default:
          response.statusCode = HttpStatus.notFound;
          await response.close();
      }
    } catch (_) {
      try {
        response.statusCode = HttpStatus.internalServerError;
        await response.close();
      } catch (_) {
        // Response may already be closed or disconnected.
      }
    }
  }

  Future<void> _serveAsset(HttpRequest request, String relativePath) async {
    final response = request.response;
    if (relativePath.isEmpty || relativePath.contains('\\')) {
      response.statusCode = HttpStatus.badRequest;
      await response.close();
      return;
    }

    final ByteData data;
    try {
      data = await rootBundle.load('$_assetPrefix$relativePath');
    } on FlutterError {
      response.statusCode = HttpStatus.notFound;
      await response.close();
      return;
    }

    final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    response.statusCode = HttpStatus.ok;
    response.headers.set('Content-Type', _contentTypeForPath(relativePath));
    response.headers.set('Content-Length', bytes.length);
    response.headers.set('Cache-Control', 'no-cache');

    if (request.method == 'GET') {
      response.add(bytes);
    }
    await response.close();
  }

  Future<void> _serveFont(HttpRequest request, String fontName) async {
    final response = request.response;
    final loader = _customFontLoader;
    if (loader == null ||
        fontName.isEmpty ||
        fontName.contains('/') ||
        fontName.contains('\\')) {
      response.statusCode = HttpStatus.notFound;
      await response.close();
      return;
    }

    final bytes = await loader(fontName);
    if (bytes == null) {
      response.statusCode = HttpStatus.notFound;
      await response.close();
      return;
    }

    response.statusCode = HttpStatus.ok;
    response.headers.set('Content-Type', _contentTypeForPath(fontName));
    response.headers.set('Content-Length', bytes.length);
    response.headers.set('Cache-Control', 'private, max-age=3600');

    if (request.method == 'GET') {
      response.add(bytes);
    }
    await response.close();
  }

  Future<void> _serveBook(HttpRequest request) async {
    final response = request.response;
    final total = _byteSource.totalLength;
    final contentType = _contentTypeForPath(_byteSource.fileName);

    response.headers.set('Accept-Ranges', 'bytes');
    response.headers.set('Content-Type', contentType);
    response.headers.set('Cache-Control', 'no-store');

    final rangeHeader = request.headers.value(HttpHeaders.rangeHeader);
    if (rangeHeader == null || rangeHeader.trim().isEmpty) {
      response.statusCode = HttpStatus.ok;
      response.headers.set('Content-Length', total);
      if (request.method == 'GET' && total > 0) {
        await _pipeRange(response, 0, total - 1);
      }
      await response.close();
      return;
    }

    final ranges = _parseByteRanges(rangeHeader, total);
    if (ranges == null || ranges.isEmpty) {
      response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
      response.headers.set('Content-Range', 'bytes */$total');
      await response.close();
      return;
    }

    if (ranges.length == 1) {
      final range = ranges.first;
      response.statusCode = HttpStatus.partialContent;
      response.headers.set(
        'Content-Range',
        'bytes ${range.start}-${range.end}/$total',
      );
      response.headers.set('Content-Length', range.length);
      if (request.method == 'GET') {
        await _pipeRange(response, range.start, range.end);
      }
      await response.close();
      return;
    }

    // Multiple byte ranges: RFC 9110 multipart/byteranges response.
    final boundary = 'readme_${_generateSessionToken().substring(0, 16)}';
    response.statusCode = HttpStatus.partialContent;
    response.headers.set(
      'Content-Type',
      'multipart/byteranges; boundary=$boundary',
    );

    if (request.method == 'GET') {
      for (final range in ranges) {
        final header = '--$boundary\r\n'
            'Content-Type: $contentType\r\n'
            'Content-Range: bytes ${range.start}-${range.end}/$total\r\n\r\n';
        response.add(header.codeUnits);
        await _pipeRange(response, range.start, range.end);
        response.add('\r\n'.codeUnits);
      }
      response.add('--$boundary--\r\n'.codeUnits);
    }
    await response.close();
  }

  Future<void> _pipeRange(HttpResponse response, int start, int end) async {
    var offset = start;
    while (offset <= end) {
      final remaining = end - offset + 1;
      final chunkLen =
          remaining < _streamChunkSize ? remaining : _streamChunkSize;
      final chunk = await _byteSource.readRange(offset, chunkLen);
      if (chunk.isEmpty) break;
      response.add(chunk);
      offset += chunk.length;
    }
  }

  /// Parses HTTP `Range: bytes=...` headers into inclusive, clamped ranges.
  /// Returns `null` if the header syntax is invalid or unsatisfiable.
  static List<_ByteRange>? _parseByteRanges(String header, int totalLength) {
    final trimmed = header.trim();
    if (!trimmed.toLowerCase().startsWith('bytes=') || totalLength <= 0) {
      return null;
    }

    final specs = trimmed.substring(6).split(',');
    final results = <_ByteRange>[];

    for (final rawSpec in specs) {
      final spec = rawSpec.trim();
      final dashIndex = spec.indexOf('-');
      if (dashIndex == -1) return null;

      final startPart = spec.substring(0, dashIndex).trim();
      final endPart = spec.substring(dashIndex + 1).trim();

      if (startPart.isEmpty && endPart.isEmpty) return null;

      if (startPart.isEmpty) {
        // Suffix byte-range-spec: bytes=-N
        final suffix = int.tryParse(endPart);
        if (suffix == null || suffix <= 0) return null;
        final start = suffix >= totalLength ? 0 : totalLength - suffix;
        results.add(_ByteRange(start, totalLength - 1));
      } else {
        final start = int.tryParse(startPart);
        if (start == null || start < 0 || start >= totalLength) return null;

        if (endPart.isEmpty) {
          // Open-ended byte-range-spec: bytes=start-
          results.add(_ByteRange(start, totalLength - 1));
        } else {
          final parsedEnd = int.tryParse(endPart);
          if (parsedEnd == null || parsedEnd < start) return null;
          final end = parsedEnd >= totalLength ? totalLength - 1 : parsedEnd;
          results.add(_ByteRange(start, end));
        }
      }
    }

    return results.isEmpty ? null : results;
  }

  static String _contentTypeForPath(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.html') || lower.endsWith('.htm')) {
      return 'text/html; charset=utf-8';
    }
    if (lower.endsWith('.js') || lower.endsWith('.mjs')) {
      return 'application/javascript; charset=utf-8';
    }
    if (lower.endsWith('.css')) {
      return 'text/css; charset=utf-8';
    }
    if (lower.endsWith('.json')) {
      return 'application/json; charset=utf-8';
    }
    if (lower.endsWith('.svg')) {
      return 'image/svg+xml';
    }
    if (lower.endsWith('.png')) {
      return 'image/png';
    }
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      return 'image/jpeg';
    }
    if (lower.endsWith('.webp')) {
      return 'image/webp';
    }
    if (lower.endsWith('.wasm')) {
      return 'application/wasm';
    }
    if (lower.endsWith('.woff2')) {
      return 'font/woff2';
    }
    if (lower.endsWith('.woff')) {
      return 'font/woff';
    }
    if (lower.endsWith('.ttf')) {
      return 'font/ttf';
    }
    if (lower.endsWith('.otf')) {
      return 'font/otf';
    }
    if (lower.endsWith('.epub')) {
      return 'application/epub+zip';
    }
    if (lower.endsWith('.cbz')) {
      return 'application/vnd.comicbook+zip';
    }
    if (lower.endsWith('.pdf')) {
      return 'application/pdf';
    }
    if (lower.endsWith('.fb2')) {
      return 'application/x-fictionbook+xml';
    }
    if (lower.endsWith('.fbz') || lower.endsWith('.fb2.zip')) {
      return 'application/x-zip-compressed-fb2';
    }
    if (lower.endsWith('.mobi') ||
        lower.endsWith('.azw3') ||
        lower.endsWith('.azw')) {
      return 'application/x-mobipocket-ebook';
    }
    return 'application/octet-stream';
  }
}
