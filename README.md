# HavenHelium (`9.5.0`)

**[Helium](https://github.com/Amnibro/helium) powers Haven’s mobile client.** The [shared application modules](src/) are written in Helium through Gold. They handle chat, accounts, calls, rendering, games and settings for Android and iOS. The same application runs in the Linux SDL3 preview.

### How to read the language breakdown

GitHub’s Languages panel omits both source extensions in this repository. Gold produces a matching `.he` file for each `.gold` module. Counting both would count the same logic twice.

| Source | Files | Purpose |
| --- | ---: | --- |
| [Gold and Helium](src/) | 203 pairs | 142 application modules and 61 tests |
| [Android bindings in Gold and Helium](android/bridge/android.gold) | 1 pair | Activity, push receiver, video player, foreground service and framework callbacks |
| [Objective-C, C and Swift](ios/) | 17 | iOS integration, app entry point, widgets, share and push extensions |
| Shell | 2 | Local Android and iOS builds |

Android builds the shared UI into `libmain.so`. A Helium program emits the Android component classes directly. The repository contains no Haven Java source. Gradle still compiles the upstream SDL Android runtime from the external SDK.

The [Linguist contribution guide](https://github.com/github-linguist/linguist/blob/main/CONTRIBUTING.md#adding-a-language) describes how GitHub adds languages to its registry. The repository declares its extensions in [.gitattributes](.gitattributes).

No ads. The interface is drawn natively. A system web view opens only for inline YouTube, sign-up human checks, server game pages and EasyBot JavaScript. Google push delivery is optional next to UnifiedPush.

## Highlights

- **Voice and video routing** The client checks the server’s ICE policy before joining or rejoining. A relay-only call requires a usable IPv4 TURN endpoint over UDP. The Android emulator exchanged encrypted audio and video with the desktop client through a local TURN server. TCP-only relay configurations display an error.
- **Small native footprint:** `21.5 MB` Android APK for `arm64-v8a` and `x86_64` together (`16 KB` `LOAD 0x4000` + `zipalign -P 16`). See [measurements against the Kotlin app](#measured-against-the-kotlin-app).
- **Mobile UI and icon coverage (68 mapped icons)** Bundled official Haven `v9.4.4` vector icon TTFs across all `4` icon packs (`Native`, `Line`, `Glyphs`, `Emoji`), `51` theme presets + live `RGB`, `Braid` cross-theme corners, `4` avatar shapes (`Circle`, `Rounded`, `Hex`, `Diamond`), custom chat wallpaper, `Original` side-drawer layout, `Amniview` 4-tab Focus layout, and automatic `3`-pane unfolded/tablet layout (`>= 600dp`).
- **Exact Android `sp`/`dp` scaling & gestures:** Honors system `fontScale` live (`--haven-fscale` / `scale.txt`), single tap keeps messages calm, long hold (`>= 420ms` + native Android/iOS haptic) opens Message Actions, double-tap quick-reacts (configurable emoji & own-message action), swipe left/right replies or quotes (configurable sensitivity), and channel/server long-holds open their action sheets.
- **Complete Haven protocol & rich features:** `6` auth modes (login, register, guest, 2FA/TOTP, recovery key, forced password change), live `/api/health` server icon & name discovery, Forum Card/Gallery view + New Post composer, Guild Pages/Docs, Markdown + spoilers + polls + bot buttons + threads + search + pins + read/channel receipts, GIF search (`/api/gif/trending`, `/api/gif/search`), Sticker picker (`/api/stickers`), EmoteWords auto-wrap, local EasyBot script engine, LinkGuard phishing guard, 4-step Walkthrough, Lightbox zoom/pan/save, **native Opus/SpeexDSP/VP8/DTLS WebRTC**, **hybrid X25519 + ML-KEM/ML-DSA E2E encryption**, **server-assisted Auto-Translate** (`10` languages), **Friends**, **`69` live Server/Admin/Mod/Account panels**, and **`41` persisted preferences**.
- **Hardened mobile security (`sec_vault.he`):** Hardware-backed JWT token vault (`AndroidKeyStore` AES-256-GCM delivered over a one-shot anonymous kernel pipe FD / iOS Keychain `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` scrubbed via `unsetenv` & `memset_s`) encrypting tokens at rest in `servers.json` (`enc1:` AES-256-GCM bound to server URL as AAD, with silent legacy migration), salted PBKDF2-HMAC-SHA256 App Lock PIN (`hvpin1$`, 10,000 iters, constant-time verify), HTTPS-by-default with LAN-only cleartext enforcement (`usesCleartextTraffic="false"` + `network_security_config.xml` + iOS ATS + Helium socket-level guard), per-server optional TOFU / SPKI SHA-256 TLS certificate pinning (`cert_pins.json`, enforced via TLS `t.want` before any request), and zero-disk-token in-RAM UnifiedPush registration.
- **Built-in offline arcade & utilities:** `16` offline mini-games, including `2048`, `Snake`, `Minesweeper`, `Hexsweeper`, `Tetris`, `Connect Four`, `Checkers`, `Chess`, `Sudoku`, `Solitaire`, `Bejeweled`, `Color Blast` and `Tower Defense`, with persisted best scores + all `4` offline utilities (`Calculator`, `Quick Notes`, `Scribblepad` with PNG upload, `Stopwatch & Timer`).
- **Native Android & iOS OS bridges:** In-app video playback (`VideoViewerActivity` / `AVPlayerViewController`) with Picture-in-Picture, Android `VoiceKeepAliveService` (`microphone|mediaProjection`), Android `MediaProjection` mobile screen sharing, Biometric/PIN App Lock (`KeyguardManager` / `LAContext`), Clipboard image paste, Gallery/Photos image save, `8` dynamic themed launcher icons, and Android **UnifiedPush** without Google services (`UnifiedPushReceiver`).

## Measured against the Kotlin app

Release builds of Kotlin Haven `9.4.4` and Helium `9.5.0` ran on the same x86_64 Android 15 emulator with the same server, account and channel. Each app had two rounds and ten starts. MB means 1,000 KB.

| | Kotlin 9.4.4 | Helium 9.5.0 | Reason |
| --- | --- | --- | --- |
| Late frames while scrolling | 34 of 2,657 (1.28%) | 3 of 2,764 (0.11%) | One native draw pass per frame |
| Processor time for the same scrolling | 1.6 to 1.7 s | 0.8 s | No view tree to measure and lay out |
| Memory after scrolling | 102 to 103 MB | 69 to 70 MB | Native memory grew 29 MB in the Kotlin app and 1 MB here |
| Memory in the background | 77 MB | 65 to 67 MB | The Kotlin app keeps most of what scrolling added |
| Threads | 56 to 57 | 35 to 36 | No image loader or web request thread pools |
| Launch to first frame | 243 to 338 ms, median 298 | 168 to 362 ms, median 241 | Less Java code to load. The ranges overlap |
| Installed app code | 67.0 MB | 47.3 MB | Smaller package |
| Download with every processor type | 57.7 MB (4 types) | 21.5 MB (2 types) | Two of the four types account for 18.9 MB |
| Download with `arm64-v8a` and `x86_64` only | 38.8 MB | 21.5 MB | Less Java code, smaller resources and compressed libraries |
| Share of the download an `arm64-v8a` phone uses | 26.0 MB | 12.7 MB | Same |
| **Memory 15 s after launch** | **52 MB** | **65 MB** | Fonts, emoji and interface tables load up front |
| **Memory 40 s after launch** | **52 MB** | **54 MB** | Startup memory has been returned |
| **Processor use at rest on screen** | **0 to 0.1%** | **0.3 to 0.35%** of one core | The app's loop checks for work about every 0.22 s |
| **Processor use in the background** | **0.03 to 0.07%** | **0.17 to 0.2%** of one core | The loop checks about every 0.28 s |
| **Stored app data** | **0.9 to 1.7 MB** | **11.2 MB** | Fonts and certificates stay unpacked for a faster launch |

The Kotlin app is lighter in the five bold rows. The Helium app has no 32-bit build. Phones with a 32-bit system stay on Kotlin `9.4.5`.

## Host from a phone

Android phones can run a private Haven server from the app. Tap **Host a Server**, type a name and tap **Start my server**. The phone creates the account and shows a code. Friends scan it, type a name and tap **Join**.

- `libhavenhost.so` is a separate Helium program with SQLite built in. It adds about 1.8 MB to the APK and uses no JavaScript engine.
- `HostService` keeps the server running with the app closed. It restarts the server after a crash or an app update. After a reboot the server returns once the phone is unlocked.
- Phones remember each server's Wi-Fi and Cloudflare addresses. They move between them on their own after checking that it is the same server. Scanning the code again does the same.
- Chats, files and keys live in the app's private `haven-host` folder. Uninstalling the app deletes them.
- **My sign-in** shows the address, name and password for opening the same account on another device.
- Phones on the same Wi-Fi or private network connect directly over HTTP on port 3000.
- Friends away from the host's Wi-Fi connect through a free Cloudflare quick tunnel that the phone opens for itself. No account, router setup or other server is involved. Traffic is encrypted to Cloudflare and Cloudflare can read channel traffic. The address stays the same across restarts while Cloudflare keeps the tunnel. **Switch to Wi-Fi only** turns it off. A new address can take several minutes to open. Until then the invite button reads **Send a Wi-Fi invite** and friends on the same Wi-Fi can join.
- The app remembers up to seven addresses for each phone server and moves between Wi-Fi and the public address after the server proves its identity.

The phone server covers accounts, invites, channels, direct messages, files, search, voice signaling and moderation. Role editing, badges, calendars, docs, webhooks and bots need the full Haven server. Hosting requires Android.

| Module | Purpose |
| --- | --- |
| [host_main.gold](src/host_main.gold) | Entry point, HTTP routes and event loop |
| `host_api`, `host_on`, `host_door` | Accounts, socket events and joining |
| `host_log`, `host_find`, `host_files` | Messages, search and uploads |
| `host_voice`, `host_group`, `host_staff`, `host_own` | Calls, group chats, moderation and server settings |
| [host_link.gold](src/host_link.gold) | Status file and network changes |
| [host_tunnel.gold](src/host_tunnel.gold) | Cloudflare quick tunnel client |
| [mob_host.gold](src/mob_host.gold) | Hosting controls in the app |

## Repository Structure

```text
Haven-Helium/
├── src/                  # Shared Helium (.he) and Gold (.gold) modules and tests
├── app/
│   ├── fonts/            # Archivo, Atkinson Hyperlegible, DejaVuSans, DejaVuSansMono, Haven icon TTFs + licenses
│   └── certs/            # Bundled root CA bundle
├── android/              # Android Gradle wrapper, Helium Android bindings, 8 adaptive launcher icons, 16 KB build.sh
├── ios/                  # XcodeGen project.yml, ios_main.c, ios_bridge.m, build.sh
├── ARCHITECTURE.md       # Full architecture diagrams, module map, IPC protocol & storage schema
├── PARITY_AUDIT.md       # Item-by-item audit vs the original Haven Android app
└── LICENSE
```

## Building

### Prerequisites
- Helium compiler (`hcn`) and runtime header (`hrt.h`)
- Android requires JDK 17, Android SDK (API 36), NDK r27+, CMake, Ninja, `unzip`, `goose_gfx` (SDL3 + Nuklear), and prebuilt static libraries for `arm64-v8a` and `x86_64` (`harfbuzz`, `freetype`, `png16`, `opus`, `speexdsp`). Place the libvpx 1.15.0 source under `$HV_BUILD/src/libvpx-1.15.0`. Place the SQLite amalgamation (`sqlite3.c`, `sqlite3.h`) under `$HV_BUILD/src/sqlite`. The default build root is `~/.cache/haven-helium-android`.
- For iOS: macOS with Xcode 16+, `xcodegen`, and `arm64` static libraries.

### Android (`arm64-v8a` and `x86_64`, `16 KB` aligned)
```bash
HCN=/path/to/hcn HRT=/path/to/hrt.h ./android/build.sh
```

The Android build stages a private copy of the Helium library in `$HV_BUILD/arm64-95/input-lib`. The [input adapter](android/input_runtime.gold) decodes JNI surrogate pairs before SDL text reaches the editor. [The editor](src/mob_entry.gold) applies keyboard events in order and keeps cursor movement and deletion on grapheme boundaries.

Run the editor regression test after an Android build with the same compiler and build directory.

```bash
cd src
HC_LIB="$HV_BUILD/arm64-95/input-lib" "$HCN" build t_entry.he -o "$HV_BUILD/t_entry"
"$HV_BUILD/t_entry" android
```

Use the VP8 archive built by the Android project. A cached archive with optional ARM instructions enabled and runtime CPU detection disabled can crash when the camera starts. Run the Gold verifier on the packaged APK to check its embedded libvpx configuration.

```bash
hcn build android/verify_vp8.he -o /tmp/haven-verify-vp8
/tmp/haven-verify-vp8 android/app/build/outputs/apk/debug/app-debug.apk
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
- [PARITY_AUDIT.md](PARITY_AUDIT.md) — Audit of icons, layouts, preferences, games, utilities, security controls and OS bridges vs the original Haven Android app.
