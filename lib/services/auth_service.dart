import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'backup_service.dart';
import 'migration_service.dart';

class AuthService {
  static final userNotifier = ValueNotifier<User?>(null);

  static bool get isLoggedIn => userNotifier.value != null;
  static String? get uid => userNotifier.value?.uid;
  static User? get currentUser => userNotifier.value;

  static void init() {
    FirebaseAuth.instance.authStateChanges().listen((user) {
      userNotifier.value = user;
    });
  }

  static Future<UserCredential?> signInWithGoogle() async {
    final googleUser = await GoogleSignIn().signIn();
    if (googleUser == null) return null; // user cancelled

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final result = await FirebaseAuth.instance.signInWithCredential(credential);
    // Set now: authStateChanges may not have fired before the merge reads it.
    userNotifier.value = result.user;
    await MigrationService.migrateIfNeeded(force: true);
    return result;
  }

  static Future<void> signOut() async {
    await GoogleSignIn().signOut();
    await FirebaseAuth.instance.signOut();
    // The cloud keeps this user's data. Left behind, it would be merged
    // into whichever account signs in next on this device.
    final prefs = await SharedPreferences.getInstance();
    for (final key in BackupService.dataKeys) {
      await prefs.remove(key);
    }
  }
}
