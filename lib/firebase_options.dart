// FILE SEMENTARA. Jalankan `flutterfire configure` untuk menimpa file ini
// dengan konfigurasi project Firebase Anda (lihat README.md).
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  /// false selama file ini masih berisi placeholder.
  static bool get isConfigured => !android.apiKey.startsWith('GANTI');

  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError('Platform ini tidak didukung.');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'GANTI_API_KEY',
    appId: 'GANTI_APP_ID',
    messagingSenderId: 'GANTI_SENDER_ID',
    projectId: 'GANTI_PROJECT_ID',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'GANTI_API_KEY',
    appId: 'GANTI_APP_ID',
    messagingSenderId: 'GANTI_SENDER_ID',
    projectId: 'GANTI_PROJECT_ID',
    iosBundleId: 'com.nimora.nimora',
  );
}
