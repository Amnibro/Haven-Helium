# HavenHelium (`9.5.0`+ - `9.6.0`+ recommended)

**[Helium](https://github.com/Amnibro/helium) powers Haven’s mobile client.** The [shared application modules](src/) are written in Helium through Gold. They handle chat, accounts, calls, rendering, games and settings for Android and iOS. The same application runs in the Linux SDL3 preview.

### How to read the language breakdown

GitHub’s Languages panel omits both source extensions in this repository. Gold produces a matching `.he` file for each `.gold` module. Counting both would count the same logic twice.

| Source | Files | Purpose |
| --- | ---: | --- |
| [Gold and Helium](src/) | 208 pairs | 143 application modules (114 client/shared, 29 `host_*` phone-server) and 65 tests |
| [Android bridge and tooling in Gold and Helium](android/) | 4 pairs | [JVM component class writer](android/bridge/android.gold), [JNI UTF-16 input adapter](android/input_runtime.gold) (`jni_utf.gold`) and [packaged VP8 verifier](android/verify_vp8.gold) |
| [Objective-C, C and Swift](ios/) | 17 | iOS integration, app entry point, widgets, share, screen-share broadcast and push extensions |
| [Gradle Kotlin DSL](android/app/build.gradle.kts) | 3 | Android Gradle build and Helium bridge tasks |
| Shell | 2 | Local Android and iOS builds |

Android builds the shared UI into `libmain.so`. A Helium program emits the Android component classes directly. The repository contains no Haven Java source. Gradle still compiles the upstream SDL Android runtime from the external SDK.

The [Linguist contribution guide](https://github.com/github-linguist/linguist/blob/main/CONTRIBUTING.md#adding-a-language) describes how GitHub adds languages to its registry. The repository declares its extensions in [.gitattributes](.gitattributes).

The interface is drawn natively. A system web view opens only for inline YouTube, sign-up human checks, server game pages and EasyBot JavaScript. Google push delivery is optional next to UnifiedPush.

## Highlights

- **Seamless upgrade & entry:** Automatic one-time migration from Kotlin and Swift Haven `9.4.x` (`mob_legacy.he`) carrying over servers, logins, E2E keys, key pins, settings, mutes, nicknames, followed threads, activity and placed home-screen widgets without deleting the old store, plus **Try Demo** (`mob_demo.he` offline `demo://haven` sample server), `6` auth modes (login, register, guest, 2FA/TOTP, recovery key, forced password change), and live `/api/health` + SVG home-page server icon discovery (`mob_svg.he`).
- **Voice and video routing:** The client checks the server’s ICE policy before joining or rejoining. A relay-only call requires a usable IPv4 TURN endpoint over UDP. The Android emulator exchanged encrypted audio and video with the desktop client through a local TURN server. TCP-only relay configurations display an error. Includes native Opus/SpeexDSP/VP8/DTLS WebRTC, voice/video stage, fullscreen, PiP, screen sharing, connection-trouble diagnostics, and public mobile-data relay fallback.
- **Small native footprint:** `21.5 MB` Android APK for `arm64-v8a` and `x86_64` together (`16 KB` `LOAD 0x4000` + `zipalign -P 16`), with on-demand glyph loading, packed string/emoji tables, and idle frame resting (`doze` / `rest`). See [measurements against the Kotlin app](#measured-against-the-kotlin-app).
- **Mobile UI, typography & accessibility:** `68` mapped vector icons across `4` packs (`Native`, `Line`, `Glyphs`, `Emoji`), `51` theme presets + live `RGB`, `Braid` cross-theme corners, `4` avatar shapes (`Circle`, `Rounded`, `Hex`, `Diamond`), custom chat wallpaper, phone system font weights (`Original` & `3-Pane`) + Archivo (`Amniview` Focus) + Atkinson Hyperlegible, `112` selectable UI languages (`115` locale tables in `app/fonts/words.txt`) with right-to-left mirroring, live `sp`/`dp` `fontScale`, form `Next`/Return field hopping, exact touch/swipe/long-hold gestures, and full **TalkBack** and **VoiceOver** screen-reader trees (`mob_reader.he`).
- **Complete Haven protocol & rich features:** Channels, threads, polls, spoilers, math, tables, code copy, burn-after-read & self-destruct timers, role pickers, **Voice messages** (`mob_tape.he` `.m4a` recording with live meter & 3-speed inline playback), **Forum** list/gallery with drafts, topic co-hosts & edit-conflict merge, **Calendar**, **Overview**, **Document** and **Bracket** channels (`mob_cal.he`, `mob_guild.he`), rich **Bot cards** & **EasyBot Studio** (`mob_bots.he`, `mob_easybot.he`), privacy-preserving **Link previews** (`mob_embed.he` for X, Bluesky, YouTube, pages & images; skipped in E2E chats), GIF search & Sticker pickers, EmoteWords, LinkGuard, **Auto-Translate** (`mob_xlat.he`, newest-first in the app's language), durable offline **Outbox** (`mob_outbox.he`), **Moderation & Message Reports** (`mob_patrol.he`, `mob_flag.he`, `mob_crew.he`, `mob_mod.he`), **Friends**, cross-server `haven://` & server link hopping (`mob_hop.he`), and **`47` `mob.*` client preferences** (`prefs-shared` + per-account `prefs-<base>-<uid>`).
- **Hardened mobile security & E2E (`sec_vault.he`, `e2e.he`, `grp.he`, `dsa.he`, `mob_pins.he`):** Hardware-backed JWT token vault (`AndroidKeyStore` AES-256-GCM delivered over a one-shot anonymous kernel pipe FD / iOS Keychain `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` scrubbed via `unsetenv` & `memset_s`) encrypting tokens at rest in `servers.json` (`enc1:` AES-256-GCM bound to server URL as AAD, with silent legacy migration) and `#keys` backups, salted PBKDF2-HMAC-SHA256 App Lock PIN (`hvpin1$`, 10,000 iters, constant-time verify), HTTPS by default with cleartext only for home network addresses and for servers carried over from the old app (`old-http`, shown with a warning) (`usesCleartextTraffic="false"` + `network_security_config.xml` + iOS ATS + Helium socket-level guard), per-server optional TOFU / SPKI SHA-256 TLS certificate pinning (`cert_pins.json`, enforced via TLS `t.want` before any request), hybrid X25519 + ML-KEM DMs, group epochs, ML-DSA signatures, per-account key isolation, and key-change verification alarms (`mob_pins.he`).
- **Built-in offline arcade & utilities:** `16` offline game modules + `Reaction Race` (`Cookie Clicker`, `Reaction Race`, `Shippy Container`, `Idle Tower Defense`, `Geometric TD`, `Chess`, `Checkers`, `Connect Four`, `Minesweeper`, `Hexsweeper`, `Snake`, `Sudoku`, `Solitaire`, `2048`, `Gem Burst`, `Color Blast`, `Tetris`) with saved state & best scores, inline server web games (`Pool`, `Minigolf`, `Birch`) via `mob_webgame.he`, and `4` offline utilities (`Calculator`, `Quick Notes`, `Scribblepad` with PNG upload, background `Stopwatch & Timer`).
- **Native Android & iOS OS bridges:** In-app video playback (`VideoViewerActivity` / `AVPlayerViewController`) with Picture-in-Picture, `VoiceKeepAliveService` (`microphone|mediaProjection`), Android `MediaProjection` & iOS ReplayKit (`HavenBroadcast`) screen sharing, Biometric/PIN App Lock (`KeyguardManager` / `LAContext`), Autofill bridge, Clipboard image paste, Gallery/Photos image save, Share sheet receiver (`ShareReader` / `HavenShare`, up to 10 items), **all `51` adaptive themed Android launcher icons**, **Home-screen & iOS Lock-screen widgets** (`mob_widget.he` / `HavenWidgets`), Play in-app updates (`Updates`), inline notification reply (`NoticeReply` / `HavenPush`), and optional Firebase/APNs push alongside zero-Google **UnifiedPush** (`UnifiedPushReceiver` + `libhavenhost.so` `HAVEN_PUSH` unsealing).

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

The Kotlin app is lighter in the five bold rows. The Helium app has no 32-bit build. Phones with a 32-bit system stay on Kotlin `9.4.6`.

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
│   ├── fonts/            # Archivo, Atkinson Hyperlegible, DejaVuSans, DejaVuSansMono, Haven icon TTFs, words.txt (115-locale pack), terms.txt + licenses
│   └── certs/            # Bundled root CA bundle
├── android/              # Android Gradle wrapper, Helium Android bridge & tooling, 51 adaptive launcher icons, libmain.so + libhavenhost.so, 16 KB build.sh
├── ios/                  # XcodeGen project.yml, Haven app + share/, push/, broadcast/, widgets/ extensions, build.sh
├── ARCHITECTURE.md       # Full architecture diagrams, module map, IPC protocol & storage schema
├── CHANGELOG.md          # Release notes for HavenHelium 9.5.0
├── PARITY_AUDIT.md       # Item-by-item audit vs the original Haven Android app
├── PORT_INDEX.md         # File-by-file port tracking index vs Kotlin 9.4.x
└── LICENSE
```

## Building

### Prerequisites
- Helium compiler (`hcn`) and runtime header (`hrt.h`)
- Android requires JDK 17, Android SDK (API 36), NDK r27+, CMake, Ninja, `unzip`, `goose_gfx` (SDL3 + Nuklear), and prebuilt static libraries for `arm64-v8a` and `x86_64` (`harfbuzz`, `freetype`, `png16`, `opus`, `speexdsp`). Place the libvpx 1.15.0 source under `$HV_BUILD/src/libvpx-1.15.0`. Place the SQLite amalgamation (`sqlite3.c`, `sqlite3.h`) under `$HV_BUILD/src/sqlite`. The default build root is `~/.cache/haven-helium-android`.
- For iOS: macOS with Xcode 16+, `xcodegen`, and `arm64` static libraries.

### Android (`arm64-v8a` and `x86_64`, `16 KB` aligned)
In builds with **Crash report**, press and hold the Haven launcher icon after an unexpected exit. Choose **Crash report** and review the text before tapping **Share report**. Keep the installation and app data intact. The report runs in a separate process with a software window and does not start SDL or connect to a chat server.

Android 11 and newer can supply recent exit reasons. Android 12 and newer can also retain [native stack traces](https://developer.android.com/reference/android/app/ApplicationExitInfo#getTraceInputStream()). The report reads the crashing thread’s library names, relative program counters, symbols and build IDs from the [Android tombstone format](https://android.googlesource.com/platform/system/core/+/refs/heads/main/debuggerd/proto/tombstone.proto). It omits raw memory, file paths and exception messages. The installed version can differ from the failed build. Use the recorded startup marker or match the build ID to the archived native symbols before interpreting offsets.

To test recovery on a disposable emulator, install the signed app, start Haven and simulate a crash in the app process. Open **Crash report** before relaunching the app. Verify that the report process starts independently, normal stops are omitted and the Android share sheet opens only after a tap. Repeat with no recorded failures and after an in-place update.

For existing Play installs, [the USB reader](android/exit_report.gold) also works without updating Haven. On Linux with Android Platform Tools available, build the reader with Gold and Helium. Run `haven-exit-report --self-test` to check the filters. On an already authorized device, run `adb devices` and then `haven-exit-report DEVICE_SERIAL` immediately after the crash. The reader checks Android’s exit history and recent crash buffer in memory. It prints Haven’s filtered report to standard output. Review it before sharing.

```bash
HCN=/path/to/hcn HRT=/path/to/hrt.h ./android/build.sh
```

The Android build stages a private copy of the Helium library in `$HV_BUILD/arm64-95/input-lib`. The [input adapter](android/input_runtime.gold) decodes JNI surrogate pairs before SDL text reaches the editor. [The editor](src/mob_entry.gold) applies keyboard events in order and keeps cursor movement and deletion on grapheme boundaries.

The iPhone build stages the same library in `$HV_BUILD/input-lib`, so both apps draw round corners alike.

The [test runner](android/run_tests.gold) stages that library too, then builds and runs every `src/t_*.he`, or only the names given after the work folder. It waits while the computer is busy, gives each test an empty app folder, keeps a log per test and lists every failure. `t_check` needs a Haven server on `127.0.0.1:3988`.

```bash
cd android
"$HCN" build run_tests.he -o "$HV_BUILD/run-tests"
"$HV_BUILD/run-tests" "$HCN" /path/to/helium/hc/lib "$(dirname "$PWD")" "$HV_BUILD/tests"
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
- [CHANGELOG.md](CHANGELOG.md) — Summary of new, rebuilt, lighter, fixed and protected changes in `9.5.0`.
- [PARITY_AUDIT.md](PARITY_AUDIT.md) — Audit of icons, layouts, preferences, games, utilities, security controls and OS bridges vs the original Haven Android app.
- [PORT_INDEX.md](PORT_INDEX.md) — File-by-file port tracking index against the original Kotlin codebase.
