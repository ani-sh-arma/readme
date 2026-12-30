import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reader_theme.dart';
import 'package:readme/data/repositories/vault_repository.dart';
import 'package:readme/data/vault/vault_handle.dart';
import 'package:readme/data/vault/vault_sync_service.dart';

/// Immutable state rendered by [SettingsScreen].
class SettingsState extends Equatable {
  const SettingsState({
    required this.config,
    this.syncProgress = const VaultSyncProgress(),
    this.activeVault,
    this.customFonts = const {},
    this.useAndroidDirectFs = false,
    this.isBusy = false,
    this.statusMessage,
    this.errorMessage,
  });

  final GlobalReaderConfig config;
  final VaultSyncProgress syncProgress;
  final VaultHandle? activeVault;
  final Map<String, String> customFonts;
  final bool useAndroidDirectFs;
  final bool isBusy;
  final String? statusMessage;
  final String? errorMessage;

  SettingsState copyWith({
    GlobalReaderConfig? config,
    VaultSyncProgress? syncProgress,
    VaultHandle? activeVault,
    bool clearActiveVault = false,
    Map<String, String>? customFonts,
    bool? useAndroidDirectFs,
    bool? isBusy,
    String? statusMessage,
    bool clearStatus = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SettingsState(
      config: config ?? this.config,
      syncProgress: syncProgress ?? this.syncProgress,
      activeVault:
          clearActiveVault ? null : (activeVault ?? this.activeVault),
      customFonts: customFonts ?? this.customFonts,
      useAndroidDirectFs: useAndroidDirectFs ?? this.useAndroidDirectFs,
      isBusy: isBusy ?? this.isBusy,
      statusMessage:
          clearStatus ? null : (statusMessage ?? this.statusMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        config,
        syncProgress,
        activeVault,
        customFonts,
        useAndroidDirectFs,
        isBusy,
        statusMessage,
        errorMessage,
      ];
}

/// Manages global vault-backed reader settings, custom themes, fonts, and
/// vault maintenance actions.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({required this._vaultRepo})
      : super(
          SettingsState(
            config: _vaultRepo.currentConfig,
            syncProgress: _vaultRepo.currentSyncProgress,
            activeVault: _vaultRepo.activeVaultHandle,
          ),
        ) {
    _startListening();
    unawaited(_loadDeviceState());
  }

  final VaultRepository _vaultRepo;

  StreamSubscription<GlobalReaderConfig>? _configSub;
  StreamSubscription<VaultSyncProgress>? _syncSub;
  StreamSubscription<VaultHandle?>? _vaultSub;

  void _startListening() {
    _configSub = _vaultRepo.watchConfig().listen((config) {
      if (!isClosed) emit(state.copyWith(config: config));
    });

    _syncSub = _vaultRepo.watchSyncProgress().listen((progress) {
      if (!isClosed) emit(state.copyWith(syncProgress: progress));
    });

    _vaultSub = _vaultRepo.watchActiveVault().listen((vault) {
      if (isClosed) return;
      emit(
        state.copyWith(
          activeVault: vault,
          clearActiveVault: vault == null,
        ),
      );
      unawaited(_refreshFonts());
    });
  }

  Future<void> _loadDeviceState() async {
    final directFs = await _vaultRepo.devicePrefs.getUseAndroidDirectFs();
    final fonts = await _vaultRepo.listCustomFonts();
    if (isClosed) return;
    emit(
      state.copyWith(
        useAndroidDirectFs: directFs,
        customFonts: fonts,
      ),
    );
  }

  Future<void> _refreshFonts() async {
    final fonts = await _vaultRepo.listCustomFonts();
    if (!isClosed) {
      emit(state.copyWith(customFonts: fonts));
    }
  }

  Future<void> updateConfig(GlobalReaderConfig config) async {
    emit(state.copyWith(config: config, clearError: true));
    try {
      await _vaultRepo.updateConfig(config);
    } catch (error) {
      if (!isClosed) {
        emit(state.copyWith(errorMessage: 'Failed to save setting: $error'));
      }
    }
  }

  Future<void> switchVault() async {
    if (state.isBusy) return;
    emit(state.copyWith(isBusy: true, clearError: true, clearStatus: true));
    try {
      final picked = await _vaultRepo.pickAndOpenVault();
      if (isClosed) return;
      if (picked != null) {
        await _refreshFonts();
        if (!isClosed) {
          emit(
            state.copyWith(
              isBusy: false,
              activeVault: picked,
              statusMessage: 'Switched to "${picked.displayName}".',
            ),
          );
        }
      } else {
        emit(state.copyWith(isBusy: false));
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isBusy: false,
            errorMessage: 'Could not open vault: $error',
          ),
        );
      }
    }
  }

