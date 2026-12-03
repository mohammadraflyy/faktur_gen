import 'package:flutter_test/flutter_test.dart';
import 'package:faktur_gen/services/settings_service.dart';

void main() {
  final today = DateTime(2026, 12, 4);

  test('first number of the day is 001', () {
    expect(SettingsService.nextNumber('INV', [], today), 'INV-20261204-001');
  });

  test('continues from the highest, not the count', () {
    final used = ['INV-20261204-001', 'INV-20261204-007', 'INV-20261204-003'];
    expect(SettingsService.nextNumber('INV', used, today), 'INV-20261204-008');
  });

  test('ignores other days, other prefixes and hand-typed numbers', () {
    final used = [
      'INV-20261203-009',
      'STR-20261204-005',
      'INV-20261204-abc',
      'Faktur 12',
    ];
    expect(SettingsService.nextNumber('INV', used, today), 'INV-20261204-001');
  });

  test('grows past three digits', () {
    expect(SettingsService.nextNumber('INV', ['INV-20261204-999'], today),
        'INV-20261204-1000');
  });
}
