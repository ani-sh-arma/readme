import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:readme/app/router.dart';
import 'package:readme/app/theme/app_theme.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reader_theme.dart';
import 'package:readme/data/repositories/vault_repository.dart';

/// Root ReadMe application widget.
///
/// Owns or accepts a [VaultRepository], restores the last opened vault once on
/// startup, and reacts live to theme/accent changes stored in `<Vault>/.readme/config.json`.
class ReadMeApp extends StatefulWidget {
  const ReadMeApp({
    super.key,
    this.vaultRepository,
    this.skipInitialize = false,
  });

  /// Optional injected repository for testing.
  final VaultRepository? vaultRepository;

  /// When true, skips asynchronous [VaultRepository.initialize] (used when a
  /// test pre-opens a vault directly).
  final bool skipInitialize;

  @override
  State<ReadMeApp> createState() => _ReadMeAppState();
}

class _ReadMeAppState extends State<ReadMeApp> {
  late final VaultRepository _vaultRepo;
  late final bool _ownsRepository;
  late final VaultRouterRefreshListenable _routerRefresh;
  late final GoRouter _router;
  StreamSubscription<GlobalReaderConfig>? _configSub;

  GlobalReaderConfig _config = GlobalReaderConfig.defaults();
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _ownsRepository = widget.vaultRepository == null;
    _vaultRepo = widget.vaultRepository ?? VaultRepository();
    _config = _vaultRepo.currentConfig;
    _routerRefresh = VaultRouterRefreshListenable(_vaultRepo);
    _router = createAppRouter(
      vaultRepo: _vaultRepo,
      refreshListenable: _routerRefresh,
    );

    _configSub = _vaultRepo.watchConfig().listen((cfg) {
      if (!mounted) return;
      if (cfg.appTheme != _config.appTheme ||
          cfg.appAccentHex != _config.appAccentHex) {
        setState(() => _config = cfg);
      } else {
        _config = cfg;
      }
    });

    if (widget.skipInitialize) {
      _initialized = true;
    } else {
      _bootstrap();
    }
  }

  Future<void> _bootstrap() async {
    try {
      await _vaultRepo.initialize();
    } catch (_) {
      // Allow router to guide user to onboarding if vault restoration fails.
    }
    if (!mounted) return;
    setState(() {
      _config = _vaultRepo.currentConfig;
      _initialized = true;
    });
  }

  @override
  void dispose() {
    _configSub?.cancel();
    _router.dispose();
    _routerRefresh.dispose();
    if (_ownsRepository) {
      _vaultRepo.dispose();
    }
    super.dispose();
  }

  ThemeMode _resolveThemeMode(AppThemePreference pref) {
    return switch (pref) {
      AppThemePreference.system => ThemeMode.system,
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.dark => ThemeMode.dark,
      AppThemePreference.oled => ThemeMode.dark,
    };
  }

  @override
  Widget build(BuildContext context) {
    final accent = ReaderTheme.colorFromHex(
      _config.appAccentHex,
      fallback: const Color(0xFF8B5E3C),
    );
    final lightTheme = AppTheme.light(accent: accent);
    final darkTheme = _config.appTheme == AppThemePreference.oled
        ? AppTheme.oled(accent: accent)
        : AppTheme.dark(accent: accent);
    final themeMode = _resolveThemeMode(_config.appTheme);

    if (!_initialized) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'ReadMe',
        theme: lightTheme,
        darkTheme: darkTheme,
        themeMode: themeMode,
        home: const _BootstrapSplash(),
      );
    }

    return RepositoryProvider<VaultRepository>.value(
      value: _vaultRepo,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'ReadMe',
        theme: lightTheme,
        darkTheme: darkTheme,
        themeMode: themeMode,
        routerConfig: _router,
      ),
    );
  }
}

class _BootstrapSplash extends StatelessWidget {
  const _BootstrapSplash();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_rounded, size: 48, color: cs.primary),
            const SizedBox(height: 16),
            Text(
              'ReadMe',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 20),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
