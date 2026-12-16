import 'dart:async';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';

import 'config.dart';
import 'data/catalog_repository.dart';
import 'firebase_options.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/ad_service.dart';
import 'services/auth_service.dart';
import 'services/crash_reporter.dart';
import 'services/official_video_service.dart';
import 'services/subscription_service.dart';

Future<void> main() async {
  runZonedGuarded(_start, CrashReporter.recordDartError);
}

Future<void> _start() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (d) {
    FlutterError.presentError(d);
    CrashReporter.recordDartError(d.exception, d.stack);
  };
  PlatformDispatcher.instance.onError = (e, st) {
    CrashReporter.recordDartError(e, st);
    return true;
  };
  // Mode demo: aplikasi tetap bisa dibuka sebelum Firebase dikonfigurasi.
  var firebaseReady = false;
  if (DefaultFirebaseOptions.isConfigured) {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      firebaseReady = true;
    } catch (e) {
      debugPrint('Firebase gagal diinisialisasi: $e');
    }
  }
  AdService.init().catchError((Object e) {
    debugPrint('AdMob gagal init: $e');
    return InitializationStatus({});
  });
  final subs = SubscriptionService()..init();

  WidgetsBinding.instance.addPostFrameCallback((_) {
    Future.delayed(const Duration(seconds: 1), CrashReporter.showIfAny);
  });
  runApp(
    MultiProvider(
      providers: [
        Provider<CatalogRepository>(create: (_) => CatalogRepository.create()),
        Provider<OfficialVideoService>(create: (_) => OfficialVideoService()),
        ChangeNotifierProvider(create: (_) => AuthService(firebaseReady: firebaseReady)),
        ChangeNotifierProvider.value(value: subs),
      ],
      child: const NimoraApp(),
    ),
  );
}

class NimoraApp extends StatelessWidget {
  const NimoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF7C4DFF),
      brightness: Brightness.dark,
      surface: const Color(0xFF0F0F17),
    );
    return MaterialApp(
      title: AppConfig.appName,
      navigatorKey: CrashReporter.navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        scaffoldBackgroundColor: scheme.surface,
        appBarTheme: AppBarTheme(backgroundColor: scheme.surface),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

/// Menampilkan login jika belum masuk, beranda jika sudah.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    context.read<SubscriptionService>().uid = auth.user?.uid;
    return auth.isLoggedIn ? const HomeShell() : const LoginScreen();
  }
}
