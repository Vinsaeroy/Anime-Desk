# Anime-Desk × AnimeKAI Integration

Integrasi lengkap AnimeKAI REST API ke aplikasi Anime-Desk Flutter. Fitur:
- Fetch anime dari home page (banner, latest, trending)
- Search anime dengan keyword
- Fetch detail anime lengkap
- Stream episode dengan multiple servers & language options
- Support m3u8, skip times, subtitle tracks

## Setup

### 1. AnimeKAI API Server

Deploy backend AnimeKAI terlebih dahulu:

```bash
# Clone repo
git clone https://github.com/liostark99-code/AnimeKAI-API.git
cd AnimeKAI-API

# Install dependencies
pip install -r requirements.txt

# Run server
python app.py
# Server akan berjalan di http://localhost:5000
```

Endpoints yang tersedia:
- `GET /api/home` — banner, latest_updates, trending
- `GET /api/most-searched` — trending keywords
- `GET /api/search?keyword=X` — search results
- `GET /api/anime/<slug>` — detail anime + ani_id
- `GET /api/episodes/<ani_id>` — episode list + tokens
- `GET /api/servers/<ep_token>` — available servers (sub/dub)
- `GET /api/source/<link_id>` — direct m3u8 + skip times

### 2. Configure Anime-Desk

Edit `lib/config.dart`:

```dart
static const catalogApiBaseUrl = 'http://localhost:5000';
// Jika production, ganti dengan URL server:
// static const catalogApiBaseUrl = 'https://api.yoursite.com';
```

Atau via environment variable saat build:
```bash
flutter build apk --dart-define=CATALOG_API_BASE_URL=http://localhost:5000
```

### 3. Run Anime-Desk

```bash
# Get dependencies
flutter pub get

# Run dev
flutter run

# Build APK
flutter build apk

# Build iOS
flutter build ios
```

## Architecture

### Models & Data Layer

**`lib/models/anime.dart`** — Core models:
- `Anime` — info anime (title, poster, banner, genres, rating, episodes)
- `Episode` — episode metadata (number, title, videoUrl)
- `AnimeType` — enum (anime, donghua)

**`lib/data/animekai_repository.dart`** — Adapter untuk AnimeKAI API:
- Implements `CatalogRepository` interface
- Map AnimeKAI endpoints → Anime model
- Auto-fetch episodes dengan streaming URLs

**`lib/services/episodes_service.dart`** — Advanced episode service:
- `AnimeKaiEpisode` — episode dengan token & language info
- `AnimeKaiServer` — server info (sub/dub/etc)
- `StreamingSource` — m3u8/mp4 URLs dengan quality info
- `SubtitleTrack` — subtitle tracks
- `SkipTime` — opening/ending skip times
- `EpisodesService` — service untuk fetch episodes & resolve streams

### Data Flow

```
CatalogRepository.create()
  ↓
AppConfig.catalogApiBaseUrl contains 'animekai' or 'localhost:5000'
  ↓
AnimeKaiRepository instance
  ↓
featured(), latest(), popular(), search(), detail()
  ↓
AnimeKAI API endpoints
  ↓
Anime model populated
```

Untuk episode streaming:

```
Player Screen
  ↓
EpisodesService.getEpisodeStreamUrl(aniId, episodeNumber)
  ↓
1. fetchEpisodes(aniId) → GET /api/episodes/<ani_id>
  ↓
2. fetchServers(epToken) → GET /api/servers/<ep_token>
  ↓
3. resolveSource(linkId) → GET /api/source/<link_id>
  ↓
m3u8 URL + skip times + subtitles
  ↓
Video Player (Chewie/VideoPlayer)
```

## Usage

### Fetch Featured Anime

```dart
final repo = CatalogRepository.create(); // → AnimeKaiRepository
final featured = await repo.featured();
// banner, latest updates, trending → Anime[]
```

### Search Anime

```dart
final results = await repo.search('Naruto');
// returns List<Anime> with search results
```

### Get Anime Details + Episodes

