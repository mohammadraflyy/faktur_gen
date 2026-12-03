import 'settings_model.dart';

/// Tax rounded to whole units for IDR, which has no cents, else to cents.
double roundTax(double v, String currency) =>
    currency == 'IDR' ? v.roundToDouble() : (v * 100).round() / 100;

class ItemFaktur {
  String namaBarang;
  String deskripsi;
  double kuantitas;
  String satuan;
  double hargaSatuan;

  ItemFaktur({
    this.namaBarang = '',
    this.deskripsi = '',
    this.kuantitas = 1,
    this.satuan = 'Unit',
    this.hargaSatuan = 0,
  });

  double get jumlah => kuantitas * hargaSatuan;
}

class FakturModel {
  String nomorFaktur;
  DateTime tanggal;
  DateTime? jatuhTempo;

  // Penjual (dari settings)
  String namaPenjual;
  String npwpPenjual;
  String alamatPenjual;
  String teleponPenjual;
  String emailPenjual;
  String websitePenjual;

  // Pembeli
  String namaPembeli;
  String npwpPembeli;
  String alamatPembeli;
  String teleponPembeli;

  List<ItemFaktur> items;
  String catatan;
  List<BankAccount> bankAccounts;

  // Tax & Currency
  double taxRate; // percentage, e.g. 11
  String currency;
  double diskon; // invoice-level, taken off before tax

  FakturModel({
    this.nomorFaktur = '',
    DateTime? tanggal,
    this.jatuhTempo,
    this.namaPenjual = '',
    this.npwpPenjual = '',
    this.alamatPenjual = '',
    this.teleponPenjual = '',
    this.emailPenjual = '',
    this.websitePenjual = '',
    this.namaPembeli = '',
    this.npwpPembeli = '',
    this.alamatPembeli = '',
    this.teleponPembeli = '',
    List<ItemFaktur>? items,
    this.catatan = '',
    List<BankAccount>? bankAccounts,
    this.taxRate = 11,
    this.currency = 'IDR',
    this.diskon = 0,
  })  : tanggal = tanggal ?? DateTime.now(),
        items = items ?? [ItemFaktur()],
        bankAccounts = bankAccounts ?? [];

  double get subtotal => items.fold(0, (sum, item) => sum + item.jumlah);
  double get totalDpp => subtotal - diskon;
  double get totalPpn => roundTax(totalDpp * (taxRate / 100), currency);
  double get totalTagihan => totalDpp + totalPpn;
}
