import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:readme/app/theme/motion_tokens.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reader_theme.dart';
import 'package:readme/core/widgets/state_views.dart';
import 'package:readme/data/repositories/vault_repository.dart';
import 'package:readme/features/reader/cubit/reader_cubit.dart';
import 'package:readme/features/reader/cubit/reader_state.dart';
import 'package:readme/features/reader/engines/comic_engine.dart';
import 'package:readme/features/reader/engines/foliate_engine.dart';
import 'package:readme/features/reader/engines/pdf_engine.dart';
import 'package:readme/features/reader/engines/reader_engine.dart';
import 'package:readme/features/reader/engines/text_engine.dart';
import 'package:readme/features/reader/services/volume_key_service.dart';
import 'package:readme/features/reader/widgets/reader_navigation_sheet.dart';
import 'package:readme/features/reader/widgets/reader_search_sheet.dart';
import 'package:readme/features/reader/widgets/reader_settings_sheet.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Unified reading screen dispatching across Foliate, PDF, Comic, and Text
/// engines with a shared animated HUD, gestures, annotations, and sessions.
class ReaderScreen extends StatelessWidget {
  const ReaderScreen({
    super.key,
    required this.bookId,
    this.initialLocation,
  });

  final String bookId;
  final BookLocation? initialLocation;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ReaderCubit>(
      create: (context) => ReaderCubit(context.read<VaultRepository>())
        ..open(bookId, jumpToLocation: initialLocation),
      child: const _ReaderView(),
    );
  }
}

class _ReaderView extends StatefulWidget {
  const _ReaderView();

  @override
  State<_ReaderView> createState() => _ReaderViewState();
}

class _ReaderViewState extends State<_ReaderView> with WidgetsBindingObserver {
  ReaderEngineHandle? _engineHandle;
  StreamSubscription<VolumeKeyDirection>? _volumeSub;
  bool _volumeAcquired = false;
  bool? _lastWakelockEnabled;

  // Drag-driven notifiers avoid setState per animation or gesture frame.
  final ValueNotifier<double?> _brightnessOverlay = ValueNotifier<double?>(null);
  final ValueNotifier<double> _rulerYFraction = ValueNotifier<double>(0.45);
  final ValueNotifier<double?> _scrubFraction = ValueNotifier<double?>(null);

  Timer? _brightnessHideTimer;
  double _dragBrightness = 0.5;
  bool _modifiedBrightness = false;

  late final ReaderCallbacks _callbacks;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _callbacks = ReaderCallbacks(
      onEngineReady: (handle, {int? totalPages}) {
        _engineHandle = handle;
        if (!mounted) return;
        final cubit = context.read<ReaderCubit>();
        if (totalPages != null && totalPages > 0) {
          cubit.setTotalPages(totalPages);
        }
        final state = cubit.state;
        if (state.autoScrollActive) {
          handle.setAutoScroll(
            enabled: true,
            pixelsPerSecond: state.config.reflowable.autoScrollSpeed,
          );
        }
        if (state.highlights.isNotEmpty) {
          unawaited(handle.syncHighlights(state.highlights));
        }
      },
      onLocationChanged: (location, progress) {
        if (!mounted) return;
        context.read<ReaderCubit>().onLocationChanged(location, progress);
      },
      onTapZone: _handleTapZone,
      onTocLoaded: (toc) {
        if (!mounted) return;
        context.read<ReaderCubit>().onTocLoaded(toc);
      },
      onSelectionChanged: (selection) {
        if (!mounted) return;
        context.read<ReaderCubit>().onSelectionChanged(selection);
      },
      onHighlightTapped: (highlight) {
        if (!mounted) return;
        unawaited(_showHighlightSheet(highlight));
      },
      onError: (message) {
        if (!mounted) return;
        context.read<ReaderCubit>().reportError(message);
      },
    );

    final initialConfig = context.read<ReaderCubit>().state.config;
    _syncWakelock(initialConfig.keepScreenAwake);
    unawaited(_syncVolumeKeys(initialConfig.volumeKeysEnabled));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      final cubit = context.read<ReaderCubit>();
      unawaited(cubit.flushPendingWrites());
      unawaited(cubit.flushSession());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _brightnessHideTimer?.cancel();
    _brightnessHideTimer = null;

