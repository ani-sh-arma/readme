import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reader_theme.dart';
import 'package:readme/features/reader/cubit/reader_cubit.dart';
import 'package:readme/features/reader/cubit/reader_state.dart';
import 'package:readme/features/reader/engines/reader_engine.dart';
import 'package:uuid/uuid.dart';

/// Tabbed modal bottom sheet controlling reader theme, layout, and controls.
class ReaderSettingsSheet extends StatefulWidget {
  const ReaderSettingsSheet({
    super.key,
    required this.engineHandle,
    this.initialTab = 0,
  });

  final ReaderEngineHandle? engineHandle;
  final int initialTab;

  /// Presents the settings sheet bound to [cubit].
  static Future<void> show(
    BuildContext context, {
    required ReaderCubit cubit,
    required ReaderEngineHandle? engineHandle,
    int initialTab = 0,
  }) {
    final brightness = MediaQuery.platformBrightnessOf(context);
    final activeTheme = cubit.state.resolveVisuals(brightness).theme;
    final sheetBg = Color.alphaBlend(
      activeTheme.foregroundColor.withValues(alpha: activeTheme.isDark ? 0.06 : 0.03),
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
        child: ReaderSettingsSheet(
          engineHandle: engineHandle,
          initialTab: initialTab,
        ),
      ),
    );
  }

  @override
  State<ReaderSettingsSheet> createState() => _ReaderSettingsSheetState();
}

