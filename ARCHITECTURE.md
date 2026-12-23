# HavenHelium Architecture Map

This document maps the complete source structure, compilation pipeline, runtime loop, native platform bridges, and persistence layout of **HavenHelium 9.5.0**.

## 1. System & Cross-Platform Build Pipeline

```mermaid
flowchart TD
    subgraph Core["Self-Contained Helium Core (src/ · 29 modules)"]
        MM["mob_main.he\nUI, Gestures, Forum, Navigation, 28 Sheets"]
        ML["mob_look.he\n51 Themes, Density, Scale, 41 Prefs"]
        MI["mob_icons.he\n68 Vector TTF Glyphs + Hex-H"]
        MF["mob_fx.he\nTheme Ambient & Particle FX"]
        MX["mob_xlat.he\nAuto-Translate Queue & Toggle"]
        ME["mob_extra.he\nLinkGuard, EmoteWords, EasyBot, GIF/Stickers, App Lock, UnifiedPush"]
        SV["sec_vault.he\nAES-256-GCM Token Vault, PBKDF2 PIN, Strict HTTPS, SPKI TOFU Pinning"]
        MU["mob_utils.he\nCalculator, Quick Notes, Scribblepad PNG, Stopwatch & Timer"]
        MG["mob_games.he\n13 Playable Offline Mini-Games + High Scores"]
        CR["core.he\nSocket.IO, REST, State, Channels, Auth"]
        SH["sheet.he + defs.he\n69 Dynamic Server/Admin/Mod Panels"]
        MD["md.he + vfmt.he + emo.he + gif.he\nMarkdown, Emoji Atlas, Animated GIF"]
        E2E["e2e.he + grp.he + dsa.he\nX25519 + ML-KEM + ML-DSA + Group Epochs"]
        RTC["rtc.he + dtls.he + vpx.he + cam.he + gnm.he + snd.he\nNative Opus / SpeexDSP / VP8 / DTLS WebRTC"]
        MM --> ML & MI & MF & MX & ME & SV & MU & MG & CR & SH & MD
        CR --> SV & E2E & RTC
    end

    HCN["Helium Compiler (hcn --c --static)"]
    Core --> HCN

    subgraph Android["Android Target (arm64-v8a · API 26–36)"]
        ANDC["CMake + NDK Clang -O2\n-Wl,-z,max-page-size=16384"]
        ANDSO["libmain.so (6.54 MB)\nSDL3 + Nuklear + FreeType + HarfBuzz\nOpus + SpeexDSP + libvpx"]
        ANDHOST["android.gold → android.he → JVM classes\nHavenActivity + VideoViewerActivity\nVoiceKeepAliveService + UnifiedPushReceiver\n8 Adaptive Themed Launcher Icons"]
        APK["app-debug.apk (8.26 MB)\nzipalign -P 16 verified"]
        HCN --> ANDC --> ANDSO --> APK
        ANDHOST --> APK
    end

    subgraph iOS["iOS Target (arm64 · iOS 16+)"]
        IOSXG["XcodeGen + Clang -O2"]
        IOSBR["ios_main.c + ios_bridge.m\nUIKit + CoreText AppleColorEmoji\nAVKit PiP + LocalAuthentication + PHPicker + UNNotifications"]
        IOSAPP["HavenHelium.app (7.8 MB)"]
        HCN --> IOSXG --> IOSAPP
        IOSBR --> IOSAPP
    end

    subgraph Linux["Linux Preview / Local QA"]
        LINBIN["Native x86_64 Binary\nxvfb-run Screenshot Harness"]
        HCN --> LINBIN
    end
```

### Android component build
The application has two Helium entry points. The NDK builds the shared UI from `src/mob_main.he`. On the build machine, Gradle uses `HCN` to compile `android/bridge/android.he` into a host executable. That program writes JVM class files for the components declared in the manifest and their callback types. Gradle packages those files into `haven-android.jar` and D8 converts them to DEX. SDLActivity and SDLSurface come from the external SDL dependency.
Edit the component definitions in `android/bridge/android.gold` and run `gold build android.gold` in that directory. The class writer resolves Android and JDK type names, method descriptors, field references, branches, and exception tables. Verify changes on Android because a successful host build alone cannot validate framework method signatures.
## 2. Runtime Data, Crypto & Platform Bridge Flow

