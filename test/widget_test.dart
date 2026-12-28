import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:readme/app/app.dart';
import 'package:readme/data/index/index_database.dart';
import 'package:readme/data/repositories/vault_repository.dart';
import 'package:readme/data/vault/vault_handle.dart';

void main() {
  testWidgets('ReadMeApp shows onboarding when no vault is configured', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = IndexDatabase.forTesting(NativeDatabase.memory());
    final repo = VaultRepository(
      database: db,
      devicePrefs: DevicePrefsService(prefs: prefs),
    );
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      ReadMeApp(vaultRepository: repo, skipInitialize: true),
    );
    await tester.pumpAndSettle();

    expect(find.text('Select Vault Folder'), findsOneWidget);
  });
}
