import 'package:flutter_test/flutter_test.dart';
import 'package:faktur_gen/services/settings_service.dart';

void main() {
  const head = 'INV-20261204-';

  test('first number of the day is 001', () {
    expect(SettingsService.nextNumber(head, []), 'INV-20261204-001');
  });

  test('continues from the highest, not the count', () {
    final used = ['INV-20261204-001', 'INV-20261204-007', 'INV-20261204-003'];
    expect(SettingsService.nextNumber(head, used), 'INV-20261204-008');
  });

  test('ignores other days, other prefixes and hand-typed numbers', () {
    final used = [
      'INV-20261203-009',
      'STR-20261204-005',
      'INV-20261204-abc',
      'Faktur 12',
    ];
    expect(SettingsService.nextNumber(head, used), 'INV-20261204-001');
  });

  test('grows past three digits', () {
    expect(SettingsService.nextNumber(head, ['INV-20261204-999']),
        'INV-20261204-1000');
  });

  test('client code: initials, or first three letters of one word', () {
    expect(SettingsService.clientCode('PT Maju Jaya'), 'PMJ');
    expect(SettingsService.clientCode('budi'), 'BUD');
    expect(SettingsService.clientCode('CV. A&B Sejahtera Abadi Makmur'), 'CABS');
    expect(SettingsService.clientCode('  '), '');
  });
}
