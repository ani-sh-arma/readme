import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:readme/data/repositories/vault_repository.dart';

/// Editorial onboarding screen guiding first-time users to connect a portable
/// vault folder containing their ebooks, comics, and `.readme/` metadata.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _isOpening = false;
  bool _useDirectFs = false;
  String? _errorMessage;

  Future<void> _selectVault() async {
    setState(() {
      _isOpening = true;
      _errorMessage = null;
    });

    try {
      final repo = context.read<VaultRepository>();
      if (Platform.isAndroid) {
        await repo.devicePrefs.setUseAndroidDirectFs(_useDirectFs);
      }
      final handle = await repo.pickAndOpenVault(
        preferDirectFs: Platform.isAndroid ? _useDirectFs : null,
      );
      if (!mounted) return;
      if (handle == null) {
        setState(() => _isOpening = false);
        return;
      }
      HapticFeedback.lightImpact();
      context.go('/');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isOpening = false;
        _errorMessage =
            'Could not access the selected folder. Please check storage '
            'permissions and try again.\n($error)';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        Icons.auto_stories_rounded,
                        size: 30,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'ReadMe',
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontFamily: 'Serif',
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.0,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'A calm, portable library that lives right inside a folder '
                    'you own — ready for every book, comic, and late-night '
                    'reading session.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 30),
                  const _ValuePropTile(
                    icon: Icons.folder_copy_outlined,
                    title: 'Folder-as-Vault portability',
                    subtitle:
                        'Books, covers, highlights, and reading positions stay '
                        'together in one plain folder you can sync anywhere.',
                  ),
                  const SizedBox(height: 16),
                  const _ValuePropTile(
                    icon: Icons.dark_mode_outlined,
                    title: 'Universal dark mode for EPUB & PDF',
                    subtitle:
                        'Smart tinting, duotone scans, and OLED-ready palettes '
                        'keep every page gentle on your eyes.',
                  ),
                  const SizedBox(height: 16),
                  const _ValuePropTile(
                    icon: Icons.insights_outlined,
                    title: 'Rich reading tracking',
                    subtitle:
                        'Log sessions, monitor streaks, estimate time left, '
                        'and export your notes as clean Markdown.',
                  ),
                  const SizedBox(height: 32),
                  if (_errorMessage != null) ...[
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.errorContainer.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: colors.error.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: 20,
                              color: colors.error,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onErrorContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: FilledButton.icon(
                      onPressed: _isOpening ? null : _selectVault,
                      icon: _isOpening
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: colors.onPrimary,
                              ),
                            )
                          : const Icon(Icons.folder_open_rounded),
                      label: Text(
                        _isOpening
                            ? 'Opening Vault…'
                            : 'Select Vault Folder',
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Pick any existing ebook folder or an empty folder to start '
                    'fresh. Your files are never locked into a proprietary database.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  if (Platform.isAndroid) ...[
                    const SizedBox(height: 20),
                    Theme(
                      data: theme.copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: const EdgeInsets.symmetric(horizontal: 4),
                        childrenPadding: const EdgeInsets.only(bottom: 8),
                        leading: Icon(
                          Icons.tune_rounded,
                          size: 18,
                          color: colors.onSurfaceVariant,
                        ),
                        title: Text(
                          'Advanced storage options',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        children: [
                          SwitchListTile.adaptive(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 4),
                            title: const Text('Use Direct Storage Access'),
                            subtitle: const Text(
                              'Faster scanning for local or sideloaded builds. '
                              'Leave off for default Play-safe folder access.',
                            ),
                            value: _useDirectFs,
                            onChanged: _isOpening
                                ? null
                                : (value) =>
                                    setState(() => _useDirectFs = value),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ValuePropTile extends StatelessWidget {
  const _ValuePropTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: colors.primary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
