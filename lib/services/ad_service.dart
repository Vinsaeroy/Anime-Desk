import 'dart:io';

import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config.dart';

/// Iklan AdMob. Semua iklan dilewati untuk pengguna Premium.
class AdService {
  static Future<void> init() => MobileAds.instance.initialize();

  static String get bannerId => Platform.isIOS
      ? AppConfig.admobBannerIos
      : AppConfig.admobBannerAndroid;
  static String get interstitialId => Platform.isIOS
      ? AppConfig.admobInterstitialIos
      : AppConfig.admobInterstitialAndroid;

  /// Menampilkan iklan interstisial sebelum episode diputar.
  /// [onDone] selalu dipanggil (iklan ditutup, gagal dimuat, atau premium).
  static void showInterstitial({
    required bool isPremium,
    required void Function() onDone,
  }) {
    if (isPremium) return onDone();
    var finished = false;
    var shown = false;
    void done() {
      if (finished) return;
      finished = true;
      onDone();
    }

    InterstitialAd.load(
      adUnitId: interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          if (finished) {
            ad.dispose(); // sudah lewat batas waktu, jangan tampilkan
            return;
          }
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              done();
            },
            onAdShowedFullScreenContent: (_) => shown = true,
            onAdFailedToShowFullScreenContent: (ad, _) {
              ad.dispose();
              done();
            },
          );
          ad.show();
        },
        onAdFailedToLoad: (_) => done(),
      ),
    );
    // Jangan biarkan pengguna menunggu lama jika iklan lambat dimuat.
    Future.delayed(const Duration(seconds: 6), () {
      if (!shown) done();
    });
  }
}