```mermaid
flowchart LR
    SRV["Haven Server\nHTTPS REST + Socket.IO\n/api/health · /api/translate · /api/gif/* · /api/stickers"]
    CORE["core.he + mob_xlat.he + mob_extra.he\nNon-Blocking HTTP/WS Pump"]
    E2["e2e.he / grp.he / dsa.he\nSeal & Unseal DM / Group Payloads"]
    UI["mob_main.he + mob_games.he + mob_utils.he\nSDL3 GPU + Nuklear Immediate UI"]
    DISK["Private App Storage\nservers.json (AES-256-GCM enc1 tokens) · vault.key (Keystore-wrapped)\ncert_pins.json (SPKI SHA-256 TOFU) · friends.json · easybots.json\ntrusted_hosts.json · quick_notes.json · game_scores.json\nprefs-* (PBKDF2 PIN) · e2e-* · emoji-cache/ · certs/ · fonts/"]
    BR["Native Platform Bridge\nAndroid Helium bindings / iOS ios_bridge.m"]

    SRV <-->|"TLS + JWT + Socket.IO"| CORE
    CORE <--> E2
    CORE <--> UI
    UI <--> DISK
    UI <-->|"Atomic File IPC"| BR
```

## 3. Native File-IPC Bridge Protocol

To keep the Helium core 100% platform-agnostic with zero JNI or Objective-C coupling inside `.he` files, mobile OS integrations use atomic file IPC inside the app's private data directory (`HN_DIR` / `--haven-dir`):

| File | Direction | Android (`android/bridge/android.gold` + Services) | iOS (`ios_bridge.m` / `ios_main.c`) |
|---|---|---|---|
| `scale.txt` | OS → Core | Written on `onConfigurationChanged` (`density\nfontScale\n`) | Screen scale via `UIScreen.mainScreen.scale` |
| `haptic-req` | Core → OS | `performHapticFeedback(LONG_PRESS)` | `UIImpactFeedbackGenerator(Medium)` |
| `emoji-req` / `emoji-cache/*.rgba` | Bidirectional | Background `Canvas+Paint` color emoji rasterizer (`32×32 RGBA`) | `kqueue` angel rendering `AppleColorEmoji` via CoreText |
| `pick-req` / `pick` + `pick.ok` | Bidirectional | `ACTION_OPEN_DOCUMENT` single/multi-file picker | ActionSheet → `PHPickerViewController` + `UIDocumentPickerViewController` |
| `clip-img-req` → `pick` | Bidirectional | `ClipboardManager` image URI copy → `pick`/`pick.ok` | `UIPasteboard.generalPasteboard.image` PNG export → `pick`/`pick.ok` |
| `save-img-req` | Core → OS | Downloads image to `MediaStore.Images` (`Pictures/Haven`) | Downloads image via `NSURLSession` → `UIImageWriteToSavedPhotosAlbum` |
| `open-url` | Core → OS | `ACTION_VIEW` intent (after `LinkGuard` verdict) | `UIApplication.openURL` (after `LinkGuard` verdict) |
| `play-video` | Core → OS | Native `VideoViewerActivity` (`VideoView` + `MediaController` + PiP) | Native `AVPlayerViewController` (`allowsPictureInPicturePlayback = YES`) |
| `pip-req` | Core → OS | `enterPictureInPictureMode` (`16:9` `PictureInPictureParams`) | Native PiP via `AVPlayerViewController` |
| `voice-svc` | Core → OS | Starts/stops `VoiceKeepAliveService` (`FOREGROUND_SERVICE_MICROPHONE` + WakeLock) | Handled via iOS audio session |
| `scr-req` → `shot.jpg` | Bidirectional | `VoiceKeepAliveService` (`mediaProjection`) + `MediaProjectionManager` + `ImageReader` → JPEG stream for `cam.he` | Desktop/Android VP8 capture path |
| `auth-req` / `auth-res` | Bidirectional | `KeyguardManager.createConfirmDeviceCredentialIntent` → `ok`/`cancel` | `LAContext` (`LAPolicyDeviceOwnerAuthentication` Face ID / Touch ID / Passcode) → `ok`/`cancel` |
| `icon-req` | Core → OS | Toggles `8` `<activity-alias>` components (`DONT_KILL_APP`, `HavenActivity` stays enabled) | `UIApplication.setAlternateIconName` |
| `up-req` / `up-endpoint.txt` / `up-status.txt` | Bidirectional | Zero-Google `UnifiedPushReceiver` saves endpoint only (no JWT on disk); Helium `mob_extra::up_sync` registers `/api/push/unifiedpush` from RAM | Local `UNUserNotificationCenter` |
| `notify-req` | Core → OS | `NotificationManager` (`NotificationChannel("haven_msg")`) | `UNUserNotificationCenter` local notification |
| `af-state.txt` / `af-commit` | Bidirectional | Virtual `AutofillManager` credential bridge | Hidden `UITextField` (`username` / `password` contentType) |
| `back-grab` / `back-press` / `bg-task` | Bidirectional | `OnBackInvokedCallback` (API 33+) + `dispatchKeyEvent` → pop overlay or `moveTaskToBack` | Native iOS edge swipe gestures |
| `perm-req` | Core → OS | Requests `RECORD_AUDIO` / `CAMERA` runtime permission | Handled via `Info.plist` usage descriptions |
| `host-req` | Core → OS | Starts or stops `HostService`, which runs `libhavenhost.so` | Not available |
| `share-req` | Core → OS | `ACTION_SEND` share sheet for invite links | Not available |
| `incoming-link.txt` / `incoming-share.txt` | OS → Core | `ACTION_VIEW` `haven://` deep links & `ACTION_SEND` shared text/files | `SDL_EVENT_DROP_FILE` / `openURLContexts` |