class _ReaderSettingsSheetState extends State<ReaderSettingsSheet> {
  static const Uuid _uuid = Uuid();
  late int _tabIndex;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab.clamp(0, 2);
  }

  @override
  Widget build(BuildContext context) {
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    return BlocBuilder<ReaderCubit, ReaderState>(
      builder: (context, state) {
        final cubit = context.read<ReaderCubit>();
        final visuals = state.resolveVisuals(platformBrightness);
        final theme = visuals.theme;
        final fg = theme.foregroundColor;
        final muted = fg.withValues(alpha: 0.62);
        final border = fg.withValues(alpha: 0.14);

        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Instant-swap tab selector (no horizontal slide on peer tabs).
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: fg.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    children: [
                      _TabPill(
                        label: 'Theme',
                        icon: Icons.palette_outlined,
                        selected: _tabIndex == 0,
                        theme: theme,
                        onTap: () => setState(() => _tabIndex = 0),
                      ),
                      _TabPill(
                        label: 'Layout',
                        icon: Icons.text_fields_rounded,
                        selected: _tabIndex == 1,
                        theme: theme,
                        onTap: () => setState(() => _tabIndex = 1),
                      ),
                      _TabPill(
                        label: 'Controls',
                        icon: Icons.tune_rounded,
                        selected: _tabIndex == 2,
                        theme: theme,
                        onTap: () => setState(() => _tabIndex = 2),
                      ),
                    ],
                  ),
                ),
              ),
              Divider(height: 1, color: border),
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    16,
                    16,
                    16 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: IndexedStack(
                    index: _tabIndex,
                    children: [
                      _buildThemeTab(context, cubit, state, visuals, muted),
                      _buildLayoutTab(context, cubit, state, visuals, muted),
                      _buildControlsTab(context, cubit, state, visuals, muted),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Theme Tab
  // ---------------------------------------------------------------------------

  Widget _buildThemeTab(
    BuildContext context,
    ReaderCubit cubit,
    ReaderState state,
    ResolvedReaderVisuals visuals,
    Color muted,
  ) {
    final activeTheme = visuals.theme;
    final fg = activeTheme.foregroundColor;
    final isPdf = state.book?.format.isPdf ?? false;
    final allThemes = <ReaderTheme>[
      ...ReaderTheme.builtIns,
      ...state.config.customThemes,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(label: 'Color theme', color: muted),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final crossSpacing = 10.0;
            final columns = constraints.maxWidth >= 460 ? 4 : 3;
            final itemWidth =
                (constraints.maxWidth - crossSpacing * (columns - 1)) / columns;
            return Wrap(
              spacing: crossSpacing,
              runSpacing: 10,
              children: [
                for (final t in allThemes)
                  _ThemeSwatchCard(
                    width: itemWidth,
                    swatchTheme: t,
                    selected: t.id == activeTheme.id,
                    activeAccent: activeTheme.accentColor,
                    labelColor: fg,
                    onTap: () => cubit.updateBookOverride(
                      state.override.copyWith(themeId: t.id),
                    ),
                  ),
                SizedBox(
                  width: itemWidth,
                  child: _AddCustomThemeCard(
                    theme: activeTheme,
                    onTap: () => _openCustomThemeDialog(context, cubit, activeTheme),
                  ),
                ),
              ],
            );
          },
        ),
        if (isPdf) ...[
          const SizedBox(height: 24),
          _SectionHeader(label: 'PDF color filter', color: muted),
          const SizedBox(height: 10),
          _OptionWrap<PdfThemeMode>(
            options: const [
              (PdfThemeMode.smartTint, 'Smart Tint'),
              (PdfThemeMode.duotoneScan, 'Duotone'),
              (PdfThemeMode.highContrastInvert, 'High Contrast'),
              (PdfThemeMode.original, 'Original'),
            ],
            selected: visuals.pdf.themeMode,
            theme: activeTheme,
            onSelected: (mode) => cubit.updateBookOverride(
              state.override.copyWith(pdfThemeMode: mode),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _pdfModeExplanation(visuals.pdf.themeMode),
            style: TextStyle(fontSize: 12.5, color: muted, height: 1.4),
          ),
        ],
      ],
    );
  }

  String _pdfModeExplanation(PdfThemeMode mode) {
    return switch (mode) {
      PdfThemeMode.smartTint =>
        'Maps white page backgrounds to your theme surface while keeping diagrams and contrast balanced.',
      PdfThemeMode.duotoneScan =>
        'Tints scanned pages cleanly into a two-tone ink-on-paper palette to reduce glare.',
      PdfThemeMode.highContrastInvert =>
        'Boosts luminance separation and inverts dark themes for crisp late-night legibility.',
      PdfThemeMode.original =>
        'Displays PDF pages with their original embedded colors and no recoloring shader.',
    };
  }

  Future<void> _openCustomThemeDialog(
    BuildContext context,
    ReaderCubit cubit,
    ReaderTheme seedTheme,
  ) async {
    final created = await showDialog<ReaderTheme>(
      context: context,
      builder: (_) => _CustomThemeDialog(
        seedTheme: seedTheme,
        idFactory: () => 'custom_${_uuid.v4().substring(0, 8)}',
      ),
    );
    if (created != null) {
      await cubit.saveCustomTheme(created);
    }
  }

  // ---------------------------------------------------------------------------
  // Layout Tab
  // ---------------------------------------------------------------------------

  Widget _buildLayoutTab(
    BuildContext context,
    ReaderCubit cubit,
    ReaderState state,
    ResolvedReaderVisuals visuals,
    Color muted,
  ) {
    final book = state.book;
    final theme = visuals.theme;
    final isPdf = book?.format.isPdf ?? false;
    final isComic = book?.format.isComic ?? false;
    final isFoliate = book?.format.isFoliateFormat ?? false;

    if (isPdf) {
      return _buildPdfLayout(cubit, state, visuals, muted);
    }
    if (isComic) {
      return _buildComicLayout(cubit, state, visuals, muted);
    }

    final ref = visuals.reflowable;
    final fonts = <String>[
      'Serif',
      'Sans-Serif',
      'Monospace',
      ...state.customFonts.keys,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(label: 'Font family', color: muted),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final font in fonts)
              _ChoicePill(
                label: font,
                selected: ref.fontFamily == font,
                theme: theme,
                onTap: () => cubit.updateBookOverride(
                  state.override.copyWith(fontFamily: font),
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        _SliderRow(
          label: 'Font size',
          valueLabel: '${ref.fontSize.round()} pt',
          value: ref.fontSize.clamp(12.0, 34.0),
          min: 12.0,
          max: 34.0,
          divisions: 22,
          theme: theme,
          onChanged: (v) => cubit.updateBookOverride(
            state.override.copyWith(fontSize: v),
          ),
        ),
        const SizedBox(height: 8),
        _SliderRow(
          label: 'Line height',
          valueLabel: ref.lineHeight.toStringAsFixed(2),
          value: ref.lineHeight.clamp(1.1, 2.4),
          min: 1.1,
          max: 2.4,
          divisions: 26,
          theme: theme,
          onChanged: (v) => cubit.updateBookOverride(
            state.override.copyWith(lineHeight: v),
          ),
        ),
        const SizedBox(height: 8),
        _SliderRow(
          label: 'Horizontal margin',
          valueLabel: '${ref.horizontalMargin.round()} dp',
          value: ref.horizontalMargin.clamp(8.0, 48.0),
          min: 8.0,
          max: 48.0,
          divisions: 20,
          theme: theme,
          onChanged: (v) => cubit.updateBookOverride(
            state.override.copyWith(horizontalMargin: v),
          ),
        ),
        const SizedBox(height: 16),
        _SectionHeader(label: 'Text alignment', color: muted),
        const SizedBox(height: 8),
        _OptionWrap<String>(
          options: const [('justify', 'Justify'), ('left', 'Left')],
          selected: ref.textAlign,
          theme: theme,
          onSelected: (align) => cubit.updateBookOverride(
            state.override.copyWith(textAlign: align),
          ),
        ),
        if (isFoliate) ...[
          const SizedBox(height: 18),
          _SectionHeader(label: 'Flow mode', color: muted),
          const SizedBox(height: 8),
          _OptionWrap<ScrollFlowMode>(
            options: const [
              (ScrollFlowMode.paginated, 'Paginated'),
              (ScrollFlowMode.scrolled, 'Scrolled'),
            ],
            selected: ref.flowMode,
            theme: theme,
            onSelected: (mode) => cubit.updateBookOverride(
              state.override.copyWith(flowMode: mode),
            ),
          ),
          const SizedBox(height: 18),
          _SectionHeader(label: 'Columns', color: muted),
          const SizedBox(height: 8),
          _OptionWrap<int>(
            options: const [(0, 'Auto'), (1, '1 Column'), (2, '2 Columns')],
            selected: ref.columns,
            theme: theme,
            onSelected: cubit.updateReflowableColumns,
          ),
          const SizedBox(height: 12),
          _SwitchRow(
            title: 'Override publisher CSS',
            subtitle: 'Apply your font and spacing over embedded book styles.',
            value: ref.overridePublisherStyles,
            theme: theme,
            onChanged: (v) => cubit.updateBookOverride(
              state.override.copyWith(overridePublisherStyles: v),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPdfLayout(
    ReaderCubit cubit,
    ReaderState state,
    ResolvedReaderVisuals visuals,
    Color muted,
  ) {
    final theme = visuals.theme;
    final pdf = visuals.pdf;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(label: 'Page layout', color: muted),
        const SizedBox(height: 8),
        _OptionWrap<PdfLayoutMode>(
          options: const [
            (PdfLayoutMode.vertical, 'Vertical'),
            (PdfLayoutMode.horizontal, 'Horizontal'),
            (PdfLayoutMode.facing, 'Facing Spread'),
          ],
          selected: pdf.layoutMode,
          theme: theme,
          onSelected: (mode) => cubit.updateBookOverride(
            state.override.copyWith(pdfLayoutMode: mode),
          ),
        ),
        const SizedBox(height: 16),
        _SwitchRow(
          title: 'Auto-crop white margins',
          subtitle: 'Zooms in on page content bounds automatically.',
          value: pdf.autoCropMargins,
          theme: theme,
          onChanged: (v) => cubit.updateBookOverride(
            state.override.copyWith(pdfAutoCrop: v),
          ),
        ),
        _SwitchRow(
          title: 'Text reflow mode',
          subtitle: 'Extracts text into comfortable reflowable paragraphs.',
          value: pdf.reflowMode,
          theme: theme,
          onChanged: (v) => cubit.updateBookOverride(
            state.override.copyWith(pdfReflowMode: v),
          ),
        ),
        const SizedBox(height: 10),
        _SliderRow(
          label: 'Reflow font size',
          valueLabel: '${pdf.reflowFontSize.round()} pt',
          value: pdf.reflowFontSize.clamp(12.0, 34.0),
          min: 12.0,
          max: 34.0,
          divisions: 22,
          theme: theme,
          onChanged: cubit.updatePdfReflowFontSize,
        ),
      ],
    );
  }

  Widget _buildComicLayout(
    ReaderCubit cubit,
    ReaderState state,
    ResolvedReaderVisuals visuals,
    Color muted,
  ) {
    final theme = visuals.theme;
    final comic = visuals.comic;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(label: 'Reading mode', color: muted),
        const SizedBox(height: 8),
        _OptionWrap<ComicReadingMode>(
          options: const [
            (ComicReadingMode.ltr, 'LTR'),
            (ComicReadingMode.rtl, 'RTL Manga'),
            (ComicReadingMode.webtoon, 'Webtoon'),
            (ComicReadingMode.spread, 'Spread'),
          ],
          selected: comic.readingMode,
          theme: theme,
          onSelected: (mode) => cubit.updateBookOverride(
            state.override.copyWith(comicReadingMode: mode),
          ),
        ),
        const SizedBox(height: 18),
        _SliderRow(
          label: 'Night dimming',
          valueLabel: '${(comic.nightDimming * 100).round()}%',
          value: comic.nightDimming.clamp(0.0, 0.6),
          min: 0.0,
          max: 0.6,
          divisions: 12,
          theme: theme,
          onChanged: (v) => cubit.updateBookOverride(
            state.override.copyWith(comicNightDimming: v),
          ),
        ),
        const SizedBox(height: 8),
        _SwitchRow(
          title: 'Sepia tint',
          subtitle: 'Applies a warm newsprint color wash to comic pages.',
          value: comic.sepiaTint,
          theme: theme,
          onChanged: cubit.updateComicSepiaTint,
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Controls Tab
  // ---------------------------------------------------------------------------

  Widget _buildControlsTab(
    BuildContext context,
    ReaderCubit cubit,
    ReaderState state,
    ResolvedReaderVisuals visuals,
    Color muted,
  ) {
    final theme = visuals.theme;
    final config = state.config;
    final remaining = state.sleepTimerRemaining;
    final sleepMinutesOptions = const [0, 10, 20, 30, 45, 60];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SliderRow(
          label: 'Auto-scroll speed',
          valueLabel: '${config.reflowable.autoScrollSpeed.round()} px/s',
          value: config.reflowable.autoScrollSpeed.clamp(10.0, 120.0),
          min: 10.0,
          max: 120.0,
          divisions: 22,
          theme: theme,
          onChanged: (v) => cubit.updateGlobalControls(autoScrollSpeed: v),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            _SectionHeader(label: 'Sleep timer', color: muted),
            const Spacer(),
            if (remaining != null)
              Text(
                _formatDuration(remaining),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: theme.accentColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final mins in sleepMinutesOptions)
              _ChoicePill(
                label: mins == 0 ? 'Off' : '${mins}m',
                selected: mins == 0
                    ? remaining == null
                    : (remaining != null &&
                        remaining.inSeconds > (mins - 1) * 60 &&
                        remaining.inSeconds <= mins * 60),
                theme: theme,
                onTap: () => cubit.setSleepTimer(mins),
              ),
          ],
        ),
        const SizedBox(height: 18),
        _SectionHeader(label: 'Tap zones', color: muted),
        const SizedBox(height: 8),
        _OptionWrap<TapZoneMode>(
          options: const [
            (TapZoneMode.standard, 'Standard'),
            (TapZoneMode.leftHanded, 'Left-Handed'),
            (TapZoneMode.disabled, 'Disabled'),
          ],
          selected: config.tapZoneMode,
          theme: theme,
          onSelected: (mode) => cubit.updateGlobalControls(tapZoneMode: mode),
        ),
        const SizedBox(height: 12),
        _SwitchRow(
          title: 'Volume keys turn pages',
          subtitle: 'Use hardware volume buttons while reading.',
          value: config.volumeKeysEnabled,
          theme: theme,
          onChanged: (v) => cubit.updateGlobalControls(volumeKeysEnabled: v),
        ),
        _SwitchRow(
          title: 'Keep screen awake',
          subtitle: 'Prevent display sleep while the reader is open.',
          value: config.keepScreenAwake,
          theme: theme,
          onChanged: (v) => cubit.updateGlobalControls(keepScreenAwake: v),
        ),
        _SwitchRow(
          title: 'Show status header & footer',
          subtitle: 'Subtle chapter, page, and ETA readout when HUD is hidden.',
          value: config.showHeaderFooter,
          theme: theme,
          onChanged: (v) => cubit.updateGlobalControls(showHeaderFooter: v),
        ),
        _SwitchRow(
          title: 'Reading ruler',
          subtitle: 'Draggable horizontal focus band across the page.',
          value: config.readingRulerEnabled,
          theme: theme,
          onChanged: (v) => cubit.updateGlobalControls(readingRulerEnabled: v),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(minHeight: kMinInteractiveDimension),
            child: OutlinedButton.icon(
              onPressed: state.override.hasOverrides
                  ? () async {
                      await cubit.resetBookOverrides();
                    }
                  : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.foregroundColor,
                disabledForegroundColor:
                    theme.foregroundColor.withValues(alpha: 0.36),
                side: BorderSide(
                  color: state.override.hasOverrides
                      ? theme.foregroundColor.withValues(alpha: 0.32)
                      : theme.foregroundColor.withValues(alpha: 0.12),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: const Text('Reset book overrides to defaults'),
            ),
          ),
        ),
      ],
    );
  }

  String _formatDuration(Duration duration) {
    final total = duration.inSeconds.clamp(0, 86400);
    final mins = (total ~/ 60).toString().padLeft(2, '0');
    final secs = (total % 60).toString().padLeft(2, '0');
    return '$mins:$secs left';
  }
}

// -----------------------------------------------------------------------------
// Private UI helpers
// -----------------------------------------------------------------------------

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.theme,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final ReaderTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? theme.backgroundColor
        : theme.foregroundColor.withValues(alpha: 0.72);

    return Expanded(
      child: Material(
        color: selected ? theme.foregroundColor : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(minHeight: 42),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: color,
      ),
    );
  }
}

