import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:readme/app/app.dart';
import 'package:readme/data/index/index_database.dart';
import 'package:readme/data/repositories/vault_repository.dart';
import 'package:readme/data/vault/vault_handle.dart';
import 'package:readme/features/onboarding/view/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<({Directory tempDir, VaultRepository repo})> _createTestVault() async {
  SharedPreferences.setMockInitialValues({});
  final tempDir = await Directory.systemTemp.createTemp('readme_shell_test_');

  final sciFiDir = Directory(p.join(tempDir.path, 'Sci-Fi'));
  await sciFiDir.create(recursive: true);
  await File(p.join(sciFiDir.path, 'Dune.txt')).writeAsString(
    'A beginning is the time for taking the most delicate care.',
  );

  final notesDir = Directory(p.join(tempDir.path, 'Notes'));
  await notesDir.create(recursive: true);
  await File(p.join(notesDir.path, 'Guide.md')).writeAsString(
    '# Guide\n\nWelcome to the portable vault.',
  );

  final db = IndexDatabase.forTesting(NativeDatabase.memory());
  final repo = VaultRepository(database: db, enableWatcher: false);
  await repo.openVault(
    VaultHandle(
      backend: VaultBackend.io,
      uriOrPath: tempDir.path,
      displayName: 'Test Vault',
    ),
    persist: false,
  );

  return (tempDir: tempDir, repo: repo);
}

Future<void> _pumpFrames(WidgetTester tester, {int count = 6}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _unmountTree(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  // Drain Drift StreamQueryStore cleanup timers & debounced cubit timers.
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  late Directory tempDir;
  late VaultRepository repo;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() async {
    final created = await _createTestVault();
    tempDir = created.tempDir;
    repo = created.repo;
  });

  tearDown(() async {
    await repo.dispose().timeout(const Duration(seconds: 3), onTimeout: () {});
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets(
      'Mobile 360x740 renders NavigationBar and navigates all 4 tabs cleanly',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(360, 740);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ReadMeApp(vaultRepository: repo, skipInitialize: true),
    );
    await _pumpFrames(tester, count: 10);

    expect(tester.takeException(), isNull);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    final navBar = find.byType(NavigationBar);
    expect(
      find.descendant(of: navBar, matching: find.text('Library')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: navBar, matching: find.text('Vault')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: navBar, matching: find.text('Insights')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: navBar, matching: find.text('Settings')),
      findsOneWidget,
    );

    expect(find.textContaining('Dune'), findsWidgets);
    expect(find.textContaining('Guide'), findsWidgets);

    for (final tab in ['Vault', 'Insights', 'Settings', 'Library']) {
      await tester.tap(find.descendant(of: navBar, matching: find.text(tab)));
      await _pumpFrames(tester, count: 8);
      expect(
        tester.takeException(),
        isNull,
        reason: 'Tab $tab threw an exception or overflowed at 360x740',
      );
    }

    await _unmountTree(tester);
  });

  testWidgets('Tablet 1024x768 renders NavigationRail without layout errors',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1024, 768);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ReadMeApp(vaultRepository: repo, skipInitialize: true),
    );
    await _pumpFrames(tester, count: 10);

    expect(tester.takeException(), isNull);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    final rail = find.byType(NavigationRail);
    expect(
      find.descendant(of: rail, matching: find.text('Library')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: rail, matching: find.text('Vault')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: rail, matching: find.text('Insights')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: rail, matching: find.text('Settings')),
      findsOneWidget,
    );

    await _unmountTree(tester);
  });

  testWidgets('200% text scale renders OnboardingScreen and ReadMeApp cleanly',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(360, 740);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(360, 740),
            textScaler: TextScaler.linear(2.0),
          ),
          child: OnboardingScreen(),
        ),
      ),
    );
    await _pumpFrames(tester, count: 6);
    expect(tester.takeException(), isNull);
    expect(find.text('ReadMe'), findsOneWidget);
    expect(find.text('Select Vault Folder'), findsOneWidget);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 740),
          textScaler: TextScaler.linear(2.0),
        ),
        child: ReadMeApp(vaultRepository: repo, skipInitialize: true),
      ),
    );
    await _pumpFrames(tester, count: 10);
    expect(tester.takeException(), isNull);
    expect(find.byType(NavigationBar), findsOneWidget);

    await _unmountTree(tester);
  });
}
