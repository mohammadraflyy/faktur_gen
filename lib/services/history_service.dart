import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/history_model.dart';
import 'auth_service.dart';
import 'firestore_service.dart';

class HistoryService {
  static const _kHistory = 's_history';

  static Future<List<HistoryEntry>> load() async {
    if (AuthService.isLoggedIn) {
      try {
        final snapshot = await FirestoreService.userCollection('history')
            .orderBy('createdAt', descending: true)
            .get();
        final entries = snapshot.docs
            .map((d) => HistoryEntry.fromMap(d.data()))
            .toList();
        // Update local cache
        await _saveLocal(entries);
        return entries;
      } catch (_) {
        // Fall through to local
      }
    }
    return _loadLocal();
  }

  static Future<void> add(HistoryEntry entry) async {
    if (AuthService.isLoggedIn) {
      FirestoreService.sync(FirestoreService.userCollection('history')
          .doc(entry.id)
          .set(entry.toMap()));
    }
    final entries = await _loadLocal();
    entries.insert(0, entry);
    await _saveLocal(entries);
  }

  static Future<void> update(HistoryEntry entry) async {
    if (AuthService.isLoggedIn) {
      FirestoreService.sync(FirestoreService.userCollection('history')
          .doc(entry.id)
          .set(entry.toMap()));
    }
    final entries = await _loadLocal();
    final idx = entries.indexWhere((e) => e.id == entry.id);
    if (idx >= 0) {
      entries[idx] = entry;
    } else {
      entries.insert(0, entry);
    }
    await _saveLocal(entries);
  }

  /// Whether another entry than [exceptId] already uses [nomor].
  /// Queried rather than loading all history, which grows without bound.
  static Future<bool> isNumberTaken(String nomor, {String? exceptId}) async {
    if (AuthService.isLoggedIn) {
      try {
        final snapshot = await FirestoreService.userCollection('history')
            .where('nomorDokumen', isEqualTo: nomor)
            .get();
        return snapshot.docs.any((d) => d.id != exceptId);
      } catch (e) {
        debugPrint('[History] number check failed: $e');
      }
    }
    final entries = await _loadLocal();
    return entries.any((e) => e.nomorDokumen == nomor && e.id != exceptId);
  }

  /// Document numbers that start with [prefix].
  static Future<List<String>> numbersStartingWith(String prefix) async {
    if (AuthService.isLoggedIn) {
      try {
        final snapshot = await FirestoreService.userCollection('history')
            .where('nomorDokumen', isGreaterThanOrEqualTo: prefix)
            .where('nomorDokumen', isLessThan: '$prefix\uf8ff')
            .get();
        return [
          for (final d in snapshot.docs) d.data()['nomorDokumen'] as String
        ];
      } catch (e) {
        debugPrint('[History] number query failed: $e');
      }
    }
    final entries = await _loadLocal();
    return [
      for (final e in entries)
        if (e.nomorDokumen.startsWith(prefix)) e.nomorDokumen
    ];
  }

  static Future<void> delete(String id) async {
    if (AuthService.isLoggedIn) {
      FirestoreService.sync(FirestoreService.userCollection('history').doc(id).delete());
    }
    final entries = await _loadLocal();
    entries.removeWhere((e) => e.id == id);
    await _saveLocal(entries);
  }

  static Future<void> updateStatus(String id, PaymentStatus status) async {
    if (AuthService.isLoggedIn) {
      FirestoreService.sync(FirestoreService.userCollection('history')
          .doc(id)
          .update({'paymentStatus': status.index}));
    }
    final entries = await _loadLocal();
    final idx = entries.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      entries[idx].paymentStatus = status;
      await _saveLocal(entries);
    }
  }

  static Future<void> updatePayments(String id, List<InvoicePayment> payments,
      PaymentStatus status) async {
    if (AuthService.isLoggedIn) {
      FirestoreService.sync(FirestoreService.userCollection('history')
          .doc(id)
          .update({
        'payments': payments.map((p) => p.toMap()).toList(),
        'paymentStatus': status.index,
      }));
    }
    final entries = await _loadLocal();
    final idx = entries.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      entries[idx]
        ..payments = payments
        ..paymentStatus = status;
      await _saveLocal(entries);
    }
  }

  static Future<void> clearAll() async {
    if (AuthService.isLoggedIn) {
      final snapshot = await FirestoreService.userCollection('history').get();
      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kHistory);
  }

  static Future<List<HistoryEntry>> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_kHistory);
    if (json == null || json.isEmpty) return [];
    final list = jsonDecode(json) as List;
    final entries = list.map((e) => HistoryEntry.fromMap(e)).toList();
    entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return entries;
  }

  static Future<void> _saveLocal(List<HistoryEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final json = jsonEncode(entries.map((e) => e.toMap()).toList());
    await prefs.setString(_kHistory, json);
  }
}