## 4. Transitive Helium Module Map (`src/` · `29` Modules)

| Module | Lines | Dependencies | Responsibility |
|---|---:|---|---|
| `mob_main.he` | 2,824 | `core`, `mob_look`, `mob_icons`, `mob_fx`, `mob_xlat`, `mob_extra`, `mob_utils`, `mob_games`, `sec_vault`, `prefs`, `md`, `emo`, `sheet`, `defs`, `snd`, `lang`, `langs`, `gif` | Main frame loop, responsive layouts (`Original` / `Amniview` / `3-Pane`), Forum view, touch/hold/swipe gestures, `28` modal sheets, encrypted server storage, Friends persistence, media/emoji caches |
| `core.he` | 1,469 | `lang`, `prefs`, `sec_vault`, `vfmt`, `e2e`, `grp`, `dsa`, `rtc` | Multi-server state, Socket.IO (`52` emitted events), `6`-mode REST auth, channels, messages, threads, pins, polls, uploads, receipts, music |
| `vfmt.he` | 702 | `core`, `tstamp`, `lang` | Rich text formatting, embeds, timestamps |
| `rtc.he` | 585 | `dtls`, `vpx`, `cam`, `gnm` | Native WebRTC signaling, ICE/SRTP, Opus/SpeexDSP/VP8 media engine |
| `mob_games.he` | 581 | `mob_look`, `json`, `os`, `ui`, `gfx`, `math` | All `13` playable offline mini-games (`2048` through `Tower Defense`) + `game_scores.json` |
| `defs.he` | 330 | — | Declarative catalog for all `69` Server, Member, Moderation, Role, Channel, Content, Account & Integration panels |
| `sheet.he` | 303 | `lang`, `core` | Generic responsive table/form/action renderer for `defs.he` |
| `gnm.he` | 268 | — | ICE / STUN / TURN NAT traversal |
| `mob_extra.he` | 217 | `core`, `mob_look`, `mob_icons`, `sec_vault`, `json`, `os`, `ui`, `gfx`, `math`, `net.http` | LinkGuard, EmoteWords, EasyBot script engine, GIF/Sticker API clients, NSFW/video helpers, in-RAM UnifiedPush sync, PBKDF2 App Lock PIN/biometrics UI |
| `sec_vault.he` | 211 | `os`, `ffi`, `json`, `base64`, `crypto.hash`, `crypto.aead`, `crypto.rand`, `net.tls`, `net.http`, `net.sio` | Hardware-backed AES-256-GCM JWT vault (one-shot pipe FD / `HN_VAULT_KEY` + `unsetenv`), salted PBKDF2-HMAC-SHA256 PINs, strict HTTPS + LAN-only cleartext enforcement, per-host TOFU/SPKI certificate pinning |
| `mob_utils.he` | 187 | `mob_look`, `mob_icons`, `json`, `os`, `ui`, `gfx`, `math`, `gfx.codec_png` | Calculator, Quick Notes (`quick_notes.json`), Scribblepad with RGBA→PNG export & upload, Stopwatch & Countdown Timer |
| `dsa.he` | 181 | — | Post-quantum ML-DSA signatures |
| `dtls.he` | 171 | — | DTLS 1.2 & SRTP key exchange |
| `mob_look.he` | 167 | `prefs`, `core`, `ui`, `sec_vault`, `math` | `51` theme presets, animated `RGB`, Braid corners, accent override, contrast boost, `41` persisted `mob.*` preferences |
| `mob_fx.he` | 156 | `mob_look` | Procedural theme effects (Christmas snow/lights, FFX pyreflies, embers, matrix rain, ambient glow) |
| `tstamp.he` | 132 | — | Timestamp & `<t:...>` tag rendering |
| `md.he` | 121 | `core` | Markdown span parser & wrapped line layout |
| `e2e.he` | 107 | — | Hybrid X25519 + ML-KEM DM encryption & key backup |
| `grp.he` | 107 | `e2e`, `dsa` | Private group epoch ratcheting & key rewrapping |
| `mob_xlat.he` | 108 | `core`, `prefs`, `sec_vault` | Server `/api/translate` queue, cache, and per-message Original/Translated toggle |
| `cam.he` | 79 | — | Video frame capture abstraction (desktop camera/screen + Android `MediaProjection` `shot.jpg` bridge) |
| `vpx.he` | 73 | — | VP8 video codec bindings |
| `emo.he` | 72 | — | Dynamic RGBA color emoji texture atlas |
| `gif.he` | 62 | — | Inline animated GIF decoder |
| `mob_icons.he` | 54 | `mob_look` | `68`-icon table mapping to official Haven PUA TTF glyphs (`0xE000..0xE0C7`) + `ic_haven_menu` Hexagon-H vector |
| `prefs.he` | 37 | `core` | Key-value preference persistence |
| `snd.he` | 25 | `rtc` | Notification audio chimes |
| `lang.he` / `langs.he` | 24 | — | Localized UI strings (`en`, `de`, `es`, `fr`, `pl`, `pt`, `ru`, `uk`) |

