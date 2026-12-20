# HavenHelium Architecture Map

This document maps the complete source structure, compilation pipeline, runtime loop, native platform bridges, and persistence layout of **HavenHelium 9.5.0**.

## 1. System & Cross-Platform Build Pipeline

```mermaid
flowchart TD
    subgraph Core["Self-Contained Helium Core (src/ · 25 modules · 7,773 lines)"]
        MM["mob_main.he\nUI, Gestures, Navigation, 23 Sheets"]
        ML["mob_look.he\n51 Themes, Density, Scale, 21 Prefs"]
        MI["mob_icons.he\n53 Vector TTF Glyphs + Hex-H"]
        MF["mob_fx.he\nTheme Ambient & Particle FX"]
        MX["mob_xlat.he\nAuto-Translate Queue & Toggle"]
        CR["core.he\nSocket.IO, REST, State, Channels, Auth"]
        SH["sheet.he + defs.he\n69 Dynamic Server/Admin/Mod Panels"]
        MD["md.he + vfmt.he + emo.he + gif.he\nMarkdown, Emoji Atlas, Animated GIF"]
        E2E["e2e.he + grp.he + dsa.he\nX25519 + ML-KEM + ML-DSA + Group Epochs"]
        RTC["rtc.he + dtls.he + vpx.he + cam.he + gnm.he + snd.he\nNative Opus / SpeexDSP / VP8 / DTLS WebRTC"]
        MM --> ML & MI & MF & MX & CR & SH & MD
        CR --> E2E & RTC
    end

    HCN["Helium Compiler (hcn --c --static)"]
    Core --> HCN

    subgraph Android["Android Target (arm64-v8a · API 26–36)"]
        ANDC["CMake + NDK Clang -O2\n-Wl,-z,max-page-size=16384"]
        ANDSO["libmain.so (~6.3 MB)\nSDL3 + Nuklear + FreeType + HarfBuzz\nOpus + SpeexDSP + libvpx"]
        ANDJAVA["android/.../HavenActivity.java\nSDLActivity + File-IPC Bridge"]
        APK["app-debug.apk (~8.0 MB)\nzipalign -P 16 verified"]
        HCN --> ANDC --> ANDSO --> APK
        ANDJAVA --> APK
    end

    subgraph iOS["iOS Target (arm64 · iOS 16+)"]
        IOSXG["XcodeGen + Clang -O2"]
        IOSBR["ios/ios_main.c + ios/ios_bridge.m\nUIKit + CoreText AppleColorEmoji\nPHPicker + UNUserNotificationCenter"]
        IOSAPP["HavenHelium.app (~7.5 MB)"]
        HCN --> IOSXG --> IOSAPP
        IOSBR --> IOSAPP
    end

    subgraph Linux["Linux Preview / Local QA"]
        LINBIN["Native x86_64 Binary\nxvfb-run Screenshot Harness"]
        HCN --> LINBIN
    end
```

## 2. Runtime Data, Crypto & Platform Bridge Flow

```mermaid
flowchart LR
    SRV["Haven Server\nHTTPS REST + Socket.IO\n/api/health · /api/translate"]
    CORE["core.he + mob_xlat.he\nNon-Blocking HTTP/WS Pump"]
    E2["e2e.he / grp.he / dsa.he\nSeal & Unseal DM / Group Payloads"]
    UI["mob_main.he Frame Loop\nSDL3 GPU + Nuklear Immediate UI"]
    DISK["Private App Storage\nservers.json · friends.json · prefs-*\ne2e-* · emoji-cache/ · certs/ · fonts/"]
    BR["Native Platform Bridge\nHavenActivity.java / ios_bridge.m"]

    SRV <-->|"TLS + JWT + Socket.IO"| CORE
    CORE <--> E2
    CORE <--> UI
    UI <--> DISK
    UI <-->|"Atomic File IPC"| BR
```

## 3. Native File-IPC Bridge Protocol

To keep the Helium core 100% platform-agnostic with zero JNI or Objective-C coupling inside `.he` files, mobile OS integrations use atomic file IPC inside the app's private data directory (`HN_DIR` / `--haven-dir`):

| File | Direction | Android (`HavenActivity.java`) | iOS (`ios_bridge.m` / `ios_main.c`) |
|---|---|---|---|
| `scale.txt` | OS → Core | Written on `onConfigurationChanged` (`density\nfontScale\n`) | Screen scale via `UIScreen.mainScreen.scale` |
| `haptic-req` | Core → OS | `performHapticFeedback(LONG_PRESS)` | `UIImpactFeedbackGenerator(Medium)` |
| `emoji-req` / `emoji-cache/*.rgba` | Bidirectional | Background `Canvas+Paint` color emoji rasterizer (`32×32 RGBA`) | `kqueue` angel rendering `AppleColorEmoji` via CoreText |
| `pick-req` / `pick` + `pick.ok` | Bidirectional | `ACTION_GET_CONTENT` multi-file picker | ActionSheet → `PHPickerViewController` + `UIDocumentPickerViewController` |
| `open-url` | Core → OS | `ACTION_VIEW` intent (validates `http://` / `https://`) | `UIApplication.openURL` |
| `notify-req` | Core → OS | `NotificationManager` (`NotificationChannel("haven_msg")`) | `UNUserNotificationCenter` local notification |
| `af-state.txt` / `af-commit` | Bidirectional | Virtual `AutofillManager` / `ViewStructure` credential bridge | Hidden `UITextField` (`username` / `password` contentType) |
| `back-grab` / `back-press` / `bg-task` | Bidirectional | `OnBackInvokedCallback` (API 33+) + `dispatchKeyEvent` → pop overlay or `moveTaskToBack` | Not applicable (iOS edge swipe gestures) |
| `perm-req` | Core → OS | Requests `RECORD_AUDIO` / `CAMERA` runtime permission | Handled automatically by AVFoundation / Info.plist usage strings |
| `incoming-link.txt` | OS → Core | `ACTION_VIEW` `haven://` deep links | `SDL_EVENT_DROP_FILE` / `openURLContexts` |
| `incoming-share.txt` | OS → Core | `ACTION_SEND` shared text or files | `SDL_EVENT_DROP_FILE` shared payloads |