```dart
final anime = await repo.detail('demon-slayer-kimetsu-no-yaiba');
// anime.id → ani_id dari AnimeKAI
// anime.episodes → Episode[] dengan m3u8 URLs

// atau manual:
final service = EpisodesService(baseUrl: 'http://localhost:5000');
final fullData = await service.getFullEpisodeData('123456', 1);
// fullData.episode → AnimeKaiEpisode
// fullData.servers → Map<String, List<AnimeKaiServer>>
// fullData.sourceData → (embedUrl, sources[], subtitles[], skipTimes[], downloadUrl)
```

### Stream Episode

```dart
final streamUrl = await service.getEpisodeStreamUrl(
  aniId: '123456',
  episodeNumber: 1,
  preferredLang: 'sub', // atau 'dub'
);
// returns m3u8 URL untuk Chewie/VideoPlayer

// Dengan skip times:
final data = await service.resolveSource(linkId);
data.skipTimes.forEach((skip) {
  print('${skip.type}: ${skip.start}s - ${skip.end}s');
});
```

## Integration Checklist

- [x] AnimeKaiRepository — fetch home, search, detail
- [x] Episode fetching dengan server resolution
- [x] M3u8 streaming URL extraction
- [x] Support sub/dub language selection
- [x] Skip times (opening/ending) parsing
- [x] Subtitle tracks support
- [x] Catalog factory routing (auto-detect AnimeKAI)
- [ ] Player screen integration (TODO: custom player UI)
- [ ] Offline episode caching (TODO: hive/sqflite)
- [ ] Watch history & continue watching (TODO: local DB)
- [ ] Bookmarks/favorites (TODO: local DB + sync)

## Troubleshooting

### API tidak terhubung
```
Error: HTTP 404 / 500 saat memuat /api/home
```
✓ Cek AnimeKAI server berjalan: `curl http://localhost:5000/`
✓ Cek catalogApiBaseUrl di config.dart
✓ Cek firewall/network access

### Episode tidak ada URL streaming
```
Error: Tidak ada streaming source ditemukan
```
✓ AnimeKAI API server mungkin hit rate limit (enc-dec.app)
✓ Wait 5-10 menit, coba lagi
✓ Cek manual di http://localhost:5000/api/source/<link_id>

### Model parsing error
```
NoSuchMethodError: Instance of 'Null' has no method 'toInt'
```
✓ AnimeKAI HTML parse hasil berubah
✓ Update `parse_info_spans()` & parsing logic di app.py
✓ Check AnimeKAI website untuk perubahan structure

### CORS error (web platform)
```
Access to XMLHttpRequest blocked by CORS policy
```
✓ AnimeKAI API sudah enable CORS di app.py (`CORS(app)`)
✓ Jika custom proxy: config CORS headers di reverse proxy (Nginx/Cloudflare)

## Performance Tuning

### Reduce API calls
```dart
// Cache episode list (5 min)
final episodes = await service.fetchEpisodes(aniId);
// Reuse episodes untuk multiple calls

// Lazy load: fetch source hanya saat user klik play
final sourceData = await service.resolveSource(linkId);
```

### Parallel requests
```dart
// Fetch servers untuk multiple episodes sekaligus
final serversFutures = episodes.map(
  (ep) => service.fetchServers(ep.token)
);
final serversList = await Future.wait(serversFutures);
```

### Client timeout config
```dart
// Tune di EpisodesService._get():
final res = await _client.get(uri).timeout(const Duration(seconds: 30));
// Increase jika network lambat
```

## API Limitations

- **Rate limiting**: enc-dec.app (encryption service) punya rate limit
- **Cache**: AnimeKAI homepage hasil cache-able 1-5 menit
- **Availability**: Depends on animekai.to availability
- **Stream quality**: Limited ke quality yang ada di server provider

## Security Notes

⚠️ **AnimeKAI API public** — jangan hardcode sensitive data
⚠️ **CORS enabled** — beware of token theft pada web platform
⚠️ **User-Agent rotation** — AnimeKAI server block bot traffic

## License

Anime-Desk: Flutter app license
AnimeKAI-API: Per original repo license

---

Need help? Check:
- [AnimeKAI-API](https://github.com/liostark99-code/AnimeKAI-API)
- [Anime-Desk](https://github.com/Vinsaeroy/Anime-Desk)
- Flutter docs: https://flutter.dev
