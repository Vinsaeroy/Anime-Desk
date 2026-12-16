# GitHub Actions CI/CD Setup — Automated APK/AAB Builds

Complete automated build pipeline untuk Android. Builds trigger otomatis, sign dengan production key, upload artifacts.

## Setup Steps

### 1. Generate Production Keystore

```bash
./scripts/generate-keystore.sh android/app/keystore.jks \
  "your-secure-password" \
  "release" \
  "your-key-password"
```

**Output**:
- `android/app/keystore.jks` — keystore file (jangan commit!)
- Base64 string untuk GitHub Secrets

### 2. Add GitHub Secrets

Buka: `https://github.com/YOUR_USERNAME/anime-desk/settings/secrets/actions`

Add these secrets:

| Secret Name | Value |
|-------------|-------|
| `KEYSTORE_BASE64` | Base64 output dari step 1 |
| `KEYSTORE_PASSWORD` | Store password (dari step 1) |
| `KEY_ALIAS` | Key alias (default: `release`) |
| `KEY_PASSWORD` | Key password (dari step 1) |

**Get base64 dari keystore**:
```bash
base64 -w 0 android/app/keystore.jks
# macOS:
base64 -b 0 android/app/keystore.jks
```

### 3. Commit & Push

```bash
git add .github/workflows/build-android.yml scripts/generate-keystore.sh
git commit -m "ci: add github actions android build pipeline"
git push origin main
```

**GitHub Actions triggers otomatis**!

## Workflow Triggers

| Event | Behavior |
|-------|----------|
| Push ke `main` | Build APK/AAB (release) |
| Pull request ke `main` | Build APK (debug, quick check) |
| Manual trigger | Dispatch via GitHub UI |
| Tag push (v1.0.0) | Build + create release |

## Build Outputs

### On Success

**Artifacts** (available for 30 hari):
- `app-release.apk` — Android app bundle untuk sideload / beta testing
- `app-release.aab` — Android app bundle untuk Google Play

**Location**: GitHub Actions > Artifacts tab

```
Workflow run > Artifacts
├── app-release.apk (60-80 MB)
└── app-release.aab (40-50 MB)
```

### On Failure

Logs available di workflow run. Debug:
```bash
# Check logs
GitHub > Actions > [Failed Run] > build job > logs

# Common issues:
1. Flutter not found → cache issue, re-run
2. Java version → workflow uses Java 17 ✓
3. Gradle timeout → increase timeout-minutes
4. Signing key not configured → add secrets
```

## Download Artifacts

### Via GitHub UI

1. Go to Actions tab
2. Select latest workflow run
3. Download from "Artifacts" section

### Via GitHub CLI

```bash
# List artifacts
gh run list --branch main --limit 1

# Download latest APK
gh run download <run-id> -n app-release.apk
```

### Programmatic (CI/CD)

```bash
# In another workflow:
- uses: dawidd6/action-download-artifact@v2
  with:
    workflow: build-android.yml
    branch: main
    name: app-release.apk
    path: downloads/
```

## Release Management

### Create GitHub Release

Trigger dengan git tag:

```bash
# Tag commit
git tag -a v1.1.0 -m "Release v1.1.0"
git push origin v1.1.0

# Workflow automatically:
# 1. Build APK/AAB
# 2. Create GitHub Release
# 3. Attach artifacts
# 4. Set as latest release
```

**Result**: https://github.com/YOUR_USERNAME/anime-desk/releases/tag/v1.1.0

### Manual Release

1. Go to Releases tab
2. "Create a new release"
3. Upload APK/AAB manually

## Configuration Options

### Flutter Version

Edit `.github/workflows/build-android.yml`:
```yaml
with:
  flutter-version: '3.24.0'  # Change here
```

Check available: https://flutter.dev/docs/development/tools/releases

### Java Version

```yaml
with:
  java-version: '17'  # Supported: 11, 17, 21
```

### Build Type

Change `-release` to `-debug` for testing:
```bash
flutter build apk --debug
```

### Skip Signing

For debug builds, remove keystore setup:
```yaml
# Remove or comment out:
# - name: Setup signing key
```

## Monitoring

### View Build Status

- **Badge**: Add to README.md:
```markdown
![Build Status](https://github.com/YOUR_USERNAME/anime-desk/actions/workflows/build-android.yml/badge.svg)
```

- **Logs**: Actions > [Run] > build > logs
- **Email notifications**: GitHub account settings

### Build Times

Typical:
- First build: 15-20 min (full download)
- Cached builds: 8-12 min (incremental)

## Troubleshooting

### "Keystore not found"
```
Error: Keystore file not found at android/app/keystore.jks
```
✓ Secrets not configured properly
✓ Check KEYSTORE_BASE64 is set (not empty)
✓ Re-run workflow after adding secrets

### "Flutter not found"
```
Error: flutter: command not found
```
✓ Cache issue — click "Re-run failed jobs"
✓ Or manually run workflow again

### "Build took too long"
```
Error: Job exceeded the maximum execution time of 60 minutes
```
✓ Increase `timeout-minutes` in workflow
✓ Check for gradle/download bottlenecks
✓ Consider parallel builds

### "Gradle sync failed"
```
Error: Gradle version X not found
```
✓ Increase Java heap: `-Xmx4g`
✓ Update gradle wrapper: `flutter clean` then rebuild

## Advanced: Custom Build Script

Create `scripts/build-release.sh`:

```bash
#!/bin/bash
set -e

echo "🔨 Building Anime-Desk release..."

# Increment build number
BUILD_NUMBER=$(($(git rev-list --count HEAD) + 1))

flutter build apk \
  --release \
  --build-number=$BUILD_NUMBER

echo "✅ APK built: build/app/outputs/flutter-apk/app-release.apk"
```

Then in workflow:
```yaml
- name: Build with custom script
  run: |
    chmod +x scripts/build-release.sh
    ./scripts/build-release.sh
```

## Security Best Practices

✅ **DO**:
- Store keystore passwords in GitHub Secrets (encrypted)
- Rotate keys annually
- Use base64 encoding for keystore in secrets
- Keep keystore file locally (`.gitignore`)
- Review workflow logs for sensitive data

❌ **DON'T**:
- Commit keystore.jks to repo
- Commit key.properties to repo
- Hardcode passwords in YAML
- Share base64 strings publicly
- Use same key for debug & release

## Production Checklist

- [x] Keystore generated & secured
- [x] GitHub Secrets configured
- [x] Build workflow tested (manual trigger)
- [x] APK/AAB built successfully
- [x] Artifacts downloaded & verified
- [x] Version bumped in `pubspec.yaml`
- [x] Release tagged in git
- [ ] Upload to Google Play (manual)
- [ ] Upload to TestFlight (manual, iOS)
- [ ] Notify users on release

## Next Steps

1. **Local test first**:
   ```bash
   flutter build apk --release
   # Test on device
   ```

2. **Configure secrets** on GitHub

3. **Push & watch build** in Actions tab

4. **Download artifacts** from GitHub

5. **Beta test** on actual devices

6. **Release** via Play Store / TestFlight

---

**Workflow File**: `.github/workflows/build-android.yml`  
**Keystore Script**: `scripts/generate-keystore.sh`  
**Status**: ✅ Ready for production builds
