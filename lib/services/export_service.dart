import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/history_model.dart';

class ExportService {
  static final _dateFmt = DateFormat('dd/MM/yyyy');

  static Future<void> exportCsv(List<HistoryEntry> entries,
      {String name = 'riwayat_dokumen',
      String subject = 'Riwayat Dokumen'}) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name.csv');
    await file.writeAsString(buildCsv(entries));
    await Share.shareXFiles([XFile(file.path)], subject: subject);
  }

  /// One row per document plus a totals row, so the file doubles as a
  /// period report (tax and receivables) for the bookkeeper.
  @visibleForTesting
  static String buildCsv(List<HistoryEntry> entries) {
    final buf = StringBuffer();
    buf.writeln('No,Tipe,Nomor Dokumen,Tanggal,Klien,'
        'DPP,Diskon,PPN,Total,Status,Dibayar,Sisa');
    var dpp = 0.0, ppn = 0.0, total = 0.0, paid = 0.0, left = 0.0;
    for (var i = 0; i < entries.length; i++) {
      final e = entries[i];
      final isInvoice = e.docType == DocType.invoice;
      final remaining = isInvoice ? e.remaining : 0.0;
      final status = remaining == 0
          ? 'Lunas'
          : e.paidAmount > 0
              ? 'Sebagian'
              : 'Belum Lunas';
      final klien = e.namaKlien.replaceAll('"', '""');
      final nomor = e.nomorDokumen.replaceAll('"', '""');
      dpp += e.totalDpp ?? 0;
      ppn += e.totalPpn ?? 0;
      total += e.totalAmount;
      paid += e.totalAmount - remaining;
      left += remaining;
      buf.writeln([
        i + 1,
        isInvoice ? 'Invoice' : 'Struk',
        '"$nomor"',
        _dateFmt.format(e.tanggalDokumen),
        '"$klien"',
        _amount(e.totalDpp),
        _amount(e.diskon),
        _amount(e.totalPpn),
        _amount(e.totalAmount),
        status,
        _amount(e.totalAmount - remaining),
        _amount(remaining),
      ].join(','));
    }
    buf.writeln([
      '', 'TOTAL', '', '', '', _amount(dpp), '', _amount(ppn),
      _amount(total), '', _amount(paid), _amount(left),
    ].join(','));
    return buf.toString();
  }

  static String _amount(double? v) => v == null ? '' : v.round().toString();
}
