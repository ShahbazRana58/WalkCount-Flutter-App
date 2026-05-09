import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GoogleAuthService {
  GoogleAuthService._internal();
  static final GoogleAuthService _instance = GoogleAuthService._internal();
  factory GoogleAuthService() => _instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _gsi = GoogleSignIn.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _initialized = false;

  /// Call once on app startup.
  /// clientId: iOS/macOS client ID
  /// serverClientId: **Web client ID** (required on Android for v7+)
  Future<void> ensureInitialized({
    String? clientId,
    required String serverClientId,
  }) async {
    if (_initialized) return;

    await _gsi.initialize(
      clientId: clientId,
      serverClientId: serverClientId,
    );

    _initialized = true;
  }
  Future<UserCredential?> signInWithGoogle() async {
    try {
      assert(_initialized, 'Call ensureInitialized() before sign-in');

      // Interactive Google auth (v7 API)
      final GoogleSignInAccount account = await _gsi.authenticate();

      // Tokens
      final GoogleSignInAuthentication gAuth = account.authentication;
      final String? idToken = gAuth.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw FirebaseAuthException(
          code: 'missing-id-token',
          message: 'error_missing_id_token'.tr,
        );
      }

      print("idToken: $idToken");

      // Sign in to Firebase
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCred = await _auth.signInWithCredential(credential);
      final user = userCred.user;

      // Ensure Firestore doc (with beginOfTraining default null for new users)
      if (user != null) {
        final ref = _firestore.collection('users').doc(user.uid);
        final snap = await ref.get();

        if (!snap.exists) {
          // First time sign-in (new user)
          String currentLanguage = Get.locale?.toString() ?? 'en_US';
          await ref.set({
            'name': user.displayName ?? account.displayName ?? 'default_user_name'.tr,
            'email': user.email ?? account.email,
            'role': 'user',
            'photoUrl': user.photoURL ?? account.photoUrl ?? '',
            'authProvider': 'google',
            'language': currentLanguage,
            'emailVerified': true,
            'setupComplete': false,
            'createdAt': FieldValue.serverTimestamp(),
            'lastLogin': FieldValue.serverTimestamp(),
          });
        } else {
          // Existing user — don’t overwrite edited name/photo
          await ref.update({
            'lastLogin': FieldValue.serverTimestamp(),
          });
        }
      }

      return userCred;
    } on FirebaseAuthException {
      rethrow;
    } on GoogleSignInException catch (e) {
      throw FirebaseAuthException(code: e.code.name, message: e.description);
    } catch (e) {
      throw FirebaseAuthException(
          code: 'google-sign-in-failed',
          message: 'error_google_sign_in_failed'.trParams({'error': e.toString()})
      );
    }
  }



  Future<void> signOut() async {
    try {
      await _gsi.signOut();
      await _auth.signOut();
    } catch (_) {}
  }

  /// Fully revokes Google authorization (user will be asked again next time).
  Future<void> disconnect() async {
    try {
      await _gsi.disconnect();
      await _auth.signOut();
    } catch (_) {}
  }
}
