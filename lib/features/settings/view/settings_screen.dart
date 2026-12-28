import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:uuid/uuid.dart';

import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reader_theme.dart';
import 'package:readme/data/repositories/vault_repository.dart';
import 'package:readme/features/settings/cubit/settings_cubit.dart';

const List<Color> _kAccentSwatches = [
  Color(0xFF2B6CB0), // Editorial Cobalt
  Color(0xFF1F6F5F), // Forest Pine
  Color(0xFF9C5221), // Warm Terracotta
  Color(0xFF6B4E9B), // Plum Ink
  Color(0xFF3E5C76), // Slate Steel
  Color(0xFF8C3B4A), // Burgundy Cloth
];

const List<String> _kBuiltInFonts = [
  'Serif',
  'Sans',
  'Monospace',
  'Georgia',
  'Palatino',
  'Literata',
];

const List<int> _kIdleTimeoutOptions = [30, 60, 90, 180, 300];

/// Vault-backed global application and reader settings screen.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SettingsCubit>(
      create: (context) => SettingsCubit(
        vaultRepo: context.read<VaultRepository>(),
      ),
      child: const _SettingsView(),
    );
  }
}

class _SettingsView extends StatelessWidget {
  const _SettingsView();

  Future<void> _confirmRebuildIndex(BuildContext context) async {
    final cubit = context.read<SettingsCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rebuild local index?'),
        content: const Text(
          'Your books, highlights, bookmarks, and reading sessions inside '
          '.readme/ stay untouched. Only the local search index is regenerated.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Rebuild'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      unawaited(cubit.rebuildIndex());
    }
  }

  Future<void> _openCustomThemeEditor(
    BuildContext context, {
    ReaderTheme? initial,
  }) async {
    final cubit = context.read<SettingsCubit>();
    final saved = await showDialog<ReaderTheme>(
      context: context,
      builder: (_) => _CustomThemeDialog(initial: initial),
    );
    if (saved != null) {
      unawaited(cubit.saveCustomTheme(saved));
    }
  }