  Future<void> syncVault() async {
    if (state.isBusy || state.syncProgress.isScanning) return;
    emit(state.copyWith(isBusy: true, clearError: true, clearStatus: true));
    try {
      await _vaultRepo.syncNow();
      await _refreshFonts();
      if (!isClosed) {
        emit(
          state.copyWith(
            isBusy: false,
            statusMessage: 'Vault scan complete.',
          ),
        );
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isBusy: false,
            errorMessage: 'Vault scan failed: $error',
          ),
        );
      }
    }
  }

  Future<void> rebuildIndex() async {
    if (state.isBusy) return;
    emit(state.copyWith(isBusy: true, clearError: true, clearStatus: true));
    try {
      await _vaultRepo.rebuildIndex();
      await _refreshFonts();
      if (!isClosed) {
        emit(
          state.copyWith(
            isBusy: false,
            statusMessage: 'Local index rebuilt from vault.',
          ),
        );
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isBusy: false,
            errorMessage: 'Failed to rebuild index: $error',
          ),
        );
      }
    }
  }

  Future<void> setUseAndroidDirectFs(bool value) async {
    await _vaultRepo.devicePrefs.setUseAndroidDirectFs(value);
    if (!isClosed) {
      emit(
        state.copyWith(
          useAndroidDirectFs: value,
          statusMessage: value
              ? 'Direct storage enabled for next vault selection.'
              : 'Android SAF mode will be used for next vault selection.',
        ),
      );
    }
  }

  Future<void> saveCustomTheme(ReaderTheme theme) async {
    final existing = state.config.customThemes;
    final nextThemes = <ReaderTheme>[
      for (final item in existing)
        if (item.id != theme.id) item,
      theme.copyWith(isCustom: true),
    ];
    await updateConfig(state.config.copyWith(customThemes: nextThemes));
    if (!isClosed) {
      emit(state.copyWith(statusMessage: 'Saved theme "${theme.name}".'));
    }
  }

  Future<void> deleteCustomTheme(String id) async {
    final existing = state.config.customThemes;
    final nextThemes = existing
        .where((theme) => theme.id != id)
        .toList(growable: false);
    final config = state.config;
    final updated = config.copyWith(
      customThemes: nextThemes,
      dayThemeId:
          config.dayThemeId == id ? ReaderTheme.paperLight.id : config.dayThemeId,
      nightThemeId: config.nightThemeId == id
          ? ReaderTheme.slateDark.id
          : config.nightThemeId,
      reflowable: config.reflowable.themeId == id
          ? config.reflowable.copyWith(themeId: ReaderTheme.paperLight.id)
          : config.reflowable,
      pdf: config.pdf.themeId == id
          ? config.pdf.copyWith(themeId: ReaderTheme.paperLight.id)
          : config.pdf,
    );
    await updateConfig(updated);
    if (!isClosed) {
      emit(state.copyWith(statusMessage: 'Custom theme removed.'));
    }
  }

  void clearFeedback() {
    if (state.statusMessage != null || state.errorMessage != null) {
      emit(state.copyWith(clearStatus: true, clearError: true));
    }
  }

  @override
  Future<void> close() async {
    await _configSub?.cancel();
    await _syncSub?.cancel();
    await _vaultSub?.cancel();
    return super.close();
  }
}
