import 'package:faktur_gen/models/history_model.dart';
import 'package:faktur_gen/services/export_service.dart';
import 'package:flutter_test/flutter_test.dart';

HistoryEntry _invoice(String id, double total,
        {PaymentStatus status = PaymentStatus.unpaid,
        List<InvoicePayment> payments = const []}) =>
    HistoryEntry(
      id: id,
      docType: DocType.invoice,
      nomorDokumen: 'INV-$id',
      namaKlien: 'PT "A"',
      totalAmount: total,
      tanggalDokumen: DateTime(2026, 11, 3),
      createdAt: DateTime(2026, 11, 3),
      paymentStatus: status,
      payments: payments,
      totalDpp: total / 1.1,
      totalPpn: total - total / 1.1,
    );

void main() {
  test('rows carry status, paid and remaining; last row totals them', () {
    final csv = ExportService.buildCsv([
      _invoice('1', 1100),
      _invoice('2', 1100, payments: [
        InvoicePayment(amount: 600, date: DateTime(2026, 11, 4)),
      ]),
      _invoice('3', 1100, status: PaymentStatus.paid),
    ]).trim().split('\n');

    expect(csv, hasLength(5));
    expect(csv[1], '1,Invoice,"INV-1",03/11/2026,"PT ""A""",1000,,100,1100,'
        'Belum Lunas,0,1100');
    expect(csv[2], endsWith('Sebagian,600,500'));
    expect(csv[3], endsWith('Lunas,1100,0'));
    expect(csv[4], ',TOTAL,,,,3000,,300,3300,,1700,1600');
  });
}