    _engineHandle?.setAutoScroll(enabled: false, pixelsPerSecond: 0);
    _engineHandle = null;

    _volumeSub?.cancel();
    _volumeSub = null;
    if (_volumeAcquired) {
      _volumeAcquired = false;
      unawaited(VolumeKeyService.instance.release());
    }

    _syncWakelock(false);
    if (_modifiedBrightness) {
      unawaited(
        ScreenBrightness.instance
            .resetApplicationScreenBrightness()
            .catchError((_) {}),
      );
    }

    _brightnessOverlay.dispose();
    _rulerYFraction.dispose();
    _scrubFraction.dispose();
    // Do NOT call cubit.close() here — BlocProvider owns and closes it once.
    super.dispose();
  }

  void _syncWakelock(bool enable) {
    if (_lastWakelockEnabled == enable) return;
    _lastWakelockEnabled = enable;
    unawaited(WakelockPlus.toggle(enable: enable).catchError((_) {}));
  }

  Future<void> _syncVolumeKeys(bool enabled) async {
    if (enabled && !_volumeAcquired) {
      _volumeAcquired = true;
      await VolumeKeyService.instance.acquire();
      _volumeSub ??= VolumeKeyService.instance.events.listen(_onVolumeKey);
    } else if (!enabled && _volumeAcquired) {
      _volumeAcquired = false;
      await _volumeSub?.cancel();
      _volumeSub = null;
      await VolumeKeyService.instance.release();
    }
  }

  void _onVolumeKey(VolumeKeyDirection direction) {
    if (!mounted) return;
    final cubit = context.read<ReaderCubit>();
    cubit.markActivity();
    final state = cubit.state;
    final isRtlComic = (state.book?.format.isComic ?? false) &&
        state.override
                .resolveComic(state.config)
                .readingMode ==
            ComicReadingMode.rtl;

    final goNext = isRtlComic
        ? direction == VolumeKeyDirection.up
        : direction == VolumeKeyDirection.down;
    if (goNext) {
      unawaited(_engineHandle?.nextPage());
    } else {
      unawaited(_engineHandle?.previousPage());
    }
  }

  void _handleTapZone(double normalizedX, double normalizedY) {
    if (!mounted) return;
    final cubit = context.read<ReaderCubit>();
    cubit.markActivity();
    final state = cubit.state;

    // Clear active selection bar on blank canvas tap.
    if (state.selection != null) {
      cubit.onSelectionChanged(null);
      return;
    }

    final mode = state.config.tapZoneMode;
    if (mode == TapZoneMode.disabled) {
      cubit.toggleHud();
      return;
    }

    final isRtlComic = (state.book?.format.isComic ?? false) &&
        state.override.resolveComic(state.config).readingMode ==
            ComicReadingMode.rtl;

    final leftZone = normalizedX < 0.28;
    final rightZone = normalizedX > 0.72;
    if (!leftZone && !rightZone) {
      cubit.toggleHud();
      return;
    }

    var goNext = rightZone;
    if (mode == TapZoneMode.leftHanded) {
      goNext = leftZone;
    }
    if (isRtlComic) {
      goNext = !goNext;
    }

    if (goNext) {
      unawaited(_engineHandle?.nextPage());
    } else {
      unawaited(_engineHandle?.previousPage());
    }
  }

  // ---------------------------------------------------------------------------
  // Edge Brightness Gesture
  // ---------------------------------------------------------------------------

  Future<void> _onBrightnessDragStart(DragStartDetails details) async {
    _brightnessHideTimer?.cancel();
    try {
      final current = await ScreenBrightness.instance.application;
      _dragBrightness = current.clamp(0.0, 1.0);
    } catch (_) {
      _dragBrightness = 0.5;
    }
    if (mounted) {
      _brightnessOverlay.value = _dragBrightness;
    }
  }

  void _onBrightnessDragUpdate(DragUpdateDetails details, double height) {
    if (height <= 0) return;
    final delta = -details.delta.dy / (height * 0.65);
    _dragBrightness = (_dragBrightness + delta).clamp(0.05, 1.0);
    _modifiedBrightness = true;
    _brightnessOverlay.value = _dragBrightness;
    unawaited(
      ScreenBrightness.instance
          .setApplicationScreenBrightness(_dragBrightness)
          .catchError((_) {}),
    );
  }

  void _onBrightnessDragEnd() {
    _brightnessHideTimer?.cancel();
    _brightnessHideTimer = Timer(const Duration(milliseconds: 650), () {
      if (mounted) {
        _brightnessOverlay.value = null;
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Highlight Modal
  // ---------------------------------------------------------------------------

  Future<void> _showHighlightSheet(HighlightRecord highlight) async {
    final cubit = context.read<ReaderCubit>();
    final brightness = MediaQuery.platformBrightnessOf(context);
    final theme = cubit.state.resolveVisuals(brightness).theme;
    final sheetBg = Color.alphaBlend(
      theme.foregroundColor.withValues(alpha: theme.isDark ? 0.06 : 0.03),
      theme.backgroundColor,
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: sheetBg,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        var currentColor = highlight.color;
        final fg = theme.foregroundColor;

        return StatefulBuilder(
          builder: (context, setSheetState) {
            final swatch = highlightColorForKey(currentColor);
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                4,
                16,
                16 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    decoration: BoxDecoration(
                      color: swatch.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border(left: BorderSide(color: swatch, width: 3.5)),
                    ),
                    child: Text(
                      highlight.selectedText,
                      maxLines: 6,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, height: 1.45, color: fg),
                    ),
                  ),
                  if (highlight.note.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      highlight.note.trim(),
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        color: fg.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      for (final key in kHighlightColorKeys)
                        InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            setSheetState(() => currentColor = key);
                            unawaited(
                              cubit.updateHighlight(
                                highlight.copyWith(color: key),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: highlightColorForKey(key),
                                shape: BoxShape.circle,
                                border: currentColor == key
                                    ? Border.all(color: fg, width: 2.5)
                                    : null,
                              ),
                              child: currentColor == key
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: Colors.black87,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            Navigator.of(sheetContext).pop();
                            final edited = await showHighlightEditorDialog(
                              this.context,
                              quote: highlight.selectedText,
                              initialColor: currentColor,
                              initialNote: highlight.note,
                              title: 'Edit highlight',
                            );
                            if (edited != null) {
                              await cubit.updateHighlight(
                                highlight.copyWith(
                                  color: edited.color,
                                  note: edited.note,
                                ),
                              );
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: fg,
                            side: BorderSide(color: fg.withValues(alpha: 0.25)),
                            minimumSize: const Size.fromHeight(46),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit note'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: () async {
                          Navigator.of(sheetContext).pop();
                          await cubit.deleteHighlight(highlight.id);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: BorderSide(
                            color: Colors.redAccent.withValues(alpha: 0.45),
                          ),
                          minimumSize: const Size(0, 46),
                        ),
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        label: const Text('Delete'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final hudDuration = reduceMotion ? Duration.zero : kDurationFast;

    return MultiBlocListener(
      listeners: [
        BlocListener<ReaderCubit, ReaderState>(
          listenWhen: (prev, curr) =>
              prev.config.keepScreenAwake != curr.config.keepScreenAwake,
          listener: (_, state) => _syncWakelock(state.config.keepScreenAwake),
        ),
        BlocListener<ReaderCubit, ReaderState>(
          listenWhen: (prev, curr) =>
              prev.config.volumeKeysEnabled != curr.config.volumeKeysEnabled,
          listener: (_, state) =>
              unawaited(_syncVolumeKeys(state.config.volumeKeysEnabled)),
        ),
        BlocListener<ReaderCubit, ReaderState>(
          listenWhen: (prev, curr) =>
              prev.autoScrollActive != curr.autoScrollActive ||
              prev.config.reflowable.autoScrollSpeed !=
                  curr.config.reflowable.autoScrollSpeed,
          listener: (_, state) {
            _engineHandle?.setAutoScroll(
              enabled: state.autoScrollActive,
              pixelsPerSecond: state.config.reflowable.autoScrollSpeed,
            );
          },
        ),
        BlocListener<ReaderCubit, ReaderState>(
          listenWhen: (prev, curr) => prev.highlights != curr.highlights,
          listener: (_, state) {
            unawaited(_engineHandle?.syncHighlights(state.highlights));
          },
        ),
        BlocListener<ReaderCubit, ReaderState>(
          listenWhen: (prev, curr) =>
              prev.sleepTimerExpiredNonce != curr.sleepTimerExpiredNonce,
          listener: (context, _) {
            _engineHandle?.setAutoScroll(enabled: false, pixelsPerSecond: 0);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Sleep timer finished — auto-scroll paused.'),
              ),
            );
          },
        ),
        BlocListener<ReaderCubit, ReaderState>(
          listenWhen: (prev, curr) =>
              curr.error != null &&
              curr.error != prev.error &&
              curr.book != null,
          listener: (context, state) {
            final msg = state.error;
            if (msg == null) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(msg)),
            );
            context.read<ReaderCubit>().clearError();
          },
        ),
      ],
      child: BlocBuilder<ReaderCubit, ReaderState>(
        builder: (context, state) {
          final visuals = state.resolveVisuals(platformBrightness);
          final theme = visuals.theme;

          if (state.loading) {
            return Scaffold(
              backgroundColor: theme.backgroundColor,
              body: const LoadingStateView(label: 'Opening book…'),
            );
          }

          final book = state.book;
          final byteSource = state.byteSource;
          if (book == null || byteSource == null) {
            return Scaffold(
              backgroundColor: theme.backgroundColor,
              appBar: AppBar(
                backgroundColor: theme.backgroundColor,
                foregroundColor: theme.foregroundColor,
              ),
              body: ErrorStateView(
                message: state.error ?? 'Could not open this book.',
                onRetry: () => Navigator.of(context).maybePop(),
                retryLabel: 'Go back',
              ),
            );
          }

          final cubit = context.read<ReaderCubit>();
          final systemOverlay = theme.isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark;

          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: systemOverlay,
            child: Scaffold(
              backgroundColor: theme.backgroundColor,
              body: LayoutBuilder(
                builder: (context, constraints) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      // Reader engine canvas isolated inside a RepaintBoundary.
                      RepaintBoundary(
                        child: _buildEngineCanvas(
                          context,
                          book: book,
                          byteSource: byteSource,
                          state: state,
                          visuals: visuals,
                        ),
                      ),

                      // Subtle header & footer strip while HUD is hidden.
                      if (state.config.showHeaderFooter)
                        IgnorePointer(
                          child: AnimatedOpacity(
                            opacity: state.showHud ? 0.0 : 1.0,
                            duration: hudDuration,
                            curve: kEaseOut,
                            child: _MinimalStatusOverlay(
                              book: book,
                              state: state,
                              theme: theme,
                            ),
                          ),
                        ),

                      // Optional draggable translucent reading ruler.
                      if (state.config.readingRulerEnabled)
                        _ReadingRulerOverlay(
                          yFraction: _rulerYFraction,
                          containerHeight: constraints.maxHeight,
                          theme: theme,
                        ),

                      // Left-edge vertical drag strip for screen brightness.
                      Positioned(
                        left: 0,
                        top: 72,
                        bottom: 72,
                        width: 28,
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onVerticalDragStart: _onBrightnessDragStart,
                          onVerticalDragUpdate: (d) => _onBrightnessDragUpdate(
                            d,
                            constraints.maxHeight,
                          ),
                          onVerticalDragEnd: (_) => _onBrightnessDragEnd(),
                          onVerticalDragCancel: _onBrightnessDragEnd,
                          child: const SizedBox.expand(),
                        ),
                      ),

                      // Transient brightness indicator pill.
                      ValueListenableBuilder<double?>(
                        valueListenable: _brightnessOverlay,
                        builder: (context, level, _) {
                          if (level == null) return const SizedBox.shrink();
                          return IgnorePointer(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 24),
                                child: _BrightnessPill(
                                  level: level,
                                  theme: theme,
                                ),
                              ),
                            ),
                          );
                        },
                      ),

                      // Animated Top HUD.
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: IgnorePointer(
                          ignoring: !state.showHud,
                          child: AnimatedSlide(
                            offset: state.showHud
                                ? Offset.zero
                                : const Offset(0, -1),
                            duration: hudDuration,
                            curve: kEaseOut,
                            child: AnimatedOpacity(
                              opacity: state.showHud ? 1.0 : 0.0,
                              duration: hudDuration,
                              curve: kEaseOut,
                              child: _TopHudBar(
                                book: book,
                                state: state,
                                theme: theme,
                                compact: constraints.maxWidth < 540,
                                onBack: () => Navigator.of(context).maybePop(),
                                onToggleTheme: () =>
                                    cubit.quickToggleTheme(platformBrightness),
                                onSearch: () => ReaderSearchSheet.show(
                                  context,
                                  cubit: cubit,
                                  engineHandle: _engineHandle,
                                ),
                                onToggleBookmark: () => cubit.toggleBookmark(),
                                onOpenNavigation: () =>
                                    ReaderNavigationSheet.show(
                                  context,
                                  cubit: cubit,
                                  engineHandle: _engineHandle,
                                ),
                                onOpenSettings: () => ReaderSettingsSheet.show(
                                  context,
                                  cubit: cubit,
                                  engineHandle: _engineHandle,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Animated Bottom HUD.
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: IgnorePointer(
                          ignoring: !state.showHud,
                          child: AnimatedSlide(
                            offset: state.showHud
                                ? Offset.zero
                                : const Offset(0, 1),
                            duration: hudDuration,
                            curve: kEaseOut,
                            child: AnimatedOpacity(
                              opacity: state.showHud ? 1.0 : 0.0,
                              duration: hudDuration,
                              curve: kEaseOut,
                              child: _BottomHudBar(
                                book: book,
                                state: state,
                                theme: theme,
                                scrubFraction: _scrubFraction,
                                onScrubEnd: (value) {
                                  unawaited(
                                    _engineHandle?.goToFraction(value),
                                  );
                                },
                                onPrev: () =>
                                    unawaited(_engineHandle?.previousPage()),
                                onNext: () =>
                                    unawaited(_engineHandle?.nextPage()),
                                onToggleAutoScroll: cubit.toggleAutoScroll,
                                onTapSleepTimer: () => ReaderSettingsSheet.show(
                                  context,
                                  cubit: cubit,
                                  engineHandle: _engineHandle,
                                  initialTab: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Floating Selection Action Bar.
                      if (state.selection != null)
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: state.showHud
                              ? 148 + MediaQuery.paddingOf(context).bottom
                              : 20 + MediaQuery.paddingOf(context).bottom,
                          child: Center(
                            child: _SelectionActionBar(
                              theme: theme,
                              onPickColor: (colorKey) => unawaited(
                                cubit.addHighlight(color: colorKey),
                              ),
                              onAddNote: () async {
                                final selection = state.selection;
                                if (selection == null) return;
                                final result = await showHighlightEditorDialog(
                                  context,
                                  quote: selection.text,
                                  title: 'Highlight & note',
                                );
                                if (result != null) {
                                  await cubit.addHighlight(
                                    color: result.color,
                                    note: result.note,
                                  );
                                }
                              },
                              onCopy: () async {
                                final text = state.selection?.text ?? '';
                                if (text.isEmpty) return;
                                await Clipboard.setData(
                                  ClipboardData(text: text),
                                );
                                cubit.onSelectionChanged(null);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Copied to clipboard'),
                                    ),
                                  );
                                }
                              },
                              onClose: () => cubit.onSelectionChanged(null),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEngineCanvas(
    BuildContext context, {
    required BookRecord book,
    required BookByteSource byteSource,
    required ReaderState state,
    required ResolvedReaderVisuals visuals,
  }) {
    if (book.format.isFoliateFormat) {
      final vaultRepo = context.read<VaultRepository>();
      return FoliateReaderWidget(
        byteSource: byteSource,
        initialLocation: state.currentLocation,
        visuals: visuals,
        highlights: state.highlights,
        callbacks: _callbacks,
        customFontLoader: vaultRepo.readCustomFontBytes,
      );
    }
    if (book.format.isPdf) {
      return PdfReaderWidget(
        byteSource: byteSource,
        initialLocation: state.currentLocation,
        visuals: visuals,
        highlights: state.highlights,
        callbacks: _callbacks,
      );
    }
    if (book.format.isComic) {
      return ComicReaderWidget(
        byteSource: byteSource,
        initialLocation: state.currentLocation,
        visuals: visuals,
        callbacks: _callbacks,
      );
    }
    if (book.format.isText) {
      return TextReaderWidget(
        byteSource: byteSource,
        format: book.format,
        initialLocation: state.currentLocation,
        visuals: visuals,
        highlights: state.highlights,
        callbacks: _callbacks,
      );
    }

    return ErrorStateView(
      message: 'Unsupported format: ${book.format.label}',
    );
  }
}

// -----------------------------------------------------------------------------
// HUD & Overlay Sub-widgets
// ---------------------------------------------------------------------------

String _formatEta(Duration? eta) {
  if (eta == null) return '';
  final totalMinutes = eta.inMinutes;
  if (totalMinutes < 1) return '<1m left';
  if (totalMinutes < 60) return '${totalMinutes}m left';
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  return minutes == 0 ? '${hours}h left' : '${hours}h ${minutes}m left';
}

String _formatSleepTimer(Duration duration) {
  final total = duration.inSeconds.clamp(0, 86400);
  final mins = total ~/ 60;
  final secs = (total % 60).toString().padLeft(2, '0');
  return '$mins:$secs';
}

class _TopHudBar extends StatelessWidget {
  const _TopHudBar({
    required this.book,
    required this.state,
    required this.theme,
    required this.compact,
    required this.onBack,
    required this.onToggleTheme,
    required this.onSearch,
    required this.onToggleBookmark,
    required this.onOpenNavigation,
    required this.onOpenSettings,
  });

  final BookRecord book;
  final ReaderState state;
  final ReaderTheme theme;
  final bool compact;
  final VoidCallback onBack;
  final VoidCallback onToggleTheme;
  final VoidCallback onSearch;
  final VoidCallback onToggleBookmark;
  final VoidCallback onOpenNavigation;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final fg = theme.foregroundColor;
    final hudBg = Color.alphaBlend(
      fg.withValues(alpha: theme.isDark ? 0.06 : 0.03),
      theme.backgroundColor,
    ).withValues(alpha: 0.96);
    final chapter = state.currentLocation.chapterTitle?.trim() ?? '';

    final actions = <Widget>[
      IconButton(
        tooltip: theme.isDark ? 'Switch to light theme' : 'Switch to dark theme',
        onPressed: onToggleTheme,
        icon: Icon(
          theme.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          color: fg,
        ),
      ),
      IconButton(
        tooltip: 'Search',
        onPressed: onSearch,
        icon: Icon(Icons.search_rounded, color: fg),
      ),
      IconButton(
        tooltip: state.isCurrentLocationBookmarked
            ? 'Remove bookmark'
            : 'Add bookmark',
        onPressed: onToggleBookmark,
        icon: Icon(
          state.isCurrentLocationBookmarked
              ? Icons.bookmark_rounded
              : Icons.bookmark_outline_rounded,
          color: state.isCurrentLocationBookmarked ? theme.accentColor : fg,
        ),
      ),
      IconButton(
        tooltip: 'Contents & annotations',
        onPressed: onOpenNavigation,
        icon: Icon(Icons.menu_book_rounded, color: fg),
      ),
      IconButton(
        tooltip: 'Reader settings',
        onPressed: onOpenSettings,
        icon: Text(
          'Aa',
          style: TextStyle(
            color: fg,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ];

    final titleColumn = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            book.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
          if (chapter.isNotEmpty)
            Text(
              chapter,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: fg.withValues(alpha: 0.65),
              ),
            ),
        ],
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: hudBg,
        border: Border(
          bottom: BorderSide(color: fg.withValues(alpha: 0.12)),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: compact
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        onPressed: onBack,
                        icon: Icon(Icons.arrow_back_rounded, color: fg),
                      ),
                      titleColumn,
                      actions.last,
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: actions.sublist(0, actions.length - 1),
                    ),
                  ),
                ],
              )
            : SizedBox(
                height: 60,
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Back',
                      onPressed: onBack,
                      icon: Icon(Icons.arrow_back_rounded, color: fg),
                    ),
                    titleColumn,
                    ...actions,
                  ],
                ),
              ),
      ),
    );
  }
}

class _BottomHudBar extends StatelessWidget {
  const _BottomHudBar({
    required this.book,
    required this.state,
    required this.theme,
    required this.scrubFraction,
    required this.onScrubEnd,
    required this.onPrev,
    required this.onNext,
    required this.onToggleAutoScroll,
    required this.onTapSleepTimer,
  });

  final BookRecord book;
  final ReaderState state;
  final ReaderTheme theme;
  final ValueNotifier<double?> scrubFraction;
  final ValueChanged<double> onScrubEnd;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onToggleAutoScroll;
  final VoidCallback onTapSleepTimer;

  @override
  Widget build(BuildContext context) {
    final fg = theme.foregroundColor;
    final muted = fg.withValues(alpha: 0.65);
    final hudBg = Color.alphaBlend(
      fg.withValues(alpha: theme.isDark ? 0.06 : 0.03),
      theme.backgroundColor,
    ).withValues(alpha: 0.96);

    final eta = _formatEta(
      book.copyWith(progress: state.progress).estimatedTimeRemaining(
            state.config.goals.readingSpeedWpm,
          ),
    );
    final remaining = state.sleepTimerRemaining;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: hudBg,
        border: Border(top: BorderSide(color: fg.withValues(alpha: 0.12))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: ValueListenableBuilder<double?>(
            valueListenable: scrubFraction,
            builder: (context, scrub, _) {
              final value = (scrub ?? state.progress).clamp(0.0, 1.0);
              final pct = '${(value * 100).round()}%';
              final pageLabel = state.currentLocation.page != null &&
                      state.currentLocation.page! > 0
                  ? (state.currentLocation.totalPages != null &&
                          state.currentLocation.totalPages! > 0
                      ? 'Page ${state.currentLocation.page}/${state.currentLocation.totalPages}'
                      : 'Page ${state.currentLocation.page}')
                  : (state.currentLocation.chapterTitle?.trim() ?? '');

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          pageLabel.isNotEmpty ? pageLabel : book.format.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: muted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        eta.isNotEmpty ? '$pct · $eta' : pct,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: fg,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: theme.accentColor,
                      thumbColor: theme.accentColor,
                      inactiveTrackColor: fg.withValues(alpha: 0.18),
                      overlayColor: theme.accentColor.withValues(alpha: 0.16),
                    ),
                    child: Slider(
                      value: value,
                      onChanged: (v) => scrubFraction.value = v,
                      onChangeEnd: (v) {
                        scrubFraction.value = null;
                        onScrubEnd(v);
                      },
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Previous page',
                        onPressed: onPrev,
                        icon: Icon(Icons.chevron_left_rounded, color: fg),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: onToggleAutoScroll,
                        style: TextButton.styleFrom(
                          foregroundColor:
                              state.autoScrollActive ? theme.accentColor : fg,
                          minimumSize: const Size(0, 44),
                        ),
                        icon: Icon(
                          state.autoScrollActive
                              ? Icons.pause_circle_outline_rounded
                              : Icons.play_circle_outline_rounded,
                          size: 20,
                        ),
                        label: Text(
                          state.autoScrollActive ? 'Scrolling' : 'Auto-scroll',
                        ),
                      ),
                      if (remaining != null) ...[
                        const SizedBox(width: 6),
                        ActionChip(
                          onPressed: onTapSleepTimer,
                          avatar: Icon(
                            Icons.bedtime_outlined,
                            size: 15,
                            color: theme.accentColor,
                          ),
                          label: Text(
                            _formatSleepTimer(remaining),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: theme.accentColor,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          side: BorderSide(
                            color: theme.accentColor.withValues(alpha: 0.45),
                          ),
                          backgroundColor:
                              theme.accentColor.withValues(alpha: 0.1),
                        ),
                      ],
                      const Spacer(),
                      IconButton(
                        tooltip: 'Next page',
                        onPressed: onNext,
                        icon: Icon(Icons.chevron_right_rounded, color: fg),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MinimalStatusOverlay extends StatelessWidget {
  const _MinimalStatusOverlay({
    required this.book,
    required this.state,
    required this.theme,
  });

  final BookRecord book;
  final ReaderState state;
  final ReaderTheme theme;

  @override
  Widget build(BuildContext context) {
    final muted = theme.foregroundColor.withValues(alpha: 0.55);
    final chapter = state.currentLocation.chapterTitle?.trim() ?? '';
    final pct = '${(state.progress.clamp(0.0, 1.0) * 100).round()}%';
    final page = state.currentLocation.page;
    final totalPages = state.currentLocation.totalPages;
    final eta = _formatEta(
      book.copyWith(progress: state.progress).estimatedTimeRemaining(
            state.config.goals.readingSpeedWpm,
          ),
    );

    final footerParts = <String>[
      pct,
      if (page != null && page > 0)
        (totalPages != null && totalPages > 0) ? '$page/$totalPages' : 'p.$page',
      if (eta.isNotEmpty) eta,
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Align(
              alignment: AlignmentDirectional.topStart,
              child: Text(
                chapter.isNotEmpty ? chapter : book.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: muted),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.bottomEnd,
              child: Text(
                footerParts.join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: muted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadingRulerOverlay extends StatelessWidget {
  const _ReadingRulerOverlay({
    required this.yFraction,
    required this.containerHeight,
    required this.theme,
  });

  final ValueNotifier<double> yFraction;
  final double containerHeight;
  final ReaderTheme theme;

  @override
  Widget build(BuildContext context) {
    const bandHeight = 46.0;
    final accent = theme.accentColor;

    return ValueListenableBuilder<double>(
      valueListenable: yFraction,
      builder: (context, fraction, _) {
        final top = (fraction * containerHeight - bandHeight / 2)
            .clamp(40.0, (containerHeight - bandHeight - 40.0).clamp(40.0, double.infinity));

        return Positioned(
          left: 0,
          right: 0,
          top: top,
          height: bandHeight,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onVerticalDragUpdate: (details) {
              if (containerHeight <= 0) return;
              final next =
                  yFraction.value + details.delta.dy / containerHeight;
              yFraction.value = next.clamp(0.08, 0.92);
            },
            child: Container(
              decoration: BoxDecoration(
                color: accent.withValues(alpha: theme.isDark ? 0.14 : 0.10),
                border: Border.symmetric(
                  horizontal: BorderSide(
                    color: accent.withValues(alpha: 0.42),
                    width: 1,
                  ),
                ),
              ),
              alignment: AlignmentDirectional.centerEnd,
              padding: const EdgeInsets.only(right: 10),
              child: Container(
                width: 4,
                height: 22,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BrightnessPill extends StatelessWidget {
  const _BrightnessPill({required this.level, required this.theme});

  final double level;
  final ReaderTheme theme;

  @override
  Widget build(BuildContext context) {
    final fg = theme.foregroundColor;
    final bg = Color.alphaBlend(
      fg.withValues(alpha: theme.isDark ? 0.12 : 0.08),
      theme.backgroundColor,
    ).withValues(alpha: 0.92);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: fg.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            level < 0.35
                ? Icons.brightness_low_rounded
                : level < 0.7
                    ? Icons.brightness_medium_rounded
                    : Icons.brightness_high_rounded,
            size: 18,
            color: fg,
          ),
          const SizedBox(width: 8),
          Text(
            '${(level * 100).round()}%',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectionActionBar extends StatelessWidget {
  const _SelectionActionBar({
    required this.theme,
    required this.onPickColor,
    required this.onAddNote,
    required this.onCopy,
    required this.onClose,
  });

  final ReaderTheme theme;
  final ValueChanged<String> onPickColor;
  final VoidCallback onAddNote;
  final VoidCallback onCopy;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final fg = theme.foregroundColor;
    final barBg = Color.alphaBlend(
      fg.withValues(alpha: theme.isDark ? 0.12 : 0.06),
      theme.backgroundColor,
    );

    return Material(
      color: barBg,
      elevation: 4,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(28),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: fg.withValues(alpha: 0.16)),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final key in kHighlightColorKeys)
                Semantics(
                  button: true,
                  label: 'Highlight $key',
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => onPickColor(key),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: highlightColorForKey(key),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: fg.withValues(alpha: 0.25),
                            width: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Container(
                width: 1,
                height: 24,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                color: fg.withValues(alpha: 0.16),
              ),
              IconButton(
                tooltip: 'Add note',
                onPressed: onAddNote,
                icon: Icon(Icons.edit_note_rounded, color: fg, size: 22),
              ),
              IconButton(
                tooltip: 'Copy text',
                onPressed: onCopy,
                icon: Icon(Icons.copy_rounded, color: fg, size: 19),
              ),
              IconButton(
                tooltip: 'Dismiss',
                onPressed: onClose,
                icon: Icon(Icons.close_rounded, color: fg, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
