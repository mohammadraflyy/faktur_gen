import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/catalog_model.dart';
import '../models/contact_model.dart';
import '../models/history_model.dart';
import '../models/recurring_invoice_model.dart';
import '../models/reminder_model.dart';
import '../models/template_model.dart';
import 'auth_service.dart';
import 'firestore_service.dart';
import 'settings_service.dart';

class MigrationService {
  static const _flagPrefix = 's_migrated_to_cloud_';

  static String flagKey(String uid) => '$_flagPrefix$uid';

  /// Flags of accounts other than [uid] that signed in on this device. Sign
  /// out removes the flag along with the data, so a flag left here means an
  /// older app version kept that account's data on the device.
  static List<String> otherAccountFlags(SharedPreferences prefs, String uid) =>
      prefs
          .getKeys()
          .where((k) => k.startsWith(_flagPrefix) && k != flagKey(uid))
          .toList();

  /// Copies local data into the cloud. Runs once for a user who was signed
  /// in before cloud sync, and on every sign-in with [force], so documents
  /// made while signed out are not overwritten by the cloud copy.
  static Future<void> migrateIfNeeded({bool force = false}) async {
    if (!AuthService.isLoggedIn) return;

    final prefs = await SharedPreferences.getInstance();
    final flag = flagKey(AuthService.uid!);
    if (!force && prefs.getBool(flag) == true) return;

    try {
      await mergeLocalIntoCloud();
      await prefs.setBool(flag, true);
    } catch (e) {
      debugPrint('[MigrationService] Migration error: $e');
    }
  }

  /// Writes every local document to the cloud by id; documents only in the
  /// cloud stay. Settings go up only when the cloud has none, unless
  /// [overwriteSettings].
  static Future<void> mergeLocalIntoCloud(
      {bool overwriteSettings = false}) async {
    if (!AuthService.isLoggedIn) return;
    final prefs = await SharedPreferences.getInstance();

    if (overwriteSettings ||
        !(await FirestoreService.userDoc('settings').get()).exists) {
      await SettingsService.save(await SettingsService.loadLocal());
    }
    await _migrateCollection<HistoryEntry>(
      prefs, 's_history', 'history', HistoryEntry.fromMap,
    );
    await _migrateCollection<ContactModel>(
      prefs, 's_contacts', 'contacts', ContactModel.fromMap,
    );
    await _migrateCollection<ReminderModel>(
      prefs, 's_reminders', 'reminders', ReminderModel.fromMap,
    );
    await _migrateCollection<CatalogItem>(
      prefs, 's_catalog', 'catalog', CatalogItem.fromMap,
    );
    await _migrateCollection<TemplateModel>(
      prefs, 's_templates', 'templates', TemplateModel.fromMap,
    );
    await _migrateCollection<RecurringInvoiceModel>(
      prefs, 's_recurring_invoices', 'recurring_invoices',
      RecurringInvoiceModel.fromMap,
    );
  }

  static Future<void> _migrateCollection<T>(
    SharedPreferences prefs,
    String prefsKey,
    String collectionName,
    T Function(Map<String, dynamic>) fromMap,
  ) async {
    final json = prefs.getString(prefsKey);
    if (json == null || json.isEmpty) return;

    final list = jsonDecode(json) as List;
    if (list.isEmpty) return;

    // Batch write (max 500 per batch)
    final collection = FirestoreService.userCollection(collectionName);
    var batch = FirebaseFirestore.instance.batch();
    var count = 0;

    for (final item in list) {
      final map = item as Map<String, dynamic>;
      final id = map['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString();
      batch.set(collection.doc(id), map);
      count++;
      if (count >= 400) {
        FirestoreService.sync(batch.commit());
        batch = FirebaseFirestore.instance.batch();
        count = 0;
      }
    }

    if (count > 0) FirestoreService.sync(batch.commit());
  }
}
