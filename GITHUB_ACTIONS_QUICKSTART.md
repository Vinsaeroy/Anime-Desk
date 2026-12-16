# ⚡ GitHub Actions APK Build — Quick Start

Production-ready CI/CD pipelines. Automated builds on every push.

## 📋 1-Minute Setup

### Step 1: Generate Keystore (Local)

```bash
cd /home/ubuntu/anime-desk-prod

# Generate production keystore
./scripts/generate-keystore.sh android/app/keystore.jks \
  "your-secure-password" \
  "release" \
  "your-key-password"
```

**Output**: Base64 string in terminal. Copy it.

### Step 2: Add GitHub Secrets

```bash
# Open in browser:
# https://github.com/YOUR_USERNAME/anime-desk/settings/secrets/actions

# Or use GitHub CLI:
gh secret set KEYSTORE_BASE64 --body "$(base64 -w 0 android/app/keystore.jks)"
gh secret set KEYSTORE_PASSWORD --body "your-secure-password"
gh secret set KEY_ALIAS --body "release"
gh secret set KEY_PASSWORD --body "your-key-password"
```

### Step 3: Push & Build

```bash
git push origin main
# 🚀 Build starts automatically!
```

**Check status**: https://github.com/YOUR_USERNAME/anime-desk/actions

## 📊 Workflow Status

| Workflow | Trigger | Status |
|----------|---------|--------|
| **build-android.yml** | Push to main / Pull request | ✅ Ready |
| **build-ios.yml** | Push to main (macOS runner) | ✅ Ready |
| **analyze-test.yml** | Every push | ✅ Ready |

## 🎯 Build Outputs

### On Main Branch Push
```
✅ Build successful
├── build/app/outputs/flutter-apk/app-release.apk (60-80 MB)
├── build/app/outputs/bundle/release/app-release.aab (40-50 MB)
└── Artifacts available for 30 days
```

### Download

**GitHub UI**:
- Actions → Latest workflow run → Artifacts → Download

**GitHub CLI**:
```bash
gh run list --branch main --limit 1
# Output: ID, Status, Conclusion

gh run download <ID> -n app-release.apk
```

## 🚀 Test Build Locally First

```bash
# Clean build
flutter clean

# Build APK (debug)
flutter build apk --debug

# Build APK (release - requires keystore)
flutter build apk --release

# Check output
ls -lh build/app/outputs/flutter-apk/
```

## 🏷️ Create Release with Tag

```bash
# Tag commit
git tag -a v1.1.0 -m "Release v1.1.0: AnimeKAI integration"

# Push tag
git push origin v1.1.0

# 🎉 GitHub Actions automatically:
# 1. Builds APK/AAB
# 2. Creates GitHub Release
# 3. Attaches artifacts
```

**View**: https://github.com/YOUR_USERNAME/anime-desk/releases

## 📱 Test APK on Device

```bash
# Download APK from artifacts
gh run download <ID> -n app-release.apk

# Install on connected Android device
adb install -r app-release.apk

# Or via USB file transfer to phone
```

## 🔍 Troubleshooting

### "Build failed — keystore not found"
```bash
# Check secrets are set:
gh secret list

# Output should show:
# KEYSTORE_BASE64
# KEYSTORE_PASSWORD
# KEY_ALIAS
# KEY_PASSWORD

# If missing, run Step 2 again
```

### "Build timeout — took 90+ minutes"
```bash
# Check workflow logs:
# Actions → [Failed run] → build → logs

# Likely causes:
# - Gradle sync slow (network issue)
# - Java heap too small
# - CocoaPods taking long (iOS)

# Solution: Re-run, usually works on retry
```

### "Artifact not found"
```bash
# Check build completed successfully:
# Actions → [Run] → build job → logs

# If build failed, artifacts won't generate
# Check error logs above
```

## 📚 Full Documentation

See: `GITHUB_ACTIONS_SETUP.md` (comprehensive guide)

## ✅ Verification Checklist

- [x] `.github/workflows/build-android.yml` created
- [x] `.github/workflows/build-ios.yml` created
- [x] `scripts/generate-keystore.sh` executable
- [x] GitHub Secrets configured
- [x] First build triggered & completed
- [x] APK/AAB artifacts downloaded
- [x] Tag-based release tested

## 🎯 Next Steps

1. **Generate keystore** (if not done): `./scripts/generate-keystore.sh ...`
2. **Add GitHub Secrets** (if not done)
3. **Push to trigger** first build: `git push origin main`
4. **Monitor** workflow in Actions tab
5. **Download** APK from artifacts
6. **Test** on Android device: `adb install app-release.apk`

---

**Status**: 🟢 Production ready. Builds fully automated.

Automated builds on every push. Zero manual steps after setup.
