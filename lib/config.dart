import 'models/anime.dart';
import 'models/official_video.dart';

/// Semua pengaturan yang perlu Anda ganti sebelum rilis ada di sini.
class AppConfig {
  static const appName = 'Nimora';

  /// URL backend katalog Anda (lihat README: format JSON API).
  /// Kosongkan untuk memakai katalog asli dari AniList.
  static const catalogApiBaseUrl = '';

  /// URL video episode di server video berlisensi Anda.
  /// {id} = ID AniList judul, {ep} = nomor episode. Contoh:
  /// 'https://cdn.domainanda.com/{id}/{ep}/master.m3u8'
  static const episodeVideoUrlTemplate = '';

  /// API key YouTube Data API v3 (gratis, Google Cloud Console). Jika diisi,
  /// aplikasi mencari episode lengkap per judul di channel resmi di bawah.
  /// Tanpa key, aplikasi tetap menampilkan unggahan terbaru channel resmi.
  static const youtubeApiKey = '';

  /// Channel YouTube RESMI pemegang lisensi (episode gratis & legal).
  static const officialChannels = <OfficialChannel>[
    OfficialChannel('UCxxnxya_32jcKj4yN1_kD7A', 'Muse Indonesia', AnimeType.anime),
    OfficialChannel('UCp7MA1u3CgxnfRC8b20oiXw', 'Muse ID Dub', AnimeType.anime),
    OfficialChannel('UCGbshtvS9t-8CW11W7TooQg', 'Muse Asia', AnimeType.anime),
    OfficialChannel('UC0wNSTMWIL3qaorLx0jie6A', 'Ani-One Asia', AnimeType.anime),
    OfficialChannel('UCdpiId0eJGnnIvfhpbJIM1w', 'Tencent Video Animation', AnimeType.donghua),
    OfficialChannel('UCcYw1UUwxjIMYfvmdQrcyUA', 'YOUKU Animation', AnimeType.donghua),
  ];

  /// Web client ID OAuth dari Firebase/Google Cloud (diperlukan Android
  /// untuk mendapatkan idToken). Contoh: 1234-abc.apps.googleusercontent.com
  static const googleServerClientId = '';

  /// ID produk langganan di Google Play Console & App Store Connect.
  static const premiumMonthlyId = 'nimora_premium_monthly';
  static const premiumYearlyId = 'nimora_premium_yearly';
  static const productIds = {premiumMonthlyId, premiumYearlyId};

  /// Endpoint opsional untuk verifikasi struk di server (sangat disarankan).
  /// POST {platform, productId, verificationData, uid} -> {"active": true}
  static const receiptVerifyUrl = '';

  /// Unit iklan AdMob. Nilai di bawah adalah ID TEST resmi Google.
  static const admobBannerAndroid = 'ca-app-pub-3940256099942544/6300978111';
  static const admobBannerIos = 'ca-app-pub-3940256099942544/2934735716';
  static const admobInterstitialAndroid = 'ca-app-pub-3940256099942544/1033173712';
  static const admobInterstitialIos = 'ca-app-pub-3940256099942544/4411468910';
}
