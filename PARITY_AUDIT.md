# HavenHelium 9.5.0 vs Original Haven Android (`v9.4.2-alpha-mobile`) — Parity Audit

This matrix maps **HavenHelium 9.5.0** to the Android **Haven Mobile `v9.4.2-alpha-mobile`** sources. The original status labels describe source coverage. Device behavior requires separate checks.

## Android input and scrolling, December 21

The phone emulator used two isolated servers and a channel with 500 synthetic messages. Four swipes in each of two runs averaged 17.8 presented frames per second on c01b56b and 24.5 on the optimized ARM64 APK. SurfaceFlinger supplied the presentation times. The emulator used more CPU during swipes to draw the extra frames. A five-second idle sample dropped from 18 to 13 CPU ticks. The comparison includes the change in compiler optimization.

The first visible message stayed at 443 through a density change and a resize from 1080 × 2400 to 1968 × 2184. The emulator accepted three consecutive typing bursts and preserved the text through Select All, Copy and Paste. Eight switches kept the same process alive and the draft stayed with its server.

The Galaxy Z Fold7 received an in-place debug update. Android reported a successful cold launch and the installed APK matched the local file. The scroll measurements above came from the emulator. The Fold7 process survived a Home and resume cycle that destroyed and recreated the Android window. The final emulator process survived eight more cycles.

## Rendering and motion, December 20

The idle loop slows redraws while continuing to handle input and network updates. Calls, gestures and visible motion keep their active cadence. Visible GIFs play within a shared memory limit. Lite mode and reduced motion suppress playback. Changing servers releases the old media.

The Android phone emulator used 24 CPU ticks over seven seconds on the connection screen, down from 485 in the same test. The foldable emulator displayed the channel and its animated attachment in both orientations. The phone sent synthetic camera video to the desktop on an isolated server. The test accounts lacked local encryption keys, so encrypted calls still need a separate test.

## Live call and plugin verification, December 20

The Android 15 phone and foldable tests used disposable accounts on a private server. The phone exercised microphone permission denial and grant, camera, screen sharing and plugin controls. The foldable ran the final ARM64 debug package under translation. The Linux peer received 889 end-to-end encrypted audio packets and decoded 125 portrait camera frames at 480 × 640. Closing the call released the camera and ended the foreground service.

The Android camera reader respects plane strides and sensor angle. The build links Camera2 and Media NDK libraries and uses a baseline ARM64 VP8 build. The call bar reports whether end-to-end encryption is active. Switching accounts ends the old call. Auto-Translate and Message Timestamps follow the account. Translation tests used cached fixture data.

These results cover the local media path and built-in plugins. Physical hardware, iOS, external relays, remote translation providers and arbitrary JavaScript plugins remain outside this test.

## December 20 follow-up

Android 15 phone and foldable emulators ran the ARM64 debug APK through translation. With a disposable local account the phone returned to sign-in after a session-only login and the foldable reopened the active channel after a remembered login. A shared file remained in the original conversation until removed. Text drafts survived channel changes. Physical devices, iOS, calls, background notifications and the native file picker still need separate verification.

The emulator caught an Android packaging error that prevented font extraction. The translations under `android/app/src/main/assets/res/i18n/` must be packaged alongside the fonts. A clean install should show distinct search, message, pin, call and people icons.

The mobile client now reads the server's account-specific Friends preference. The previous unscoped `friends.json` stays on disk. It lacks the server and account that owned each ID, so automatically sharing its contents could add unrelated people. Drafts stay in memory by server, user and channel. Image, emoji and sticker state resets across accounts.

---

## 1. Icon Audit (`68/68` Verified · `0` Unmapped Callsites)

All `3` official icon fonts (`haven_icons_native.ttf`, `haven_icons_line.ttf`, `haven_icons_glyphs.ttf`) from `v9.4.2-alpha-mobile` are bundled in `app/fonts/`, and Appearance supports all `4` icon packs (`Native`, `Line`, `Glyphs`, `Emoji`), rendered `2×2` oversampled at `14`, `18`, `22`, and `24dp`.

