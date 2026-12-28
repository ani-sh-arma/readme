import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/features/reader/cubit/reader_cubit.dart';
import 'package:readme/features/reader/cubit/reader_state.dart';
import 'package:readme/features/reader/engines/reader_engine.dart';

/// In-book search modal bottom sheet backed by [ReaderEngineHandle.search].
class ReaderSearchSheet extends StatefulWidget {
  const ReaderSearchSheet({
    super.key,
    required this.engineHandle,
  });

  final ReaderEngineHandle? engineHandle;

  /// Presents the search sheet bound to [cubit].
  static Future<void> show(
    BuildContext context, {
    required ReaderCubit cubit,
    required ReaderEngineHandle? engineHandle,
  }) {
    final brightness = MediaQuery.platformBrightnessOf(context);
    final activeTheme = cubit.state.resolveVisuals(brightness).theme;
    final sheetBg = Color.alphaBlend(
      activeTheme.foregroundColor
          .withValues(alpha: activeTheme.isDark ? 0.06 : 0.03),
      activeTheme.backgroundColor,
    );

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: true,
      backgroundColor: sheetBg,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: ReaderSearchSheet(engineHandle: engineHandle),
      ),
    );
  }

  @override
  State<ReaderSearchSheet> createState() => _ReaderSearchSheetState();
}

class _ReaderSearchSheetState extends State<ReaderSearchSheet> {
  final TextEditingController _queryController = TextEditingController();
  Timer? _debounce;

  List<SearchMatch> _matches = const [];
  String _activeQuery = '';
  bool _searching = false;
  bool _hasSearched = false;
  int _generation = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _queryController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      _generation++;
      setState(() {
        _matches = const [];
        _activeQuery = '';
        _searching = false;
        _hasSearched = false;
      });
      unawaited(widget.engineHandle?.clearSearch());
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 400), () {
      unawaited(_runSearch(trimmed));
    });
  }

  Future<void> _runSearch(String rawQuery) async {
    final query = rawQuery.trim();
    final handle = widget.engineHandle;
    if (query.isEmpty || handle == null) return;

    final requestId = ++_generation;
    setState(() {
      _searching = true;
      _activeQuery = query;
      _hasSearched = true;
    });

    try {
      final results = await handle.search(query);
      if (!mounted || requestId != _generation) return;
      setState(() {
        _matches = results;
        _searching = false;
      });
    } catch (_) {
      if (!mounted || requestId != _generation) return;
      setState(() {
        _matches = const [];
        _searching = false;
      });
    }
  }

  Widget _buildHighlightedExcerpt(
    String excerpt,
    String query,
    Color fg,
    Color accent,
  ) {
    final base = TextStyle(fontSize: 13.5, height: 1.4, color: fg);
    if (query.isEmpty) {
      return Text(
        excerpt,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: base,
      );
    }

    final lowerText = excerpt.toLowerCase();
    final lowerQuery = query.toLowerCase();
    final spans = <TextSpan>[];
    var cursor = 0;

    while (cursor < excerpt.length) {
      final idx = lowerText.indexOf(lowerQuery, cursor);
      if (idx < 0) {
        spans.add(TextSpan(text: excerpt.substring(cursor)));
        break;
      }
      if (idx > cursor) {
        spans.add(TextSpan(text: excerpt.substring(cursor, idx)));
      }
      spans.add(
        TextSpan(
          text: excerpt.substring(idx, idx + query.length),
          style: base.copyWith(
            backgroundColor: accent.withValues(alpha: 0.28),
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      cursor = idx + query.length;
    }

    return Text.rich(
      TextSpan(style: base, children: spans),
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
    );
  }

  @override
  Widget build(BuildContext context) {
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.80;

    return BlocBuilder<ReaderCubit, ReaderState>(
      builder: (context, state) {
        final theme = state.resolveVisuals(platformBrightness).theme;
        final fg = theme.foregroundColor;
        final muted = fg.withValues(alpha: 0.6);
        final border = fg.withValues(alpha: 0.14);

        return Padding(
          padding: EdgeInsets.only(bottom: viewInsetsBottom),
          child: SizedBox(
            height: maxHeight - (viewInsetsBottom * 0.35).clamp(0, maxHeight * 0.4),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: TextField(
                    controller: _queryController,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    style: TextStyle(color: fg, fontSize: 15),
                    cursorColor: theme.accentColor,
                    decoration: InputDecoration(
                      hintText: 'Search inside book…',
                      hintStyle: TextStyle(color: muted),
                      filled: true,
                      fillColor: fg.withValues(alpha: 0.06),
                      prefixIcon: Icon(Icons.search_rounded, color: muted),
                      suffixIcon: ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _queryController,
                        builder: (context, value, _) {
                          if (value.text.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return IconButton(
                            tooltip: 'Clear search',
                            icon: Icon(Icons.close_rounded, color: muted),
                            onPressed: () {
                              _queryController.clear();
                              _onQueryChanged('');
                            },
                          );
                        },
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: theme.accentColor,
                          width: 1.5,
                        ),
                      ),
                    ),
                    onChanged: _onQueryChanged,
                    onSubmitted: (value) {
                      _debounce?.cancel();
                      unawaited(_runSearch(value));
                    },
                  ),
                ),
                if (_hasSearched && !_searching)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        _matches.isEmpty
                            ? 'No results for "$_activeQuery"'
                            : '${_matches.length} ${_matches.length == 1 ? 'result' : 'results'}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: muted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                Divider(height: 1, color: border),
                Expanded(
                  child: _searching
                      ? Center(
                          child: SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: theme.accentColor,
                            ),
                          ),
                        )
                      : !_hasSearched
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  state.book?.format.isComic == true
                                      ? 'Full-text search is unavailable for image-based comics.'
                                      : 'Type a word or phrase to search this book.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 13.5, color: muted),
                                ),
                              ),
                            )
                          : _matches.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Text(
                                      'No matches found.',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: muted,
                                      ),
                                    ),
                                  ),
                                )
                              : ListView.separated(
                                  padding: EdgeInsets.only(
                                    bottom:
                                        MediaQuery.paddingOf(context).bottom +
                                            16,
                                  ),
                                  itemCount: _matches.length,
                                  separatorBuilder: (_, _) => Divider(
                                    height: 1,
                                    indent: 16,
                                    endIndent: 16,
                                    color: fg.withValues(alpha: 0.08),
                                  ),
                                  itemBuilder: (context, index) {
                                    final match = _matches[index];
                                    final meta = <String>[
                                      if (match.chapterTitle != null &&
                                          match.chapterTitle!.trim().isNotEmpty)
                                        match.chapterTitle!.trim(),
                                      if (match.page != null && match.page! > 0)
                                        'Page ${match.page}',
                                    ].join(' · ');

                                    return InkWell(
                                      onTap: () {
                                        widget.engineHandle?.goToLocation(
                                          BookLocation(
                                            cfi: match.cfi,
                                            page: match.page,
                                            chapterTitle: match.chapterTitle,
                                          ),
                                        );
                                        Navigator.of(context).pop();
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            _buildHighlightedExcerpt(
                                              match.excerpt,
                                              _activeQuery,
                                              fg,
                                              theme.accentColor,
                                            ),
                                            if (meta.isNotEmpty) ...[
                                              const SizedBox(height: 5),
                                              Text(
                                                meta,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w500,
                                                  color: muted,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