class _ThemeSwatchCard extends StatelessWidget {
  const _ThemeSwatchCard({
    required this.width,
    required this.swatchTheme,
    required this.selected,
    required this.activeAccent,
    required this.labelColor,
    required this.onTap,
  });

  final double width;
  final ReaderTheme swatchTheme;
  final bool selected;
  final Color activeAccent;
  final Color labelColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? activeAccent
        : labelColor.withValues(alpha: 0.16);

    return Semantics(
      button: true,
      selected: selected,
      label: swatchTheme.name,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: width,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 54,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: swatchTheme.backgroundColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: borderColor,
                      width: selected ? 2.2 : 1,
                    ),
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Text(
                          'Aa',
                          style: TextStyle(
                            color: swatchTheme.foregroundColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 6,
                        bottom: 6,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: swatchTheme.accentColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      if (selected)
                        Positioned(
                          left: 6,
                          top: 6,
                          child: Icon(
                            Icons.check_circle_rounded,
                            size: 15,
                            color: activeAccent,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  swatchTheme.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? labelColor
                        : labelColor.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddCustomThemeCard extends StatelessWidget {
  const _AddCustomThemeCard({required this.theme, required this.onTap});

  final ReaderTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = theme.foregroundColor;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 54,
              width: double.infinity,
              decoration: BoxDecoration(
                color: fg.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: fg.withValues(alpha: 0.22),
                  style: BorderStyle.solid,
                ),
              ),
              child: Icon(Icons.add_rounded, color: fg.withValues(alpha: 0.85)),
            ),
            const SizedBox(height: 5),
            Text(
              '+ Custom',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: fg.withValues(alpha: 0.78),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionWrap<T> extends StatelessWidget {
  const _OptionWrap({
    required this.options,
    required this.selected,
    required this.theme,
    required this.onSelected,
  });

  final List<(T, String)> options;
  final T selected;
  final ReaderTheme theme;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (value, label) in options)
          _ChoicePill(
            label: label,
            selected: value == selected,
            theme: theme,
            onTap: () => onSelected(value),
          ),
      ],
    );
  }
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    required this.label,
    required this.selected,
    required this.theme,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final ReaderTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = theme.foregroundColor;
    final accent = theme.accentColor;
    final onAccent =
        ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
            ? Colors.white
            : const Color(0xFF111318);

    return Material(
      color: selected ? accent : fg.withValues(alpha: 0.06),
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? accent : fg.withValues(alpha: 0.16),
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? onAccent : fg.withValues(alpha: 0.88),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.theme,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ReaderTheme theme;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final fg = theme.foregroundColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
            Text(
              valueLabel,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: theme.accentColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: theme.accentColor,
            thumbColor: theme.accentColor,
            inactiveTrackColor: fg.withValues(alpha: 0.16),
            overlayColor: theme.accentColor.withValues(alpha: 0.16),
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.theme,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ReaderTheme theme;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final fg = theme.foregroundColor;

    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      dense: false,
      activeThumbColor: theme.accentColor,
      activeTrackColor: theme.accentColor.withValues(alpha: 0.35),
      inactiveThumbColor: fg.withValues(alpha: 0.65),
      inactiveTrackColor: fg.withValues(alpha: 0.12),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 12,
          color: fg.withValues(alpha: 0.62),
        ),
      ),
      value: value,
      onChanged: onChanged,
    );
  }
}

