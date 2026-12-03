import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/doc_template_config.dart';
import '../models/settings_model.dart';
import 'auth_service.dart';
import 'firestore_service.dart';
import 'history_service.dart';

class SettingsService {
  static const _kNama = 's_nama';
  static const _kAlamat = 's_alamat';
  static const _kTelepon = 's_telepon';
  static const _kEmail = 's_email';
  static const _kWebsite = 's_website';
  static const _kNpwp = 's_npwp';
  static const _kFooter = 's_footer';
  static const _kLogo = 's_logo';
  static const _kSignature = 's_signature';
  static const _kBankAccounts = 's_bank_accounts';
  static const _kTaxRate = 's_tax_rate';
  static const _kCurrency = 's_currency';
  static const _kInvPrefix = 's_inv_prefix';
  static const _kStrPrefix = 's_str_prefix';
  static const _kTemplateConfig = 's_template_config';
  static const _kQris = 's_qris_merchant';
  static const _kClientNumbering = 's_client_numbering';


  /// One past the highest number for [prefix] in history, so opening a
  /// form never uses a number up and an abandoned form leaves no gap.
  /// Numbered per client (`INV-PMJ-001`) when [clientName] is given and
  /// yields a code, otherwise per day (`INV-20261204-001`).
  static Future<String> nextDocumentNumber(String prefix,
      {String? clientName}) async {
    final code = clientName == null ? '' : clientCode(clientName);
    final head = code.isNotEmpty
        ? '$prefix-$code-'
        : '$prefix-${DateFormat('yyyyMMdd').format(DateTime.now())}-';
    return nextNumber(head, await HistoryService.numbersStartingWith(head));
  }