| Range | Count | Coverage | Status |
|---|---:|---|---|
| `1..53` | `53` | Core navigation, drawers, composer, voice bar, reactions, polls, mentions, notes, games, admin, settings, appearance, accessibility, diagnostics, official | ✅ `53/53` Verified |
| `54` | `0xE006` (`video`) | Inline video cards & native player triggers | ✅ Verified |
| `55` | `0xE010` (`screen-share`) | Voice call Mobile Screen Share (`MediaProjection`) | ✅ Verified |
| `56` | `0xE014` (`pip`) | Voice & Video Picture-in-Picture controls | ✅ Verified |
| `57` | `0xE02A` (`info`) | Walkthrough & info disclosure rows | ✅ Verified |
| `58` | `0xE02C` (`nsfw`) | NSFW filter badges & controls | ✅ Verified |
| `59` | `0xE039` (`download`) | Lightbox image Save to Gallery / Photos | ✅ Verified |
| `60` | `0xE045` (`bot`) | EasyBot local script engine rows | ✅ Verified |
| `61` | `0xE047` (`unlock`) | App Lock PIN & Biometric gate | ✅ Verified |
| `62` | `0xE04F` (`tag`) | Forum post topic tags | ✅ Verified |
| `63` | `0xE076` (`timer`) | Stopwatch & Countdown Timer utility | ✅ Verified |
| `64` | `0xE079` (`calendar`) | Guild Pages, Docs & Calendar hub entry | ✅ Verified |
| `65` | `0xE08A` (`sparkles`) | Dynamic Launcher Icon Style picker & Walkthrough | ✅ Verified |
| `66` | `0xE08C` (`trophy`) | High Scores & Arcade leaderboard entry | ✅ Verified |
| `67` | `0xE0BF` (`sticker`) | Sticker Picker tab in Emoji/GIF/Stickers sheet | ✅ Verified |
| `68` | `0xE0C0` (`gif`) | GIF Search tab in Emoji/GIF/Stickers sheet | ✅ Verified |

---

## 2. Layout & Screen Matrix

| Original `v9.4.2` Screen / XML | HavenHelium `9.5.0` Equivalent | Status |
|---|---|---|
| `activity_splash.xml` | Instant native launch + optional server-switch animation (`mob.skip_anims`) | 🚀 Faster |
| `activity_connect.xml` | `draw_connect` (Hex-H logo, saved server pills, URL input, Community/Local buttons) | ✅ Full Parity |
| `activity_login.xml` | `draw_login` + `kind=18` (Login, Register, Token, Password toggle, Autofill, 2FA, Recovery, Guest) | ✅ Full Parity |
| `activity_main.xml` | `Original` side drawers + `Amniview` 4-tab Focus + `>= 600dp` automatic `3`-pane Fold/Tablet layout | ✅ Full Parity |
| `item_message.xml` | `draw_msgs` (4 avatar shapes, custom wallpaper, gutter, role/staff highlight, pin, NSFW reveal, Markdown/spoilers/quotes/code/mentions, inline media/video cards, polls, bot parts, `Translated from` pill, reactions, threads, read/channel receipts, swipe reply/quote) | ✅ Full Parity |
| `ForumAdapter.kt` / Forum View | `draw_msgs` Forum List/Gallery Card View + `kind=28` New Forum Post sheet | ✅ Full Parity |
| `GuildPageActivity.kt` | `kind=23` Server Hub → `Docs` / `Guild Pages` & `Brackets` (`defs.he`) | ✅ Full Parity |
| `item_channel.xml` / `item_category_header.xml` | `draw_chan_row` / `draw_chan_tree` (Full-bleed active + `3dp` accent bar, `#`/`🔒`, mute speakers, unread pills, voice count, collapsible categories, DMs sort) | ✅ Full Parity |
| `item_member.xml` / `item_friend.xml` / `activity_friends.xml` | `draw_right_drawer` (member search, scrollable Friends list, online/offline groups, server preference, profile add/remove) | Shared preference logic tested offline |
| `activity_settings.xml` / `AccessibilityActivity.kt` | `kind=12` Settings + `kind=9` Appearance + `kind=15` Accessibility + `kind=27` Chat, Privacy & OS Controls + `kind=10` Auto-Translate + `kind=14` Profile + `kind=16` Diagnostics + `kind=17` Servers | ✅ Full Parity (`41` prefs) |
| `activity_search.xml` / `sheet_pinned.xml` / `sheet_thread*.xml` | `kind=7` Search, `kind=3` Pins, `kind=4` Threads list & reply composer, `core::jump` highlight | ✅ Full Parity |
| `sheet_channel.xml` / `sheet_user_profile.xml` | `kind=2` Channel Info, `kind=21` Channel Long-Hold, `kind=22` Server Long-Hold, `kind=5` User Profile | ✅ Full Parity |
| `item_voice_user.xml` | `kind=11` Voice & Video Call (per-user `0–200%` volume, talking rings, mute/deafen, camera, Mobile Screen Share, PiP, `VoiceKeepAliveService`) | ✅ Full Parity |
| `activity_image_viewer.xml` | `kind=19` Lightbox with `1.0×–3.5×` Zoom, Drag-Pan, Save to Gallery/Photos, and Copy URL | ✅ Full Parity |
| `activity_video_viewer.xml` | Native Android `VideoViewerActivity` (with PiP) & iOS `AVPlayerViewController` (with PiP) | ✅ Full Parity |
| `activity_games.xml` (`games/*.kt`, `utilities/*.kt`) | `kind=23` 3-tab Hub (`Games (13)` · `Utilities (4)` · `Server Hub`) + full native `mob_games.he` & `mob_utils.he` | ✅ Full Parity (`13` games + `4` utils) |
| `EasyBot.kt` / `BotScriptEngine.kt` | `kind=26` EasyBot Builder + `mob_extra.he` live engine (`easybots.json`, `{user}/{channel}/{rand}`, cooldown) | ✅ Full Parity |
| `LinkGuard` / `Tutorial` / `AppLock` | `kind=24` LinkGuard (`trusted_hosts.json`), `kind=25` 4-Step Walkthrough, `mob_extra::draw_lock` PIN + OS Biometrics | ✅ Full Parity |
| `dialog_ad_consent.xml` / Firebase FCM | Intentionally removed (zero ads, zero Google SDKs) — replaced with zero-Google `UnifiedPushReceiver` | 🚀 Privacy Upgrade |