// -----------------------------------------------------------------------------
// Custom Theme Builder Dialog
// -----------------------------------------------------------------------------

enum _CustomColorTarget { background, text, accent }

class _CustomThemeDialog extends StatefulWidget {
  const _CustomThemeDialog({
    required this.seedTheme,
    required this.idFactory,
  });

  final ReaderTheme seedTheme;
  final String Function() idFactory;

  @override
  State<_CustomThemeDialog> createState() => _CustomThemeDialogState();
}

class _CustomThemeDialogState extends State<_CustomThemeDialog> {
  late final TextEditingController _nameController;
  late Color _bg;
  late Color _fg;
  late Color _accent;
  _CustomColorTarget _target = _CustomColorTarget.background;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: 'Custom Theme');
    _bg = widget.seedTheme.backgroundColor;
    _fg = widget.seedTheme.foregroundColor;
    _accent = widget.seedTheme.accentColor;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Color get _activeColor => switch (_target) {
        _CustomColorTarget.background => _bg,
        _CustomColorTarget.text => _fg,
        _CustomColorTarget.accent => _accent,
      };

  void _setActiveColor(Color color) {
    setState(() {
      switch (_target) {
        case _CustomColorTarget.background:
          _bg = color;
        case _CustomColorTarget.text:
          _fg = color;
        case _CustomColorTarget.accent:
          _accent = color;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeData.estimateBrightnessForColor(_bg) == Brightness.dark;

    return AlertDialog(
      title: const Text('Create custom theme'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Theme name',
                  hintText: 'e.g. Evening Mint',
                ),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _fg.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aa — Chapter Preview',
                      style: TextStyle(
                        color: _fg,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Readable serif and sans-serif ink tuned for long sessions.',
                      style: TextStyle(
                        color: _fg.withValues(alpha: 0.85),
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Accent link & active control',
                      style: TextStyle(
                        color: _accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SegmentedButton<_CustomColorTarget>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: _CustomColorTarget.background,
                    label: Text('Bg'),
                  ),
                  ButtonSegment(
                    value: _CustomColorTarget.text,
                    label: Text('Text'),
                  ),
                  ButtonSegment(
                    value: _CustomColorTarget.accent,
                    label: Text('Accent'),
                  ),
                ],
                selected: {_target},
                onSelectionChanged: (set) {
                  setState(() => _target = set.first);
                },
              ),
              const SizedBox(height: 12),
              ColorPicker(
                pickerColor: _activeColor,
                onColorChanged: _setActiveColor,
                enableAlpha: false,
                hexInputBar: true,
                labelTypes: const [],
                paletteType: PaletteType.hsvWithHue,
                pickerAreaHeightPercent: 0.6,
                pickerAreaBorderRadius: BorderRadius.circular(10),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final name = _nameController.text.trim();
            final theme = ReaderTheme(
              id: widget.idFactory(),
              name: name.isEmpty ? 'Custom Theme' : name,
              backgroundColor: _bg,
              foregroundColor: _fg,
              accentColor: _accent,
              isDark: isDark,
              imageDimming: isDark ? 0.14 : 0.0,
              isCustom: true,
            );
            Navigator.of(context).pop(theme);
          },
          child: const Text('Save theme'),
        ),
      ],
    );
  }
}
