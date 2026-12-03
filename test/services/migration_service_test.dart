import 'package:faktur_gen/services/migration_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('otherAccountFlags lists only flags of other accounts', () async {
    SharedPreferences.setMockInitialValues({
      MigrationService.flagKey('me'): true,
      MigrationService.flagKey('old'): true,
      's_history': '[]',
    });
    final prefs = await SharedPreferences.getInstance();
    expect(MigrationService.otherAccountFlags(prefs, 'me'),
        [MigrationService.flagKey('old')]);
    expect(MigrationService.otherAccountFlags(prefs, 'old'),
        [MigrationService.flagKey('me')]);
  });
}
