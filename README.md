# Nimora — Aplikasi Streaming Anime & Donghua (Android + iOS)

Aplikasi Flutter dengan satu kode untuk Android dan iOS. Fiturnya:

- **Beranda**: carousel unggulan, banner iklan, Episode Terbaru, Anime Populer, Donghua Populer
- **Tab Anime / Donghua**: grid dengan filter Terbaru / Populer
- **Cari** berdasarkan judul atau genre
- **Detail**: sinopsis, genre, rating, dan daftar episode
- **Pemutar video** (Chewie): layar penuh, kecepatan putar, tombol episode sebelumnya/berikutnya
- **Login akun Google** (Firebase Authentication)
- **Langganan Premium bulanan/tahunan** (Google Play Billing & App Store) yang **menghapus semua iklan**
- **Iklan AdMob**: interstisial sebelum episode dan banner. Keduanya otomatis hilang untuk pengguna Premium.

```
lib/
  config.dart                  <- SEMUA ID/URL yang perlu diganti ada di sini
  main.dart                    <- init Firebase, provider, tema, AuthGate
  models/anime.dart
  data/catalog_repository.dart <- API backend sendiri + data uji
  data/anilist_repository.dart  <- katalog & jadwal real-time AniList
  services/official_video_service.dart (episode dari channel YouTube resmi)
  services/auth_service.dart          (Google Sign-In)
  services/subscription_service.dart  (in-app subscription)
  services/ad_service.dart            (AdMob)
  screens/ login, home_shell, home_tab, browse_tab, search_tab,
           detail_screen, player_screen, paywall_screen, profile_tab
  widgets/ anime_card, banner_ad_widget
```

## 1. Menjalankan

```bash
flutter pub get
flutter run            # Android/iOS (iOS perlu Mac + Xcode)
flutter build apk --release
flutter build appbundle --release   # untuk upload ke Play Store
flutter build ipa                   # untuk App Store (di Mac)
```

Aplikasi wajib dikonfigurasi Firebase dulu (langkah 2). Tanpa itu, aplikasi akan crash saat dibuka.

## 2. Firebase + Login Google

