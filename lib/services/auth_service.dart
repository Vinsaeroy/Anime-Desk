import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../config.dart';

/// Login dengan akun Google lewat Firebase Authentication.
class AuthService extends ChangeNotifier {
  AuthService({required this.firebaseReady}) {
    if (!firebaseReady) return;
    _sub = FirebaseAuth.instance.authStateChanges().listen((u) {
      _user = u;
      notifyListeners();
    });
  }

  /// false = Firebase belum dikonfigurasi (mode demo).
  final bool firebaseReady;
  FirebaseAuth get _auth => FirebaseAuth.instance;
  final _google = GoogleSignIn.instance;
  StreamSubscription<User?>? _sub;
  bool _guest = false;
  bool _initialized = false;
  User? _user;
  bool busy = false;

  User? get user => firebaseReady ? (_user ?? _auth.currentUser) : null;
  bool get isGuest => _guest;
  bool get isLoggedIn => user != null || _guest;

  /// Masuk sebagai tamu (hanya ditawarkan di mode demo).
  void continueAsGuest() {
    _guest = true;
    notifyListeners();
  }

  Future<void> _ensureInit() async {
    if (_initialized) return;
    await _google.initialize(
      serverClientId: AppConfig.googleServerClientId.isEmpty
          ? null
          : AppConfig.googleServerClientId,
    );
    _initialized = true;
  }

  /// Mengembalikan pesan error, atau null jika berhasil.
  Future<String?> signInWithGoogle() async {
    if (!firebaseReady) {
      return 'Login Google belum aktif: Firebase belum dikonfigurasi '
          '(jalankan flutterfire configure, lihat README).';
    }
    busy = true;
    notifyListeners();
    try {
      await _ensureInit();
      final account = await _google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) return 'Gagal mendapatkan token Google.';
      await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
      return null;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      return 'Login Google gagal: ${e.description ?? e.code.name}';
    } on FirebaseAuthException catch (e) {
      return 'Login gagal: ${e.message ?? e.code}';
    } catch (e) {
      return 'Login gagal: $e';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    if (_guest || !firebaseReady) {
      _guest = false;
      notifyListeners();
      return;
    }
    try {
      await _ensureInit();
      await _google.signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