---

## 3. Toggle & Preference Matrix (`41` Persisted `mob.*` Keys — `0` Placebos)

- **Appearance (`kind=9`):** `mob.theme` (`51` presets + animated `RGB`), `mob.layout` (`Original` / `Amniview`), `mob.density` (`Compact` / `Cozy` / `Spacious`), `mob.icon_pack` (`Native` / `Line` / `Glyphs` / `Emoji`), `mob.accent` (`8` swatches + reset), `mob.fx` (`Theme Effects`), `mob.braid_form` (`Braid` cross-theme `1.35×` corners), `mob.lite` (`Lite Mode`), `mob.clear_edges` (`Clear Edges`), `mob.dms_first` (`DMs Above Channels`).
- **Accessibility (`kind=15`):** `mob.ui_scale` (`80%–140%`), `mob.msg_scale` (`80%–160%`), `mob.line_sp` (`Normal` / `Relaxed` / `Loose`), `mob.readable` (`Atkinson Hyperlegible`), `mob.contrast` (`High Contrast`), `mob.underline` (`Underline Links`), `mob.large` (`Large Touch Targets` >= `48dp`), `mob.motion` (`Reduce Motion`).
- **Chat, Privacy & OS Controls (`kind=12` + `kind=27`):** `mob.quiet` (`Quiet Mode`), `mob.hide_media` (`Hide Media Until Tap`), `mob.hide_embeds` (`Hide External Embeds`), `mob.swipe_dir` (`Swipe Left` / `Swipe Right` / `Off`), `mob.swipe_mode` (`reply` / `quote`), `mob.swipe_res` (`Easy` / `Normal` / `Firm`), `mob.quick_emoji` (`5` quick-react emojis), `mob.dtap_own` (`same` / `edit` / `reply` / `off`), `mob.gutter` (`0–28dp`), `mob.chat_bg` (custom wallpaper picker/reset), `mob.avatar_shape` (`circle` / `rounded` / `hex` / `diamond`), `mob.auto_scroll` (`hybrid` / `always` / `manual`), `mob.embed_size` (`full` / `medium` / `small`), `mob.previews_folded`, `mob.emote_words`, `mob.official_mode` & `mob.highlight_staff`, `mob.hide_nsfw`, `mob.read_rcpt` & `mob.chan_rcpt`, `mob.skip_anims`, `mob.activity` (custom "Playing…" status), `mob.app_lang` (`8` UI tables: `en/pt/es/fr/de/pl/ru/uk`), `mob.launcher_icon` (`8` dynamic adaptive launcher icons), `mob.app_lock` / `mob.lock_after` / `mob.lock_pin` (salted PBKDF2-HMAC-SHA256), `mob.cert_pin` (TOFU / SPKI SHA-256 TLS pinning + Clear/Re-pin + Hardware Token Vault status), `mob.tutorial_done`, plus zero-Google in-RAM **UnifiedPush** registration.

---

## 4. Built-In Arcade (`13` Games) & Offline Utilities (`4` Tools)

- **13 Offline Mini-Games (`src/mob_games.he`):** `2048`, `Snake`, `Minesweeper`, `Hexsweeper`, `Tetris`, `Connect Four` (vs tactical AI), `Checkers` (vs AI + kinging/captures), `Chess` (vs capture/center AI + promotion), `Sudoku` (generated puzzles + live error highlight), `Solitaire` (Klondike 7-column + draw pile + foundations), `Bejeweled` (8×8 match-3 cascade), `Color Blast` (10×10 flood-fill collapse), `Tower Defense` (Pulse/Beam/Frost towers + Geometric/Idle wave engine) — all tracking persisted high scores in `game_scores.json`.
- **4 Offline Utilities (`src/mob_utils.he`):** `Calculator` (arithmetic + sqrt + copy/send to chat), `Quick Notes` (`quick_notes.json` + send to chat), `Scribblepad` (7 colors, 3 stroke widths, undo/clear, native RGBA→PNG encode & direct chat upload), `Stopwatch & Countdown Timer` (lap history, presets, haptic finish alert).

---

## 5. Intentional Non-Goals (Privacy & Zero-Bloat Guarantees)

- **AdMob / Ad Consent:** Permanently excluded (zero ad SDKs, zero tracking).
- **Google Firebase Cloud Messaging (FCM):** Permanently excluded; replaced by zero-Google open **UnifiedPush** (`UnifiedPushReceiver`, compatible with `ntfy` and any UnifiedPush distributor).