1. Buat project di <https://console.firebase.google.com>.
2. Aktifkan **Authentication → Sign-in method → Google**.
3. Jalankan:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure --platforms=android,ios
   ```
   Perintah ini menimpa `lib/firebase_options.dart` dengan konfigurasi asli.
4. **Android**: tambahkan sidik jari SHA-1 dan SHA-256 di Firebase (Project settings → Android app).
   Ambil dari `cd android && ./gradlew signingReport`, dan tambahkan juga SHA dari *Play App Signing* setelah upload ke Play Console.
   Lalu isi `AppConfig.googleServerClientId` di `lib/config.dart` dengan **Web client ID**
   (Firebase → Authentication → Google → Web SDK configuration).
5. **iOS**: buka `ios/Runner/GoogleService-Info.plist` hasil `flutterfire`, lalu di `ios/Runner/Info.plist` ganti:
   - `GANTI_IOS_CLIENT_ID...` dengan nilai `CLIENT_ID`
   - `com.googleusercontent.apps.GANTI_REVERSED_CLIENT_ID` dengan nilai `REVERSED_CLIENT_ID`

## 3. Langganan Premium (bebas iklan)

Buat produk langganan dengan ID yang **sama persis** dengan `lib/config.dart`:

| ID produk | Keterangan |
|---|---|
| `nimora_premium_monthly` | Premium bulanan |
| `nimora_premium_yearly` | Premium tahunan |

- **Google Play Console** → Monetize → Subscriptions. Buat kedua produk dan base plan-nya.
  Aplikasi harus sudah diunggah minimal sekali ke jalur *Internal testing*, dan akun penguji harus didaftarkan di *License testing*.
- **App Store Connect** → Subscriptions. Buat satu Subscription Group berisi kedua produk, isi Paid Apps Agreement, lalu aktifkan capability *In-App Purchase* di Xcode.

Cara kerja di aplikasi: setelah pembelian berhasil, `SubscriptionService` mengubah `isPremium = true`. Akibatnya banner hilang, iklan interstisial dilewati, dan tombol "Premium" disembunyikan. Saat aplikasi dibuka, `restorePurchases()` dipanggil untuk mengecek ulang langganan yang masih aktif.

> ⚠️ **Untuk produksi, wajib verifikasi struk di server.** Isi `AppConfig.receiptVerifyUrl` dengan endpoint milik Anda yang menerima
> `POST {platform, productId, verificationData, uid}`, lalu memverifikasi ke Google Play Developer API
> (`purchases.subscriptionsv2.get`) atau App Store Server API, dan membalas `{"active": true|false}`.
> Idealnya server juga menyimpan status premium per `uid` (misalnya di Firestore) dan mendengarkan notifikasi
> perpanjangan/pembatalan (Google RTDN & App Store Server Notifications). Tanpa server, status premium hanya dicek di perangkat
> dan disimpan maksimal 7 hari sebelum dicek ulang.
> Cara cepat tanpa membangun server sendiri: ganti `SubscriptionService` dengan **RevenueCat** (`purchases_flutter`).

## 4. Iklan (AdMob)

ID yang ada sekarang adalah **ID TEST resmi Google**. Sebelum rilis, ganti dengan ID milik Anda di:
- `lib/config.dart` (unit banner & interstisial untuk Android/iOS)
- `android/app/src/main/AndroidManifest.xml` (`com.google.android.gms.ads.APPLICATION_ID`)
- `ios/Runner/Info.plist` (`GADApplicationIdentifier`, dan daftar `SKAdNetworkItems` lengkap dari dokumentasi AdMob)

## 5a. Data real-time & episode resmi (tanpa data palsu)

| Bagian aplikasi | Sumber | Perlu key? |
|---|---|---|
| Katalog, poster, sinopsis, rating | AniList API (publik) | Tidak |
| **Baru Tayang** (48 jam terakhir), **Jadwal** 7 hari, hitung mundur episode berikutnya, tanggal tayang per episode | Jadwal tayang AniList (real-time) | Tidak |
| **Episode Gratis: Anime/Donghua** di beranda | Feed RSS channel YouTube resmi | Tidak |
| Episode lengkap per judul di halaman detail | YouTube Data API v3, disaring hanya dari channel resmi | **Ya** (gratis) |

Channel resmi yang dipakai (diatur di `AppConfig.officialChannels`): Muse Indonesia, Muse ID Dub,
Muse Asia, Ani-One Asia (anime), serta Tencent Video Animation dan YOUKU Animation (donghua).
Video khusus member berbayar, preview, dan highlight otomatis disaring.

**Cara mengisi API key YouTube (gratis):**
1. Buka <https://console.cloud.google.com>, lalu buat project.
2. Buka **APIs & Services → Library**, cari **YouTube Data API v3**, lalu klik **Enable**.
3. Buka **Credentials → Create credentials → API key**. Batasi key ini ke YouTube Data API v3, dan sebaiknya juga ke package
   name `com.nimora.nimora` beserta SHA-1-nya.
4. Isi `AppConfig.youtubeApiKey` di `lib/config.dart`.

Kuota gratisnya 10.000 unit per hari. Satu pencarian memakai 100 unit, dan hasilnya disimpan 6 jam per judul.
Tanpa key, halaman detail hanya bisa mencocokkan episode dari 15 unggahan terbaru tiap channel. Channel Indonesia memakai
judul berbahasa Indonesia, jadi tanpa key sebagian besar judul belum akan menemukan episodenya.
Episode yang tidak ada di channel resmi ditandai **"Belum tersedia"**. Tidak ada lagi video contoh.

## 5. Sumber konten (backend katalog)

Jika `AppConfig.catalogApiBaseUrl` kosong, aplikasi memakai katalog **AniList** (lihat 5a).
Untuk konten sungguhan, isi URL backend Anda. Backend harus menyediakan endpoint berikut:

| Endpoint | Hasil |
|---|---|
| `GET /featured` | `[Anime]` |
| `GET /latest?type=anime\|donghua` | `[Anime]` |
| `GET /popular?type=anime\|donghua` | `[Anime]` |
| `GET /search?q=...` | `[Anime]` |
| `GET /anime/{id}` | `Anime` (dengan `episodes`) |

```json
{
  "id": "123", "title": "Judul", "synopsis": "...",
  "poster": "https://.../poster.jpg", "banner": "https://.../banner.jpg",
  "type": "donghua", "genres": ["Action", "Fantasy"],
  "rating": 8.7, "year": 2025, "status": "Ongoing",
  "episodes": [
    {"id": "123-1", "number": 1, "title": "Episode 1",
     "videoUrl": "https://cdn.anda.com/123/1/master.m3u8",
     "thumbnail": "https://.../ep1.jpg", "durationSec": 1260}
  ]
}
```

`videoUrl` boleh berupa MP4 atau HLS (`.m3u8`).

> **Penting soal lisensi:** pastikan Anda punya hak/lisensi distribusi untuk setiap anime/donghua yang ditayangkan.
> Google Play dan App Store akan menolak atau menghapus aplikasi yang memutar konten bajakan, dan AdMob akan menonaktifkan akun iklannya.

## 6. Sebelum rilis

- Ganti nama/ikon aplikasi (`flutter_launcher_icons`), lalu `applicationId` / bundle ID (`com.nimora.nimora`) ke milik Anda
- Siapkan signing key rilis Android (`android/key.properties`)
- Siapkan Kebijakan Privasi (wajib untuk login Google, iklan, dan langganan)

## 7. Build otomatis di GitHub Actions

| Workflow | Kapan jalan | Hasil |
|---|---|---|
| `build-android.yml` | push ke `main`, pull request, tag `v*`, atau manual | Analyze, test, lalu APK di tab **Actions → run → Artifacts** (`anime-desk-apk`) |
| `build-ios.yml` | manual, atau push ke `main` yang mengubah kode | Bukti kompilasi iOS tanpa signing (`Runner-unsigned.zip`) |

- Flutter memakai `channel: stable` (versi terbaru). **Jangan** mengunci ke versi lama:
  `pubspec.lock` butuh Dart ≥ 3.8, dan kodenya memakai sintaks Dart 3.7+.
- Jangan menghapus `pubspec.lock`. File ini yang membuat versi paket di CI sama persis dengan versi lokal.
- **APK bertanda tangan rilis (opsional):** buat keystore dengan `scripts/generate-keystore.sh`, lalu isi
  Secrets repo (Settings → Secrets and variables → Actions): `KEYSTORE_BASE64` (`base64 -w0 keystore.jks`),
  `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`. Tanpa Secrets, APK ditandatangani dengan kunci debug.
- Rilis: `git tag v1.1.0 && git push origin v1.1.0`. APK otomatis dilampirkan ke GitHub Release.
