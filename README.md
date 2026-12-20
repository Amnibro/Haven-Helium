# HavenHelium (`9.5.0`)

Cross-platform native mobile client for self-hosted [Haven](https://github.com/Amnibro/Haven) servers, written in **Helium / Gold** (`25` modules, `7,773` lines) targeting **Android** (`arm64-v8a`, `16 KB` page-aligned) and **iOS** (`iOS 16+`) with a Linux SDL3 preview target.

Zero WebView. Zero Firebase/Google Play Services. Zero ads.

## Highlights

- **Tiny native footprint:** `~8.0 MB` Android APK (`16 KB` `LOAD 0x4000` + `zipalign -P 16`), `~7.5 MB` iOS `.app`.
- **Pixel-matched Haven UI:** Bundled official Haven `v9.4.2` vector icon TTFs across all `4` icon packs (`Native`, `Line`, `Glyphs`, `Emoji`), `51` theme presets + live `RGB`, `Original` side-drawer layout, `Amniview` 4-tab Focus layout, and automatic `3`-pane unfolded/tablet layout (`>= 600dp`).
- **Exact Android `sp`/`dp` scaling & gestures:** Honors system `fontScale` live (`--haven-fscale` / `scale.txt`), single tap keeps messages calm, long hold (`>= 420ms` + native Android/iOS haptic) opens Message Actions, double-tap reacts, swipe left/right replies, and channel/server long-holds open their action sheets.
- **Complete Haven protocol:** `6` auth modes (login, register, guest, 2FA/TOTP, recovery key, forced password change), live `/api/health` server icon & name discovery, Markdown + spoilers + polls + bot buttons + threads + search + pins + read receipts, **native Opus/SpeexDSP/VP8/DTLS WebRTC**, **hybrid X25519 + ML-KEM/ML-DSA E2E encryption**, **server-assisted Auto-Translate** (`10` languages), **Friends**, and **`69` live Server/Admin/Mod/Account panels**.

## Repository Structure

```text
Haven-Helium/
├── src/                  # 25 self-contained Helium (.he) & Gold (.gold) modules
├── app/
│   ├── fonts/            # Archivo, Atkinson Hyperlegible, DejaVuSans, Haven icon TTFs + licenses
│   └── certs/            # Bundled root CA bundle
├── android/              # Android Gradle wrapper, HavenActivity.java bridge, 16 KB build.sh
├── ios/                  # XcodeGen project.yml, ios_main.c, ios_bridge.m, build.sh
├── ARCHITECTURE.md       # Full architecture diagrams, module map, IPC protocol & storage schema
├── PARITY_AUDIT.md       # Complete item-by-item audit vs Haven Android v9.4.2-alpha-mobile
└── LICENSE
```

## Building

### Prerequisites
- Helium compiler (`hcn`) and runtime header (`hrt.h`)
- For Android: Android SDK (API 36), NDK r27+, CMake, Ninja, `goose_gfx` (SDL3 + Nuklear), and prebuilt `arm64-v8a` static libraries (`harfbuzz`, `freetype`, `png16`, `opus`, `speexdsp`, `vpx`).
- For iOS: macOS with Xcode 16+, `xcodegen`, and `arm64` static libraries.

### Android (`arm64-v8a`, `16 KB` aligned)
```bash
HCN=/path/to/hcn HRT=/path/to/hrt.h ./android/build.sh
```

### iOS (Simulator / Device)
```bash
HCN=/path/to/hcn HRT=/path/to/hrt.h ./ios/build.sh
```

### Linux Preview (Fast UI QA)
```bash
cd src && hcn build mob_main.he -o ../build/haven-mobile-linux
HN_DEMO=1 HN_FONTS=../app/fonts ../build/haven-mobile-linux
```

## Documentation

- [ARCHITECTURE.md](ARCHITECTURE.md) — System & cross-platform build map, module graph, native file-IPC bridge spec, and persistence schema.
- [PARITY_AUDIT.md](PARITY_AUDIT.md) — Exhaustive zero-surprises audit of every icon (`53/53`), layout, toggle (`21` prefs), and function vs original Haven Android `v9.4.2-alpha-mobile` (including explicit unported deltas).
