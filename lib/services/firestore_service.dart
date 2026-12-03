import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'auth_service.dart';

class FirestoreService {
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static DocumentReference<Map<String, dynamic>> userDoc(String path) {
    return _db.collection('users').doc(AuthService.uid).collection('profile').doc(path);
  }

  static CollectionReference<Map<String, dynamic>> userCollection(String name) {
    return _db.collection('users').doc(AuthService.uid).collection(name);
  }

  static DocumentReference<Map<String, dynamic>> metaDoc(String name) {
    return _db.collection('users').doc(AuthService.uid).collection('meta').doc(name);
  }

  /// Starts a write without waiting for it. With offline persistence the
  /// write lands in the local cache at once, but its Future only completes
  /// when the server confirms, so awaiting it hangs the UI while offline.
  static void sync(Future<void> write) {
    write.catchError((Object e) => debugPrint('[Firestore] write failed: $e'));
  }
}
