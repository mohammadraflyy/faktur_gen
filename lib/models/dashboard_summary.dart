import 'history_model.dart';

/// Income of one calendar month on the Beranda chart.
class MonthTotal {
  final DateTime month; // first day of the month
  final double total;
  final int invoices; // created this month, any payment status
  final int struks;
  const MonthTotal(this.month, this.total,
      {this.invoices = 0, this.struks = 0});
}

/// What one client still owes, for the receivables sheet on Beranda.
class ClientDebt {
  final String name;
  final double total;
  final int count;
  final HistoryEntry? oldestOverdue;
  const ClientDebt(this.name, this.total, this.count, this.oldestOverdue);
}

/// Numbers shown on Beranda, computed from history without any UI.
class DashboardSummary {
  final double unpaidTotal;
  final int unpaidCount;
  final List<HistoryEntry> overdue; // oldest due date first
  final List<MonthTotal> months; // six months, oldest first
  final List<ClientDebt> clients; // largest debt first

  const DashboardSummary._({
    required this.unpaidTotal,
    required this.unpaidCount,
    required this.overdue,
    required this.months,
    required this.clients,
  });

  factory DashboardSummary.from(List<HistoryEntry> entries, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final unpaid = entries
        .where((e) =>
            e.docType == DocType.invoice &&
            e.paymentStatus == PaymentStatus.unpaid)
        .toList();
    final overdue = unpaid
        .where((e) => e.jatuhTempo != null && e.jatuhTempo!.isBefore(today))
        .toList()
      ..sort((a, b) => a.jatuhTempo!.compareTo(b.jatuhTempo!));
    final byClient = <String, List<HistoryEntry>>{};
    for (final e in unpaid) {
      byClient.putIfAbsent(e.namaKlien.trim(), () => []).add(e);
    }
    return DashboardSummary._(
      unpaidTotal: unpaid.fold(0.0, (s, e) => s + e.remaining),
      unpaidCount: unpaid.length,
      overdue: overdue,
      months: [
        for (var i = 5; i >= 0; i--)
          _monthTotal(entries, DateTime(now.year, now.month - i)),
      ],
      clients: [
        for (final MapEntry(key: name, value: list) in byClient.entries)
          ClientDebt(
            name,
            list.fold(0.0, (s, e) => s + e.remaining),
            list.length,
            // overdue is sorted oldest first
            overdue.where(list.contains).firstOrNull,
          ),
      ]..sort((a, b) => b.total.compareTo(a.total)),
    );
  }

  // Receipts are paid at the counter. Recorded invoice payments count in
  // the month they were paid; an invoice only marked paid has no paid
  // date, so createdAt decides its month.
  static MonthTotal _monthTotal(List<HistoryEntry> entries, DateTime month) {
    bool isIn(DateTime d) => d.year == month.year && d.month == month.month;
    final inMonth = entries.where((e) => isIn(e.createdAt)).toList();
    final total = inMonth
            .where((e) =>
                e.docType == DocType.struk ||
                (e.payments.isEmpty && e.paymentStatus == PaymentStatus.paid))
            .fold(0.0, (s, e) => s + e.totalAmount) +
        entries
            .expand((e) => e.payments)
            .where((p) => isIn(p.date))
            .fold(0.0, (s, p) => s + p.amount);
    final struks = inMonth.where((e) => e.docType == DocType.struk).length;
    return MonthTotal(month, total,
        invoices: inMonth.length - struks, struks: struks);
  }

  MonthTotal get thisMonth => months.last;
  MonthTotal get lastMonth => months[months.length - 2];

  // Only for entries with a due date, e.g. those in [overdue].
  // UTC dates so a DST shift can never turn 24h into 23h.
  static int daysOverdue(HistoryEntry e, DateTime now) {
    final due = e.jatuhTempo!;
    return DateTime.utc(now.year, now.month, now.day)
        .difference(DateTime.utc(due.year, due.month, due.day))
        .inDays;
  }
}