## 4. Transitive Helium Module Map (`src/`)

| Module | Lines | Dependencies | Responsibility |
|---|---:|---|---|
| `mob_main.he` | 2,465 | `core`, `mob_look`, `mob_icons`, `mob_fx`, `mob_xlat`, `prefs`, `md`, `emo`, `sheet`, `defs`, `snd`, `lang`, `langs`, `gif` | Main frame loop, responsive layouts (`Original` / `Amniview` / `3-Pane`), touch/hold/swipe gestures, `25` draw functions, `23` modal sheets, Friends persistence, media/emoji caches |
| `core.he` | 1,461 | `lang`, `prefs`, `vfmt`, `e2e`, `grp`, `dsa`, `rtc` | Multi-server state, Socket.IO (`52` emitted events), `6`-mode REST auth, channels, messages, threads, pins, polls, uploads, receipts, music |
| `vfmt.he` | 702 | `core`, `tstamp`, `lang` | Rich text formatting, embeds, timestamps |
| `rtc.he` | 585 | `dtls`, `vpx`, `cam`, `gnm` | Native WebRTC signaling, ICE/SRTP, Opus/SpeexDSP/VP8 media engine |
| `defs.he` | 330 | — | Declarative catalog for all `69` Server, Member, Moderation, Role, Channel, Content, Account & Integration panels |
| `sheet.he` | 303 | `lang`, `core` | Generic responsive table/form/action renderer for `defs.he` |
| `gnm.he` | 268 | — | ICE / STUN / TURN NAT traversal |
| `dsa.he` | 181 | — | Post-quantum ML-DSA signatures |
| `dtls.he` | 171 | — | DTLS 1.2 & SRTP key exchange |
| `mob_fx.he` | 156 | `mob_look` | Procedural theme effects (Christmas snow/lights, FFX pyreflies, embers, matrix rain, ambient glow) |
| `mob_look.he` | 153 | `prefs`, `core` | `51` theme presets, animated `RGB` generator, accent override, contrast boost, `21` persisted `mob.*` preferences |
| `tstamp.he` | 132 | — | Timestamp & `<t:...>` tag rendering |
| `md.he` | 121 | `core` | Markdown span parser & wrapped line layout |
| `e2e.he` | 107 | — | Hybrid X25519 + ML-KEM DM encryption & key backup |
| `grp.he` | 107 | `e2e`, `dsa` | Private group epoch ratcheting & key rewrapping |
| `mob_xlat.he` | 107 | `core`, `prefs` | Server `/api/translate` queue, cache, and per-message Original/Translated toggle |
| `cam.he` | 77 | — | Video frame capture abstraction |
| `vpx.he` | 73 | — | VP8 video codec bindings |
| `emo.he` | 72 | — | Dynamic RGBA color emoji texture atlas |
| `gif.he` | 62 | — | Inline animated GIF decoder |
| `mob_icons.he` | 54 | `mob_look` | `53`-icon table mapping to official Haven PUA TTF glyphs (`0xE000..0xE0C7`) + `ic_haven_menu` Hexagon-H vector |
| `prefs.he` | 37 | `core` | Key-value preference persistence |
| `snd.he` | 25 | `rtc` | Notification audio chimes |
| `lang.he` / `langs.he` | 24 | — | Localized UI strings |

## 5. Private Data Persistence Layout

| Path | Format | Contents |
|---|---|---|
| `servers.json` | JSON Array | Saved servers: `url`, `name`, `icon` (auto-fetched via `/api/health`), `token`, `vols` |
| `friends.json` | JSON Array | Saved Friend user IDs (merged with live `s.users` online/status state) |
| `prefs-<hash>` | Key-Value | All `21` `mob.*` UI/accessibility/chat preferences + `xlat.*` translation prefs |
| `e2e-*` | Encrypted Blob | Per-server X25519 + ML-KEM/ML-DSA private key material |
| `certs/` | PEM | Bundled root CA certificates + optional custom server certificates |
| `fonts/` | OTF / TTF | Archivo, Atkinson Hyperlegible, DejaVuSans, and `haven_icons_{native,line,glyphs}.ttf` |
| `emoji-cache/` | Raw RGBA | On-demand OS-rendered `32×32` color emoji bitmaps |
