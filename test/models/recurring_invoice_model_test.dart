import 'package:faktur_gen/models/recurring_invoice_model.dart';
import 'package:faktur_gen/models/reminder_model.dart';
import 'package:flutter_test/flutter_test.dart';

RecurringInvoiceModel _r(DateTime next, RepeatInterval interval) =>
    RecurringInvoiceModel(
        id: 'r', contactName: 'Klien', interval: interval, nextDate: next);

void main() {
  test('the 31st clamps to short months and comes back after', () {
    final r = _r(DateTime(2027, 1, 31), RepeatInterval.monthly);
    r.advanceToNext();
    expect(r.nextDate, DateTime(2027, 2, 28));
    r.advanceToNext();
    expect(r.nextDate, DateTime(2027, 3, 31));
    r.advanceToNext();
    expect(r.nextDate, DateTime(2027, 4, 30));
  });

  test('advancing past December rolls the year', () {
    final r = _r(DateTime(2026, 11, 15), RepeatInterval.quarterly);
    r.advanceToNext();
    expect(r.nextDate, DateTime(2027, 2, 15));
  });

  test('a one-off deactivates instead of staying due', () {
    final r = _r(DateTime(2026, 1, 1), RepeatInterval.none);
    r.advanceToNext();
    expect(r.isActive, isFalse);
    expect(r.isDue, isFalse);
  });

  test('anchorDay survives serialization, old data falls back to the date',
      () {
    final r = _r(DateTime(2027, 2, 28), RepeatInterval.monthly)..anchorDay = 31;
    expect(RecurringInvoiceModel.fromMap(r.toMap()).anchorDay, 31);
    final old = r.toMap()..remove('anchorDay');
    expect(RecurringInvoiceModel.fromMap(old).anchorDay, 28);
  });
}