  Future<void> _pickCustomAccent(BuildContext context, Color current) async {
    final cubit = context.read<SettingsCubit>();
    var selected = current;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Custom accent color'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: selected,
            onColorChanged: (color) => selected = color,
            enableAlpha: false,
            displayThumbColor: true,
            portraitOnly: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final config = cubit.state.config;
      unawaited(
        cubit.updateConfig(
          config.copyWith(appAccentHex: ReaderTheme.hexFromColor(selected)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: BlocConsumer<SettingsCubit, SettingsState>(
        listenWhen: (prev, curr) =>
            prev.statusMessage != curr.statusMessage ||
            prev.errorMessage != curr.errorMessage,
        listener: (context, state) {
          final msg = state.errorMessage ?? state.statusMessage;
          if (msg != null && msg.isNotEmpty) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(msg),
                  backgroundColor:
                      state.errorMessage != null ? colors.error : null,
                ),
              );
            context.read<SettingsCubit>().clearFeedback();
          }
        },
        builder: (context, state) {
          final cubit = context.read<SettingsCubit>();
          final config = state.config;
          final allThemes = [
            ...ReaderTheme.builtIns,
            ...config.customThemes,
          ];
          final currentAccent = ReaderTheme.colorFromHex(
            config.appAccentHex,
            fallback: colors.primary,
          );
          final fontOptions = <String>{
            ..._kBuiltInFonts,
            ...state.customFonts.keys,
            config.reflowable.fontFamily,
          }.toList(growable: false);

          return SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // -----------------------------------------------------
                        // Vault & Portability
                        // -----------------------------------------------------
                        const _SectionHeader(title: 'Vault & Portability'),
                        Card(
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              ListTile(
                                leading: Icon(
                                  Icons.folder_special_outlined,
                                  color: colors.primary,
                                ),
                                title: Text(
                                  state.activeVault?.displayName ??
                                      'No vault selected',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  state.syncProgress.isScanning
                                      ? 'Scanning vault… '
                                          '${state.syncProgress.scannedCount}'
                                          '${state.syncProgress.totalCount > 0 ? ' / ${state.syncProgress.totalCount}' : ''}'
                                      : (state.activeVault?.uriOrPath ??
                                          'Choose a folder to store books and .readme/'),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (state.syncProgress.isScanning)
                                LinearProgressIndicator(
                                  value: state.syncProgress.fraction,
                                  minHeight: 2.5,
                                ),
                              const Divider(),
                              ListTile(
                                leading: const Icon(Icons.swap_horiz_rounded),
                                title: const Text('Switch Vault Folder'),
                                subtitle: const Text(
                                  'Open another local or synced book folder',
                                ),
                                enabled: !state.isBusy,
                                onTap: () => unawaited(cubit.switchVault()),
                              ),
                              const Divider(indent: 56),
                              ListTile(
                                leading: const Icon(Icons.sync_rounded),
                                title: const Text('Scan Vault Now'),
                                subtitle: const Text(
                                  'Detect new, renamed, or updated books',
                                ),
                                enabled: !state.isBusy &&
                                    !state.syncProgress.isScanning &&
                                    state.activeVault != null,
                                onTap: () => unawaited(cubit.syncVault()),
                              ),
                              const Divider(indent: 56),
                              ListTile(
                                leading:
                                    const Icon(Icons.restart_alt_rounded),
                                title: const Text('Rebuild Local Index'),
                                subtitle: const Text(
                                  'Regenerates SQLite cache from .readme/',
                                ),
                                enabled: !state.isBusy &&
                                    state.activeVault != null,
                                onTap: () =>
                                    unawaited(_confirmRebuildIndex(context)),
                              ),
                              const Divider(indent: 56),
                              ListTile(
                                leading:
                                    const Icon(Icons.font_download_outlined),
                                title: const Text('Custom Vault Fonts'),
                                subtitle: Text(
                                  state.customFonts.isEmpty
                                      ? 'Drop .ttf / .otf files into .readme/fonts/'
                                      : '${state.customFonts.length} '
                                          '${state.customFonts.length == 1 ? 'font' : 'fonts'} loaded from .readme/fonts/',
                                ),
                              ),
                              if (Platform.isAndroid) ...[
                                const Divider(indent: 56),
                                SwitchListTile(
                                  secondary: const Icon(
                                    Icons.sd_storage_outlined,
                                  ),
                                  title: const Text('Android Direct Storage'),
                                  subtitle: const Text(
                                    'Use direct filesystem paths instead of SAF on next vault pick',
                                  ),
                                  value: state.useAndroidDirectFs,
                                  onChanged: (value) => unawaited(
                                    cubit.setUseAndroidDirectFs(value),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),

                        // -----------------------------------------------------
                        // App Appearance
                        // -----------------------------------------------------
                        const _SectionHeader(title: 'App Appearance'),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Theme Mode',
                                  style: theme.textTheme.titleSmall,
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: SegmentedButton<AppThemePreference>(
                                    showSelectedIcon: false,
                                    segments: const [
                                      ButtonSegment(
                                        value: AppThemePreference.system,
                                        label: Text('System'),
                                      ),
                                      ButtonSegment(
                                        value: AppThemePreference.light,
                                        label: Text('Light'),
                                      ),
                                      ButtonSegment(
                                        value: AppThemePreference.dark,
                                        label: Text('Dark'),
                                      ),
                                      ButtonSegment(
                                        value: AppThemePreference.oled,
                                        label: Text('OLED'),
                                      ),
                                    ],
                                    selected: {config.appTheme},
                                    onSelectionChanged: (sel) {
                                      if (sel.isEmpty) return;
                                      HapticFeedback.selectionClick();
                                      unawaited(
                                        cubit.updateConfig(
                                          config.copyWith(appTheme: sel.first),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  'Accent Color',
                                  style: theme.textTheme.titleSmall,
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    for (final swatch in _kAccentSwatches)
                                      _AccentSwatchButton(
                                        color: swatch,
                                        selected: ReaderTheme.hexFromColor(
                                              swatch,
                                            ) ==
                                            ReaderTheme.hexFromColor(
                                              currentAccent,
                                            ),
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          unawaited(
                                            cubit.updateConfig(
                                              config.copyWith(
                                                appAccentHex:
                                                    ReaderTheme.hexFromColor(
                                                  swatch,
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ActionChip(
                                      avatar: const Icon(
                                        Icons.palette_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('Custom'),
                                      onPressed: () => unawaited(
                                        _pickCustomAccent(
                                          context,
                                          currentAccent,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),

                        // -----------------------------------------------------
                        // Reading Themes
                        // -----------------------------------------------------
                        const _SectionHeader(title: 'Reading Themes'),
                        Card(
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SwitchListTile(
                                title: const Text(
                                  'Auto-match system Light / Dark',
                                ),
                                subtitle: const Text(
                                  'Switches between day and night reader palettes automatically',
                                ),
                                value: config.autoMatchSystemTheme,
                                onChanged: (value) {
                                  unawaited(
                                    cubit.updateConfig(
                                      config.copyWith(
                                        autoMatchSystemTheme: value,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const Divider(),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Day Reading Theme',
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 10),
                                    _ThemeChipStrip(
                                      themes: allThemes,
                                      selectedId: config.dayThemeId,
                                      onSelected: (id) {
                                        unawaited(
                                          cubit.updateConfig(
                                            config.copyWith(dayThemeId: id),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Night Reading Theme',
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 10),
                                    _ThemeChipStrip(
                                      themes: allThemes,
                                      selectedId: config.nightThemeId,
                                      onSelected: (id) {
                                        unawaited(
                                          cubit.updateConfig(
                                            config.copyWith(nightThemeId: id),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  8,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Custom Themes',
                                        style: theme.textTheme.titleSmall,
                                      ),
                                    ),
                                    TextButton.icon(
                                      onPressed: () => unawaited(
                                        _openCustomThemeEditor(context),
                                      ),
                                      icon: const Icon(
                                        Icons.add_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('New Theme'),
                                    ),
                                  ],
                                ),
                              ),
                              if (config.customThemes.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    16,
                                  ),
                                  child: Text(
                                    'Create your own paper tint, ink, and accent palette.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                )
                              else
                                for (final custom in config.customThemes)
                                  ListTile(
                                    leading: _MiniThemeBadge(theme: custom),
                                    title: Text(custom.name),
                                    subtitle: Text(
                                      '${ReaderTheme.hexFromColor(custom.backgroundColor)} · '
                                      '${custom.isDark ? 'Dark' : 'Light'}',
                                    ),
                                    onTap: () => unawaited(
                                      _openCustomThemeEditor(
                                        context,
                                        initial: custom,
                                      ),
                                    ),
                                    trailing: IconButton(
                                      tooltip: 'Delete ${custom.name}',
                                      onPressed: () => unawaited(
                                        cubit.deleteCustomTheme(custom.id),
                                      ),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                      ),
                                    ),
                                  ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),

                        // -----------------------------------------------------
                        // Reader Defaults
                        // -----------------------------------------------------
                        const _SectionHeader(title: 'Reader Defaults'),
                        Card(
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  16,
                                  16,
                                  4,
                                ),
                                child: Text(
                                  'Reflowable Books',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: colors.primary,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                child: DropdownButtonFormField<String>(
                                  initialValue: fontOptions.contains(
                                    config.reflowable.fontFamily,
                                  )
                                      ? config.reflowable.fontFamily
                                      : fontOptions.first,
                                  decoration: const InputDecoration(
                                    labelText: 'Default Font Family',
                                  ),
                                  items: [
                                    for (final font in fontOptions)
                                      DropdownMenuItem(
                                        value: font,
                                        child: Text(font),
                                      ),
                                  ],
                                  onChanged: (value) {
                                    if (value == null) return;
                                    unawaited(
                                      cubit.updateConfig(
                                        config.copyWith(
                                          reflowable: config.reflowable
                                              .copyWith(fontFamily: value),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              _SliderSettingTile(
                                label: 'Font Size',
                                valueLabel:
                                    '${config.reflowable.fontSize.round()} pt',
                                value: config.reflowable.fontSize.clamp(12, 32),
                                min: 12,
                                max: 32,
                                divisions: 20,
                                onChanged: (value) => unawaited(
                                  cubit.updateConfig(
                                    config.copyWith(
                                      reflowable: config.reflowable.copyWith(
                                        fontSize: value.roundToDouble(),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              _SliderSettingTile(
                                label: 'Line Height',
                                valueLabel: config.reflowable.lineHeight
                                    .toStringAsFixed(2),
                                value:
                                    config.reflowable.lineHeight.clamp(1.2, 2.2),
                                min: 1.2,
                                max: 2.2,
                                divisions: 20,
                                onChanged: (value) => unawaited(
                                  cubit.updateConfig(
                                    config.copyWith(
                                      reflowable: config.reflowable.copyWith(
                                        lineHeight:
                                            (value * 20).roundToDouble() / 20,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  4,
                                  16,
                                  16,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Flow Mode',
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      width: double.infinity,
                                      child: SegmentedButton<ScrollFlowMode>(
                                        showSelectedIcon: false,
                                        segments: const [
                                          ButtonSegment(
                                            value: ScrollFlowMode.paginated,
                                            label: Text('Paginated'),
                                          ),
                                          ButtonSegment(
                                            value: ScrollFlowMode.scrolled,
                                            label: Text('Scrolled'),
                                          ),
                                        ],
                                        selected: {config.reflowable.flowMode},
                                        onSelectionChanged: (sel) {
                                          if (sel.isEmpty) return;
                                          HapticFeedback.selectionClick();
                                          unawaited(
                                            cubit.updateConfig(
                                              config.copyWith(
                                                reflowable: config.reflowable
                                                    .copyWith(
                                                  flowMode: sel.first,
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  16,
                                  16,
                                  8,
                                ),
                                child: Text(
                                  'PDF Viewer',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: colors.primary,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Color Mode',
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        for (final mode in PdfThemeMode.values)
                                          ChoiceChip(
                                            label: Text(_pdfThemeLabel(mode)),
                                            selected:
                                                config.pdf.themeMode == mode,
                                            onSelected: (_) {
                                              HapticFeedback.selectionClick();
                                              unawaited(
                                                cubit.updateConfig(
                                                  config.copyWith(
                                                    pdf: config.pdf.copyWith(
                                                      themeMode: mode,
                                                    ),
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      'Layout',
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      width: double.infinity,
                                      child: SegmentedButton<PdfLayoutMode>(
                                        showSelectedIcon: false,
                                        segments: const [
                                          ButtonSegment(
                                            value: PdfLayoutMode.vertical,
                                            label: Text('Vertical'),
                                          ),
                                          ButtonSegment(
                                            value: PdfLayoutMode.horizontal,
                                            label: Text('Horizontal'),
                                          ),
                                          ButtonSegment(
                                            value: PdfLayoutMode.facing,
                                            label: Text('Facing'),
                                          ),
                                        ],
                                        selected: {config.pdf.layoutMode},
                                        onSelectionChanged: (sel) {
                                          if (sel.isEmpty) return;
                                          HapticFeedback.selectionClick();
                                          unawaited(
                                            cubit.updateConfig(
                                              config.copyWith(
                                                pdf: config.pdf.copyWith(
                                                  layoutMode: sel.first,
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              SwitchListTile(
                                title: const Text('Auto-Crop Margins'),
                                subtitle: const Text(
                                  'Trim excess white borders on PDF pages',
                                ),
                                value: config.pdf.autoCropMargins,
                                onChanged: (value) => unawaited(
                                  cubit.updateConfig(
                                    config.copyWith(
                                      pdf: config.pdf.copyWith(
                                        autoCropMargins: value,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              SwitchListTile(
                                title: const Text('Text Reflow Mode'),
                                subtitle: const Text(
                                  'Reflow extracted PDF text for small screens',
                                ),
                                value: config.pdf.reflowMode,
                                onChanged: (value) => unawaited(
                                  cubit.updateConfig(
                                    config.copyWith(
                                      pdf: config.pdf.copyWith(
                                        reflowMode: value,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const Divider(),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  16,
                                  16,
                                  8,
                                ),
                                child: Text(
                                  'Comics & Manga (CBZ)',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: colors.primary,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final mode in ComicReadingMode.values)
                                      ChoiceChip(
                                        label: Text(_comicModeLabel(mode)),
                                        selected:
                                            config.comic.readingMode == mode,
                                        onSelected: (_) {
                                          HapticFeedback.selectionClick();
                                          unawaited(
                                            cubit.updateConfig(
                                              config.copyWith(
                                                comic: config.comic.copyWith(
                                                  readingMode: mode,
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                  ],
                                ),
                              ),
                              _SliderSettingTile(
                                label: 'Night Dimming',
                                valueLabel:
                                    '${(config.comic.nightDimming * 100).round()}%',
                                value:
                                    config.comic.nightDimming.clamp(0.0, 0.7),
                                min: 0.0,
                                max: 0.7,
                                divisions: 14,
                                onChanged: (value) => unawaited(
                                  cubit.updateConfig(
                                    config.copyWith(
                                      comic: config.comic.copyWith(
                                        nightDimming: value,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const Divider(),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  16,
                                  16,
                                  8,
                                ),
                                child: Text(
                                  'Controls & Display',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: colors.primary,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  8,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Tap Zones',
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      width: double.infinity,
                                      child: SegmentedButton<TapZoneMode>(
                                        showSelectedIcon: false,
                                        segments: const [
                                          ButtonSegment(
                                            value: TapZoneMode.standard,
                                            label: Text('Standard'),
                                          ),
                                          ButtonSegment(
                                            value: TapZoneMode.leftHanded,
                                            label: Text('Left-Handed'),
                                          ),
                                          ButtonSegment(
                                            value: TapZoneMode.disabled,
                                            label: Text('Off'),
                                          ),
                                        ],
                                        selected: {config.tapZoneMode},
                                        onSelectionChanged: (sel) {
                                          if (sel.isEmpty) return;
                                          HapticFeedback.selectionClick();
                                          unawaited(
                                            cubit.updateConfig(
                                              config.copyWith(
                                                tapZoneMode: sel.first,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SwitchListTile(
                                title: const Text('Volume Keys Turn Pages'),
                                value: config.volumeKeysEnabled,
                                onChanged: (value) => unawaited(
                                  cubit.updateConfig(
                                    config.copyWith(volumeKeysEnabled: value),
                                  ),
                                ),
                              ),
                              SwitchListTile(
                                title: const Text('Keep Screen Awake'),
                                value: config.keepScreenAwake,
                                onChanged: (value) => unawaited(
                                  cubit.updateConfig(
                                    config.copyWith(keepScreenAwake: value),
                                  ),
                                ),
                              ),
                              SwitchListTile(
                                title: const Text('Show Header & Footer'),
                                subtitle: const Text(
                                  'Chapter title, clock, and progress bar',
                                ),
                                value: config.showHeaderFooter,
                                onChanged: (value) => unawaited(
                                  cubit.updateConfig(
                                    config.copyWith(showHeaderFooter: value),
                                  ),
                                ),
                              ),
                              SwitchListTile(
                                title: const Text('Reading Ruler'),
                                subtitle: const Text(
                                  'Subtle focus band to guide your eyes across lines',
                                ),
                                value: config.readingRulerEnabled,
                                onChanged: (value) => unawaited(
                                  cubit.updateConfig(
                                    config.copyWith(readingRulerEnabled: value),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),

                        // -----------------------------------------------------
                        // Reading Goals & Tracking
                        // -----------------------------------------------------
                        const _SectionHeader(title: 'Reading Goals & Tracking'),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _SliderSettingTile(
                                  label: 'Daily Reading Goal',
                                  valueLabel:
                                      '${config.goals.dailyMinutesTarget} min',
                                  value: config.goals.dailyMinutesTarget
                                      .toDouble()
                                      .clamp(5, 180),
                                  min: 5,
                                  max: 180,
                                  divisions: 35,
                                  onChanged: (value) => unawaited(
                                    cubit.updateConfig(
                                      config.copyWith(
                                        goals: config.goals.copyWith(
                                          dailyMinutesTarget: value.round(),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                _SliderSettingTile(
                                  label: 'Yearly Books Goal',
                                  valueLabel:
                                      '${config.goals.yearlyBooksTarget} books',
                                  value: config.goals.yearlyBooksTarget
                                      .toDouble()
                                      .clamp(1, 100),
                                  min: 1,
                                  max: 100,
                                  divisions: 99,
                                  onChanged: (value) => unawaited(
                                    cubit.updateConfig(
                                      config.copyWith(
                                        goals: config.goals.copyWith(
                                          yearlyBooksTarget: value.round(),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                _SliderSettingTile(
                                  label: 'Reading Speed Estimate',
                                  valueLabel:
                                      '${config.goals.readingSpeedWpm} WPM',
                                  value: config.goals.readingSpeedWpm
                                      .toDouble()
                                      .clamp(120, 450),
                                  min: 120,
                                  max: 450,
                                  divisions: 33,
                                  onChanged: (value) => unawaited(
                                    cubit.updateConfig(
                                      config.copyWith(
                                        goals: config.goals.copyWith(
                                          readingSpeedWpm: value.round(),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    8,
                                    16,
                                    12,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Idle Pause Timeout',
                                        style: theme.textTheme.bodyMedium,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Automatically pauses reading session timer when inactive',
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: colors.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          for (final sec
                                              in _kIdleTimeoutOptions)
                                            ChoiceChip(
                                              label: Text('${sec}s'),
                                              selected:
                                                  config.idleTimeoutSeconds ==
                                                      sec,
                                              onSelected: (_) {
                                                HapticFeedback.selectionClick();
                                                unawaited(
                                                  cubit.updateConfig(
                                                    config.copyWith(
                                                      idleTimeoutSeconds: sec,
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),

                        // -----------------------------------------------------
                        // About
                        // -----------------------------------------------------
                        const _SectionHeader(title: 'About'),
                        const Card(
                          child: Column(
                            children: [
                              ListTile(
                                leading: Icon(Icons.menu_book_rounded),
                                title: Text('ReadMe'),
                                subtitle: Text('Version 2.0.0'),
                              ),
                              Divider(indent: 56),
                              ListTile(
                                leading: Icon(Icons.inventory_2_outlined),
                                title: Text('Portable .readme/ Vault'),
                                subtitle: Text(
                                  'All settings, highlights, bookmarks, covers, '
                                  'and session logs live as plain JSON/JSONL '
                                  'inside your book folder — ready to sync '
                                  'with Syncthing, Git, or iCloud Drive.',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static String _pdfThemeLabel(PdfThemeMode mode) => switch (mode) {
        PdfThemeMode.smartTint => 'Smart Tint',
        PdfThemeMode.duotoneScan => 'Duotone',
        PdfThemeMode.highContrastInvert => 'High Contrast',
        PdfThemeMode.original => 'Original',
      };

  static String _comicModeLabel(ComicReadingMode mode) => switch (mode) {
        ComicReadingMode.ltr => 'LTR',
        ComicReadingMode.rtl => 'RTL Manga',
        ComicReadingMode.webtoon => 'Webtoon',
        ComicReadingMode.spread => 'Spread',
      };
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          letterSpacing: 0.7,
        ),
      ),
    );
  }
}

class _SliderSettingTile extends StatelessWidget {
  const _SliderSettingTile({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label, style: theme.textTheme.bodyMedium),
              ),
              Text(
                valueLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _AccentSwatchButton extends StatelessWidget {
  const _AccentSwatchButton({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Accent color ${ReaderTheme.hexFromColor(color)}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? outline : Colors.transparent,
                  width: 2.4,
                ),
              ),
              child: selected
                  ? const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeChipStrip extends StatelessWidget {
  const _ThemeChipStrip({
    required this.themes,
    required this.selectedId,
    required this.onSelected,
  });

  final List<ReaderTheme> themes;
  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final preset in themes)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              HapticFeedback.selectionClick();
              onSelected(preset.id);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: preset.backgroundColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: preset.id == selectedId
                      ? colors.primary
                      : colors.outlineVariant,
                  width: preset.id == selectedId ? 2.2 : 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Aa',
                    style: TextStyle(
                      fontFamily: 'Serif',
                      fontWeight: FontWeight.w700,
                      color: preset.foregroundColor,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    preset.name,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: preset.id == selectedId
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: preset.foregroundColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _MiniThemeBadge extends StatelessWidget {
  const _MiniThemeBadge({required this.theme});

  final ReaderTheme theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: theme.backgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.accentColor, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        'Aa',
        style: TextStyle(
          fontFamily: 'Serif',
          fontWeight: FontWeight.w700,
          color: theme.foregroundColor,
        ),
      ),
    );
  }
}

class _CustomThemeDialog extends StatefulWidget {
  const _CustomThemeDialog({this.initial});

  final ReaderTheme? initial;

  @override
  State<_CustomThemeDialog> createState() => _CustomThemeDialogState();
}

class _CustomThemeDialogState extends State<_CustomThemeDialog> {
  static const Uuid _uuid = Uuid();

  late final TextEditingController _nameController;
  late Color _background;
  late Color _foreground;
  late Color _accent;
  late bool _isDark;
  late double _imageDimming;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _nameController = TextEditingController(
      text: initial?.name ?? 'My Theme',
    );
    _background = initial?.backgroundColor ?? const Color(0xFFF6F1E6);
    _foreground = initial?.foregroundColor ?? const Color(0xFF23201C);
    _accent = initial?.accentColor ?? const Color(0xFF2B6CB0);
    _isDark = initial?.isDark ?? false;
    _imageDimming = initial?.imageDimming ?? 0.0;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickColor({
    required String title,
    required Color current,
    required ValueChanged<Color> onPicked,
  }) async {
    var draft = current;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: draft,
            onColorChanged: (color) => draft = color,
            enableAlpha: false,
            displayThumbColor: true,
            portraitOnly: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Select'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() => onPicked(draft));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.initial == null ? 'New Custom Theme' : 'Edit Custom Theme',
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 340,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Live preview swatch.
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _accent, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chapter I · Preview',
                      style: TextStyle(
                        fontFamily: 'Serif',
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: _accent,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'It was the best of times, it was a quiet evening with a good book.',
                      style: TextStyle(
                        fontFamily: 'Serif',
                        fontSize: 13.5,
                        height: 1.45,
                        color: _foreground,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Theme Name'),
              ),
              const SizedBox(height: 12),
              _ColorPickerRow(
                label: 'Paper Background',
                color: _background,
                onTap: () => unawaited(
                  _pickColor(
                    title: 'Paper Background',
                    current: _background,
                    onPicked: (c) {
                      _background = c;
                      _isDark = ThemeData.estimateBrightnessForColor(c) ==
                          Brightness.dark;
                    },
                  ),
                ),
              ),
              _ColorPickerRow(
                label: 'Ink Foreground',
                color: _foreground,
                onTap: () => unawaited(
                  _pickColor(
                    title: 'Ink Foreground',
                    current: _foreground,
                    onPicked: (c) => _foreground = c,
                  ),
                ),
              ),
              _ColorPickerRow(
                label: 'Accent Highlight',
                color: _accent,
                onTap: () => unawaited(
                  _pickColor(
                    title: 'Accent Highlight',
                    current: _accent,
                    onPicked: (c) => _accent = c,
                  ),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Dark Theme'),
                value: _isDark,
                onChanged: (value) => setState(() => _isDark = value),
              ),
              if (_isDark)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Image Dimming: ${(_imageDimming * 100).round()}%',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Slider(
                      value: _imageDimming,
                      min: 0.0,
                      max: 0.5,
                      divisions: 10,
                      onChanged: (value) =>
                          setState(() => _imageDimming = value),
                    ),
                  ],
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
            final name = _nameController.text.trim().isEmpty
                ? 'Custom Theme'
                : _nameController.text.trim();
            final theme = ReaderTheme(
              id: widget.initial?.id ?? 'custom_${_uuid.v4()}',
              name: name,
              backgroundColor: _background,
              foregroundColor: _foreground,
              accentColor: _accent,
              isDark: _isDark,
              imageDimming: _isDark ? _imageDimming : 0.0,
              isCustom: true,
            );
            Navigator.of(context).pop(theme);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _ColorPickerRow extends StatelessWidget {
  const _ColorPickerRow({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text(ReaderTheme.hexFromColor(color)),
      trailing: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
          ),
        ),
      ),
      onTap: onTap,
    );
  }
}