### Phone server

`android/build.sh` builds `src/host_main.he` into `libhavenhost.so` with SQLite linked in. `HostService` starts it as a child process with the app's data folder, port 3000 and its own process ID to watch. The app reads `haven-host/status.json` for the address, invite code and member counts. `mob_host.he` holds the hosting controls and `qr.he` draws the invite code. `host_tunnel.he` opens a Cloudflare quick tunnel over HTTP/2 and passes its requests to the local port. `host_link.he` writes the status file and reconnects when the network changes.

## 5. Private Data Persistence Layout

| Path | Format | Contents |
|---|---|---|
| `servers.json` | JSON Array | Saved servers: `url`, `name`, `icon` (auto-fetched via `/api/health`), AES-256-GCM encrypted `token` (`enc1:...`), `vols` |
| `vault.key` | Binary (`0600`, Android) | `AndroidKeyStore` AES-256-GCM wrapped 32-byte vault master key (iOS stores the master key directly in hardware Keychain) |
| `cert_pins.json` | JSON Object | Per-host SPKI SHA-256 TLS certificate pins (`TOFU`, enforced before any HTTP/Socket.IO data) |
| `friends.json` | Legacy JSON array | Retained locally. The client now reads the account's `friends` preference for each server and combines the IDs with live member status. |
| `easybots.json` | JSON Array | Local EasyBot rules (`trigger`, `reply`, `on`, `cd`) |
| `trusted_hosts.json` | JSON Array | LinkGuard trusted external domains |
| `quick_notes.json` | JSON Array | Offline Quick Notes scratchpad entries |
| `game_scores.json` | JSON Array | High scores for all `13` offline mini-games |
| `prefs-<hash>` | Key-Value | All `41` `mob.*` UI/accessibility/chat/privacy/security/OS preferences (salted PBKDF2 `mob.lock_pin`, `mob.cert_pin`) + `xlat.*` translation prefs |
| `e2e-*` | Encrypted Blob | Per-server X25519 + ML-KEM/ML-DSA private key material |
| `up-endpoint.txt` / `up-status.txt` | Plaintext | Zero-Google UnifiedPush registration endpoint & status |
| `certs/` | PEM | Bundled root CA certificates + optional custom server certificates |
| `fonts/` | OTF / TTF | Archivo, Atkinson Hyperlegible, DejaVuSans, and `haven_icons_{native,line,glyphs}.ttf` |
| `emoji-cache/` | Raw RGBA | On-demand OS-rendered `32×32` color emoji bitmaps |
| `haven-host/` | SQLite + files | Phone server: `haven.db`, `uploads/`, `key`, `tunnel.json`, `status.json` for the app and `on` while hosting is enabled |
