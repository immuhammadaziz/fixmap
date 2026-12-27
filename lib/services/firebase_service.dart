import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/issue.dart';

/// Firebase configuration provisioned for FixMap (utilitarian-subject-n3zd3 / fixmap-db).
class FixMapFirebase {
  static bool _initialized = false;
  static bool get isReady => _initialized;

  static const _options = FirebaseOptions(
    apiKey: 'AIzaSyDqT39LCtf27Ra1k23B_o9V0TRpjRkE64s',
    appId: '1:859435119931:web:8071d5e503d6b57257731e',
    messagingSenderId: '859435119931',
    projectId: 'utilitarian-subject-n3zd3',
    authDomain: 'utilitarian-subject-n3zd3.firebaseapp.com',
    storageBucket: 'utilitarian-subject-n3zd3.firebasestorage.app',
  );

  static Future<void> init() async {
    if (_initialized) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: _options);
      }
      _initialized = true;
    } catch (e) {
      debugPrint('Firebase init skipped: $e');
    }
  }

  static User? get currentUser => _initialized ? FirebaseAuth.instance.currentUser : null;

  static Future<UserCredential> signInWithGoogle() async {
    await init();
    final provider = GoogleAuthProvider();
    if (kIsWeb) {
      return FirebaseAuth.instance.signInWithPopup(provider);
    }
    return FirebaseAuth.instance.signInWithProvider(provider);
  }

  static Future<UserCredential> signInWithEmail(String email, String password) async {
    await init();
    return FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  static Future<UserCredential> createAccount(String email, String password, String displayName) async {
    await init();
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    if (displayName.trim().isNotEmpty) {
      await cred.user?.updateDisplayName(displayName.trim());
    }
    return cred;
  }

  static Future<void> signOut() async {
    if (!_initialized) return;
    await FirebaseAuth.instance.signOut();
  }

  static Future<void> syncIssue(Issue issue) async {
    if (!_initialized) return;
    try {
      final db = FirebaseFirestore.instanceFor(
        app: Firebase.app(),
        databaseId: 'fixmap-db',
      );
      await db.collection('issues').doc(issue.id).set({
        'publicRef': issue.publicRef,
        'categoryId': issue.category.id,
        'severity': issue.severity,
        'status': issue.status.code,
        'lat': issue.lat,
        'lng': issue.lng,
        'score': issue.score,
        'updatedAt': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));
    } catch (_) {
      // Non-blocking best-effort sync
    }
  }
}