  /// Initials of the client name, or its first three letters for one word:
  /// "PT Maju Jaya" -> PMJ, "Budi" -> BUD. Clients sharing a code share
  /// one sequence, which still never repeats a number.
  @visibleForTesting
  static String clientCode(String name) {
    final words = name
        .toUpperCase()
        .split(RegExp('[^A-Z0-9]+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '';
    if (words.length == 1) {
      final w = words.first;
      return w.length > 3 ? w.substring(0, 3) : w;
    }
    return words.take(4).map((w) => w[0]).join();
  }

  @visibleForTesting
  static String nextNumber(String head, Iterable<String> used) {
    var last = 0;
    for (final n in used) {
      if (!n.startsWith(head)) continue;
      final c = int.tryParse(n.substring(head.length));
      if (c != null && c > last) last = c;
    }
    return '$head${(last + 1).toString().padLeft(3, '0')}';
  }

  static Future<SettingsModel> load() async {
    if (AuthService.isLoggedIn) {
      try {
        final doc = await FirestoreService.userDoc('settings').get();
        if (doc.exists) {
          final data = doc.data()!;
          final settings = _fromFirestoreData(data);
          // Keeps the local copy current, so a backup holds these settings.
          await _saveLocal(settings);
          return settings;
        }
      } catch (e) {
        debugPrint('[SettingsService] Firestore load error: $e');
      }
    }
    return loadLocal();
  }

  static SettingsModel _fromFirestoreData(Map<String, dynamic> data) {
    Uint8List? logoBytes;
    final logoB64 = data['logoBase64'] as String?;
    if (logoB64 != null && logoB64.isNotEmpty) {
      logoBytes = base64Decode(logoB64);
    }

    Uint8List? signatureBytes;
    final sigB64 = data['signatureBase64'] as String?;
    if (sigB64 != null && sigB64.isNotEmpty) {
      signatureBytes = base64Decode(sigB64);
    }

    List<BankAccount> banks = [];
    final banksData = data['bankAccounts'];
    if (banksData is List) {
      banks = banksData
          .map((e) => BankAccount.fromMap(e as Map<String, dynamic>))
          .toList();
    }

    DocTemplateConfig? templateConfig;
    try {
      final tplData = data['templateConfig'];
      if (tplData is Map<String, dynamic>) {
        templateConfig = DocTemplateConfig.fromMap(tplData);
      }
    } catch (_) {}

    return SettingsModel(
      namaToko: data['namaToko'] as String? ?? '',
      alamat: data['alamat'] as String? ?? '',
      telepon: data['telepon'] as String? ?? '',
      email: data['email'] as String? ?? '',
      website: data['website'] as String? ?? '',
      npwp: data['npwp'] as String? ?? '',
      footerStruk: data['footerStruk'] as String? ?? 'Terima kasih atas kunjungan Anda!',
      logoBytes: logoBytes,
      signatureBytes: signatureBytes,
      bankAccounts: banks,
      taxRate: (data['taxRate'] as num?)?.toDouble() ?? 11,
      currency: data['currency'] as String? ?? 'IDR',
      invoicePrefix: data['invoicePrefix'] as String? ?? 'INV',
      strukPrefix: data['strukPrefix'] as String? ?? 'STR',
      templateConfig: templateConfig,
      qrisMerchantId: data['qrisMerchantId'] as String? ?? '',
      useClientNumbering: data['useClientNumbering'] as bool? ?? false,
    );
  }

  static Future<SettingsModel> loadLocal() async {
    final prefs = await SharedPreferences.getInstance();

    Uint8List? logoBytes;
    final logoB64 = prefs.getString(_kLogo);
    if (logoB64 != null && logoB64.isNotEmpty) {
      logoBytes = base64Decode(logoB64);
    }

    Uint8List? signatureBytes;
    final sigB64 = prefs.getString(_kSignature);
    if (sigB64 != null && sigB64.isNotEmpty) {
      signatureBytes = base64Decode(sigB64);
    }

    List<BankAccount> banks = [];
    final banksJson = prefs.getString(_kBankAccounts);
    if (banksJson != null && banksJson.isNotEmpty) {
      final decoded = jsonDecode(banksJson) as List;
      banks = decoded.map((e) => BankAccount.fromMap(e)).toList();
    }

    DocTemplateConfig? templateConfig;
    try {
      final tplJson = prefs.getString(_kTemplateConfig);
      if (tplJson != null && tplJson.isNotEmpty) {
        final decoded = jsonDecode(tplJson);
        if (decoded is Map<String, dynamic>) {
          templateConfig = DocTemplateConfig.fromMap(decoded);
        }
      }
    } catch (_) {}

    return SettingsModel(
      namaToko: prefs.getString(_kNama) ?? '',
      alamat: prefs.getString(_kAlamat) ?? '',
      telepon: prefs.getString(_kTelepon) ?? '',
      email: prefs.getString(_kEmail) ?? '',
      website: prefs.getString(_kWebsite) ?? '',
      npwp: prefs.getString(_kNpwp) ?? '',
      footerStruk:
          prefs.getString(_kFooter) ?? 'Terima kasih atas kunjungan Anda!',
      logoBytes: logoBytes,
      signatureBytes: signatureBytes,
      bankAccounts: banks,
      taxRate: prefs.getDouble(_kTaxRate) ?? 11,
      currency: prefs.getString(_kCurrency) ?? 'IDR',
      invoicePrefix: prefs.getString(_kInvPrefix) ?? 'INV',
      strukPrefix: prefs.getString(_kStrPrefix) ?? 'STR',
      templateConfig: templateConfig,
      qrisMerchantId: prefs.getString(_kQris) ?? '',
      useClientNumbering: prefs.getBool(_kClientNumbering) ?? false,
    );
  }

  static Future<void> save(SettingsModel s) async {
    // Always save locally
    await _saveLocal(s);

    // Also save to Firestore if logged in
    if (AuthService.isLoggedIn) {
      try {
        final data = <String, dynamic>{
          'namaToko': s.namaToko,
          'alamat': s.alamat,
          'telepon': s.telepon,
          'email': s.email,
          'website': s.website,
          'npwp': s.npwp,
          'footerStruk': s.footerStruk,
          'bankAccounts': s.bankAccounts.map((b) => b.toMap()).toList(),
          'taxRate': s.taxRate,
          'currency': s.currency,
          'invoicePrefix': s.invoicePrefix,
          'strukPrefix': s.strukPrefix,
          'templateConfig': s.templateConfig.toMap(),
          'logoBase64': s.logoBytes != null ? base64Encode(s.logoBytes!) : '',
          'signatureBase64': s.signatureBytes != null ? base64Encode(s.signatureBytes!) : '',
          'qrisMerchantId': s.qrisMerchantId,
          'useClientNumbering': s.useClientNumbering,
        };
        FirestoreService.sync(FirestoreService.userDoc('settings').set(data));
      } catch (e) {
        debugPrint('[SettingsService] Firestore save error: $e');
      }
    }
  }

  static Future<void> _saveLocal(SettingsModel s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kNama, s.namaToko);
    await prefs.setString(_kAlamat, s.alamat);
    await prefs.setString(_kTelepon, s.telepon);
    await prefs.setString(_kEmail, s.email);
    await prefs.setString(_kWebsite, s.website);
    await prefs.setString(_kNpwp, s.npwp);
    await prefs.setString(_kFooter, s.footerStruk);
    await prefs.setString(
        _kBankAccounts, jsonEncode(s.bankAccounts.map((b) => b.toMap()).toList()));
    await prefs.setDouble(_kTaxRate, s.taxRate);
    await prefs.setString(_kCurrency, s.currency);
    await prefs.setString(_kInvPrefix, s.invoicePrefix);
    await prefs.setString(_kStrPrefix, s.strukPrefix);
    await prefs.setString(
        _kTemplateConfig, jsonEncode(s.templateConfig.toMap()));
    if (s.logoBytes != null) {
      await prefs.setString(_kLogo, base64Encode(s.logoBytes!));
    } else {
      await prefs.remove(_kLogo);
    }
    if (s.signatureBytes != null) {
      await prefs.setString(_kSignature, base64Encode(s.signatureBytes!));
    } else {
      await prefs.remove(_kSignature);
    }
    await prefs.setString(_kQris, s.qrisMerchantId);
    await prefs.setBool(_kClientNumbering, s.useClientNumbering);
  }
}
