import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimora/data/catalog_repository.dart';
import 'package:nimora/main.dart';
import 'package:nimora/services/auth_service.dart';
import 'package:nimora/services/official_video_service.dart';
import 'package:nimora/services/subscription_service.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('Mode demo: login -> beranda tampil tanpa error', (t) async {
    // Kanal native iklan tidak ada di test: jawab null.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('plugins.flutter.io/google_mobile_ads',
            (_) async => const StandardMethodCodec().encodeSuccessEnvelope(null));

    await t.pumpWidget(MultiProvider(
      providers: [
        Provider<CatalogRepository>(create: (_) => DemoCatalogRepository()),
        Provider<OfficialVideoService>(create: (_) => OfficialVideoService()),
        ChangeNotifierProvider(create: (_) => AuthService(firebaseReady: false)),
        ChangeNotifierProvider(create: (_) => SubscriptionService()),
      ],
      child: const NimoraApp(),
    ));
    expect(find.text('Masuk dengan Google'), findsOneWidget);
    await t.tap(find.text('Coba tanpa login (demo)'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Baru Tayang'), findsOneWidget);
  });
}
