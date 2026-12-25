# HavenHelium 9.5.0 vs Original Haven Android — Parity Audit

This matrix maps **HavenHelium 9.5.0** to the Android **Haven Mobile `v9.4.2-alpha-mobile`** sources. The original status labels describe source coverage. Changes from `v9.4.3`, `v9.4.4` and `v9.4.5` were ported from their source and are listed in the [changelog](CHANGELOG.md). Device behavior requires separate checks.

## Android composer, December 21

Compared the debug app built from tag `v9.4.2-alpha-mobile` and the ARM64 Helium app on a disposable 1080 × 2400 Android emulator at 420 dpi. Both used the same synthetic moderator and announcement channel through an isolated local server. Both showed the same eight results in order for `lol` and five visible rows for `:lol`. Helium accepted further text after tapping the first suggestion. Long presses added and removed the second result. A first ARM64 build crashed during filtering despite passing host tests. Switching the rank buckets to initialized dynamic storage fixed the reproduced crash.

Host coverage in `t_compose` includes reply redaction, catalog searches, permission changes, remote favorites and ranked completions. The phone comparison still shows differences in the header icons, file rows and message spacing. A popup match does not establish full composer or keyboard parity.

## Share and calls, December 21

The original Android build and Helium displayed the same ten Share actions for the fixture administrator. The emulator opened the system camera and returned a captured JPEG. Selecting a document from Photo (mark as spoiler) staged one image with the spoiler flag and removing it left the composer empty. No message was sent. The server's schedule count changed from zero to one and back to zero when a future draft was queued and canceled. The time picker inserted a token. The Message Timestamps plugin still showed relative times after an in-place APK update.

The test profile used the Android emulator with generated camera frames and a native desktop peer on the loopback fixture. The peer decoded 192 camera frames at 640 × 480 and received 745 audio packets with voice activation off. The emulator displayed synthetic color bars. The emulator had no microphone input. Hangup released the camera and voice service. Separately, two host test executables built from the Android and desktop transports each decoded 723 encrypted audio packets and 199 synthetic video frames. The Android UI call used a token-only account. Verify encrypted device calls, simultaneous camera and screen sharing, relay transport and interruption recovery separately.

The phone comparison exposed the missing thread Context control, root message and thread Share menu.

## Android thread replies, December 21

The v9.4.2 reference and Helium both opened the thread from a long press on the same fixture message. The default menu hid channel readers. The Share sheet offered GIF, sticker, photo, camera and file. The Android document picker staged a PNG. A forced transport close followed by a new socket connection kept the open thread, PNG and unsent caption. The wide display retained all three. Removing the PNG, inserting an emoji and using Context returned to the highlighted parent. No message was sent. Local delivery tests also cover thread upload timers, role flags and a change of destination before upload completion.

The fixture had no replies on this parent. Cross-channel discovery and unread filters need their own tests.

## Android discovery, pins and members, December 21

The Android emulator compared the original and Helium on a synthetic channel and a second channel with three thread replies. Both clients opened the all-channels feed and read the other channel's root and replies. The new sheet includes unread and following filters. The expanded display showed the same replies. Returning to phone width and interrupting the fixture socket preserved the view. The thread suite covers update order, remote read state, request retries and account separation.

Four fixture pins exposed the missing preview. Helium opened the pin, copied its content on Android and jumped to the original message. The isolated account card showed the uploaded profile data, joined date, roles and permission-based actions. The local nickname survived an app update and an edit from the Android keyboard. No user account was used. No live moderation actions were performed. Tests cover pin permissions with an in-memory transport, nickname isolation, palette hashes, remote image restrictions, blocked-message state and stale responses.

The remaining comparisons include the AmniView grouping, profile links and gradients, nested moderator dialogs, translated text and accessibility sizes.

## Search and the channel sheet, December 21

The Android reference returned two messages for `hey` in general. The ARM64 build returned those same messages and changed the order with Oldest. The new full-screen search can use the current channel, all channels or loaded private messages. The mentions button opened both results across channels. The sender picker included the same four recent authors and two offline members on the narrow and expanded screens. Selecting a result returned to its message. The calendar inserted a date filter without requesting a time.

The drawer's channel dialog showed Join, Create and the encryption option. Empty Join displayed the validation message. The offline `t_search` test covers channel request fields, missing encryption keys, tag suggestions, older servers, late replies, throttling, page retry, read receipts and private search without a socket write. No real member, channel or message was changed by these checks.

Remaining differences include search result typography, video thumbnails, tag links, accessibility and drawer positioning after a width change.

## Message selection and channel menus, December 21

Compared the original Android app with Helium on the same isolated general channel at 1080 × 2400 and 2208 × 1768. Long press brought up the same ordered message actions. Move opened a category tree with a disabled current channel, search, collapse controls and a separate thread destination picker. Selecting two rows, filtering for a nested channel and backing out retained the selection. Helium adds Copy to the selection bar.

The speaker previously switched mute immediately. It now opens the original notification choices. The administrator can open the separate three-level member default menu. Back returns to the drawer. The active choice, pin indicator, private lock, nested indentation, status text and badges use channel and account state.

The offline tests in `t_move` exercise permission, destination and account checks, filtered hierarchy, limits, request payloads, rejection and confirmation. `t_menus` covers member defaults, mute expiry and personal choices. The emulator exercised navigation and cancellation. No destination, deletion or server default change was confirmed. Actual permission changes, offline reconciliation and separate topic-list behavior still need coverage.

## Focus navigation, inbox and DMs, December 21

The isolated Android reference and native clients each showed two older mentions in #general. In Helium the mentions filter, unread filter, group collapse, expand and jump opened the expected context. Checked the split view at 2208 × 1768. The phone checks at 1080 × 2400 included channel info, attachment actions, switching the sort to Alphabetical, creating and folding a category, reloading, opening the server list and long-pressing for notification choices. Local t_activity, t_share and t_menus cover event separation, mute rules, sort order, pin limits in implementation, tray variants and metadata retention. These observations cover the fixture and do not certify every account or device.

The first fast text injection into the category prompt reordered characters. Two composer injections preserved order. Keep testing IME entry. The native client held a large PNG on its loading state through the last sample at 7.63 seconds on the unoptimized comparison build. Activity colors, typography and chat image sizing still differ from Android.

## Image worker and comparison, December 21

The same private fixture served a 3440 × 1440 PNG on three fresh launches of the ARM64 debug client on the isolated Android emulator. Screenshots sampled the first channel tap followed by a tap on its title. The synchronous version still showed the placeholder at the last sample (7.63 seconds). With both transfer and decoding on the Helium worker the full preview was visible in sample 7 (3.71 seconds). These screenshot times are upper bounds on the sampled unoptimized builds.

The UI owns textures and matches replies by unique request number. Eviction and account switches cancel network requests. Account pin values travel with their requests. The worker idles on an empty queue and caps both outstanding work and individual transfer size. The Android linker retains the PNG reader already provided by libpng. The offline image test exercises queue slots, invalid content, alpha and unsafe URL rejection.

## Upload privacy and destination checks, December 21

The mobile upload queue now strips location metadata from its memory copy before the encrypted or ordinary multipart request. It checks the server extension list and refuses DM media when the recipient key is missing. JPEG and PNG EXIF are reduced to orientation when present. Other EXIF fields can be removed. WebP and ISO media keep their chunk lengths and offsets.

The isolated `t_location` run used the original eight media fixtures. It checked source preservation, PNG alpha, rotation, WebP chunk size, movie location fields, blocked extensions, a missing key and a thread upload after navigation. The test inspected request bytes before transmission. Phone content providers, upload cancellation, tags and transcoding still need comparison.

## Saved servers and image idle time, December 21

The isolated loopback server accepted a synthetic account list, returned a named server and removal, and accepted the merged encrypted result. Re-reading with the wrong wrapping key left the account bytes unchanged. Switching away canceled a pending read. The mobile client keeps the wrapping secret in memory after password login. Restored sessions need a fresh password login to sync.

The old image worker polled when given a negative timeout. An explicit blocking receive dropped idle thread use from 99% to below 1% in the local worker benchmark. On the same emulator at 2208 × 1768 with two pictures loaded, four top samples measured 339 process CPU ticks before and 13 after. The optimized APK digest begins `0a1ecd01b273`. These are synthetic measurements.

## Image viewer and clipboard, December 21

Compared the original and Helium on a three-image chat. The viewer opens the selected occurrence, fits the available area, toggles the toolbar on a single tap and zooms on two taps. The synthetic 3440 × 1440 PNG exposed a brightness difference. The same crop averaged 29,728 in the original, 41,388 before the untagged 16-bit PNG correction and 29,669 after on the 0–65,535 scale including alpha.

The emulator copied the 17,735,256-byte picture with the local server offline. Clipboard content, keyboard attachment and saved image matched their respective source SHA-256 digests. The Android keyboard retained the preceding text while staging the image. Removing the attachment released its private picker copy. The wide emulator saved the logo to Pictures/Haven. The optimized ARM64 build starts with `984f7105d59e`.

`t_images` verifies duplicates, hidden items, gesture boundaries and authenticated direct and group media including failure cases. Physical pinch, accessibility actions and all formats still need separate checks.

## Mobile device lock, December 21
The previous switch could claim protection without requesting a credential. The Android bridge now uses a separate challenge for unlock, enrollment and removal. The Helium gate blocks content and read receipts until unlock. Loss of the device credential keeps the gate closed and asks for a screen lock. The phone-wide setting lives in the app’s private data.
On the isolated API 35 emulator I tested cold start, cancel, retry, authenticated disable and the missing-credential warning. Opening Recent Apps directly exposed the live surface with Android’s task snapshot setting alone. Enabling FLAG_SECURE kept both the preview and the screen capture black. Screenshots and screen sharing of Haven are consequently hidden while App lock is on. The temporary emulator screen credential was removed after testing. The local lock test exercises timeouts, picker grace, stale responses and missing credentials. Other Android versions, fingerprint hardware and picture-in-picture need separate checks.

## Mobile Accessibility, December 21
Compared the original Accessibility activity and the new full-page Helium screen on the same API 35 emulator. Both text sliders have 80% to 200% steps. Message size is applied to messages and their input. The device preference survives a process restart. I exercised loose spacing, Atkinson Hyperlegible, high contrast, motion, large targets, the font license dialog and reset. Reset preserves Lite mode.
At both maximum sizes the original Helium implementation exhausted the Android array reservation while building the font texture. Both adjusting and reopening at that size caused a process exit. The new raster budget is independent of layout sizes. I verified a cold open at maximum and entered a channel with both sizes at 200%. Some secondary labels have less room at large sizes and the preview line breaks still differ. Hardware accessibility services and the complete large-text screen set need further verification.

## Android overlay change, December 21

After installation the launcher sometimes replaced Haven with no crash report. The API 35 emulator reproduced this during a font overlay change. Android requested an activity restart with configuration mask `0x80000000` and SDL exited on the second `onCreate`. The original PID 3329 disappeared. Declaring `assetsPaths` and related display configuration changes on `HavenActivity` kept PID 3659 alive while enabling and disabling the same overlay. The packaged configuration mask was `0xd000ffff`. Both configurations delivered `onConfigurationChanged`. The same process also survived the transition to 2208 × 1768 and back.

## Friends and avatar appearance, December 21

Original Friends on the API 35 emulator showed an empty view, three offline rows and a remove dialog. The first Helium test used numeric placeholders for offline friends. The next build resolved names through the permitted member list and kept the test profile’s local nickname. Tapping a row opened that person's profile. Cancel preserved all three. Confirm removed the selected ID, the fixture stored the remaining two IDs and Message opened the correct empty DM. The expanded view retained both rows. No messages were sent. Helium scopes the cache to account and server to prevent numeric IDs on unrelated servers from crossing over.

The shape picker now offers the original five choices through Avatar. The test server stored hex and You displayed a hexagon. Triangle remains local because the server normalizes that value to circle. Shape glyphs use drawn geometry after the test exposed a missing font character. Tests in t_images cover the masks, alpha preservation and center cropping. The picker and photo rendering still need comparison with actual profile images.

## Android menus and settings, December 21

[Source inventory](PORT_INDEX.md) tracks 200 Android Kotlin files, 26 layout XML files and 73 shared Kotlin files. The tables below identify code locations. Earlier coverage labels overstated equivalence. Screens, gestures and permissions need separate checks against the same account state.

Compared the original Android build from the pinned tag in demo mode with an optimized Helium ARM64 debug build on an isolated Android emulator. Used a synthetic server in Helium. The demo and server have different roles, channels and messages, so the comparison checks navigation, presentation and eligible actions separately. Tested Settings on narrow and expanded screens, theme browsing, Christmas preview, the Focus You tab, the group picker and long-press menus. Opened and canceled Delete. No invitations or destructive actions were required.

Run `t_menus` with `t_flow`, `t_translation` and `t_entry`. The 74-row test checks IDs and order, not all destination behaviors. Name-color tests exercise role lists and payloads offline. The main appearance save batches 49 fields in one preference commit. An unchanged batch skips the disk write.

The Android emulator exercised the server-backed controls with a disposable account. The name-color picker listed two roles. Active sessions, blocked users, the group member list and the automatic deletion picker received live replies. The confirmation flows were canceled without entering passwords. Session revocation, deletion and unblocking still need separate end-to-end verification.

The Socket.IO client returns a list of callback arguments. The mobile readers now decode the first argument. Incoming events previously diverted to an unread queue reach their registered handlers. Tests cover sessions, message burns, channel-scoped moves and purge events. Neither event routing nor literal name coverage proves full server equivalence.

Still open are the release popups and reminders, export to Downloads, debug recording, profile and administration dialogs, customized DM sections and parts of the reactions editor. The ads switch is unavailable. Desktop and iOS need independent reviews.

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

## 1. Icon mappings

All `3` official icon fonts (`haven_icons_native.ttf`, `haven_icons_line.ttf`, `haven_icons_glyphs.ttf`) from `v9.4.2-alpha-mobile` are bundled in `app/fonts/`, and Appearance supports all `4` icon packs (`Native`, `Line`, `Glyphs`, `Emoji`), rendered `2×2` oversampled at `14`, `18`, `22`, and `24dp`.

| Range | Count | Coverage | Status |
|---|---:|---|---|
| `1..53` | `53` | Core navigation, drawers, composer, voice bar, reactions, polls, mentions, notes, games, admin, settings, appearance, accessibility, diagnostics, official | Mapped |
| `54` | `0xE006` (`video`) | Inline video cards & native player triggers | Mapped |
| `55` | `0xE010` (`screen-share`) | Voice call Mobile Screen Share (`MediaProjection`) | Mapped |
| `56` | `0xE014` (`pip`) | Voice & Video Picture-in-Picture controls | Mapped |
| `57` | `0xE02A` (`info`) | Walkthrough & info disclosure rows | Mapped |
| `58` | `0xE02C` (`nsfw`) | NSFW filter badges & controls | Mapped |
| `59` | `0xE039` (`download`) | Lightbox image Save to Gallery / Photos | Mapped |
| `60` | `0xE045` (`bot`) | EasyBot Studio | Mapped |
| `61` | `0xE047` (`unlock`) | App Lock PIN & Biometric gate | Mapped |
| `62` | `0xE04F` (`tag`) | Forum post topic tags | Mapped |
| `63` | `0xE076` (`timer`) | Stopwatch & Countdown Timer utility | Mapped |
| `64` | `0xE079` (`calendar`) | Guild Pages, Docs & Calendar hub entry | Mapped |
| `65` | `0xE08A` (`sparkles`) | Dynamic Launcher Icon Style picker & Walkthrough | Mapped |
| `66` | `0xE08C` (`trophy`) | High Scores & Arcade leaderboard entry | Mapped |
| `67` | `0xE0BF` (`sticker`) | Sticker Picker tab in Emoji/GIF/Stickers sheet | Mapped |
| `68` | `0xE0C0` (`gif`) | GIF Search tab in Emoji/GIF/Stickers sheet | Mapped |

---

## 2. Layout & Screen Matrix

| Original `v9.4.2` Screen / XML | HavenHelium `9.5.0` Equivalent | Status |
|---|---|---|
| `activity_splash.xml` | Instant native launch + optional server-switch animation (`mob.skip_anims`) | Mapped |
| `activity_connect.xml` | `draw_connect` (Hex-H logo, saved server pills, URL input, Community/Local buttons) | Mapped |
| `activity_login.xml` | `draw_login` + `kind=18` (Login, Register, Token, Password toggle, Autofill, 2FA, Recovery, Guest) | Mapped |
| `activity_main.xml` | `Original` side drawers + `Amniview` customizable Focus + `>= 600dp` automatic `3`-pane Fold/Tablet layout | Mapped |
| `item_message.xml` | `draw_msgs` (4 avatar shapes, custom wallpaper, gutter, role/staff highlight, pin, NSFW reveal, Markdown/spoilers/quotes/code/mentions, inline media/video cards, polls, bot parts, `Translated from` pill, reactions, threads, read/channel receipts, swipe reply/quote) | Mapped |
| `ForumAdapter.kt` / Forum View | `draw_msgs` Forum List/Gallery Card View + `kind=28` New Forum Post sheet | Mapped |
| `GuildPageActivity.kt` | Overview, document and bracket channels open `guild_page` (`mob_guild`) | Mapped |
| `ui/AdminTools.kt` | Moderation tools open `patrol_page` (`mob_patrol`) | Mapped |
| `item_channel.xml` / `item_category_header.xml` | `draw_chan_row` / `draw_chan_tree` (Full-bleed active + `3dp` accent bar, `#`/`🔒`, mute speakers, unread pills, voice count, collapsible categories, DMs sort) | Mapped |
| `item_member.xml` / `item_friend.xml` / `activity_friends.xml` | `draw_right_drawer` (member search, scrollable Friends list, online/offline groups, server preference, profile add/remove) | Shared preference logic tested offline |
| `activity_settings.xml` / `AccessibilityActivity.kt` | `mob_settings`, `settings_page`, gallery, pickers and linked forms | Partial |
| `activity_search.xml` / `sheet_pinned.xml` / `sheet_thread*.xml` | `kind=7` Search, `kind=3` Pins, `kind=4` Threads list & reply composer, `core::jump` highlight | Mapped |
| `sheet_channel.xml` / `sheet_user_profile.xml` | `kind=2` Channel Info, `kind=21` Channel Long-Hold, `kind=22` Server Long-Hold, `kind=5` User Profile | Mapped |
| `item_voice_user.xml` | `kind=11` Voice & Video Call (per-user `0–200%` volume, talking rings, mute/deafen, camera, Mobile Screen Share, PiP, `VoiceKeepAliveService`) | Mapped |
| `activity_image_viewer.xml` | `kind=19` Lightbox with `1.0×–3.5×` Zoom, Drag-Pan, Save to Gallery/Photos, and Copy URL | Mapped |
| `activity_video_viewer.xml` | Native Android `VideoViewerActivity` (with PiP) & iOS `AVPlayerViewController` (with PiP) | Mapped |
| `activity_games.xml` (`games/*.kt`, `utilities/*.kt`) | `kind=23` 3-tab Hub (`Games (13)` · `Utilities (4)` · `Server Hub`) + full native `mob_games.he` & `mob_utils.he` | Mapped |
| `EasyBot.kt` / `BotScriptEngine.kt` | Sheet 84 EasyBot Studio + `mob_easybot.he` engine (`easybots.json`, blocks, templates, fetch, scripts through `script-req`) | Mapped |
| `LinkGuard` / `Tutorial` / `AppLock` | `kind=24` LinkGuard (`trusted_hosts.json`), `kind=25` 4-Step Walkthrough, `mob_extra::draw_lock` PIN + OS Biometrics | Mapped |
| `dialog_ad_consent.xml` / Firebase FCM | Intentionally removed (zero ads, zero Google SDKs) — replaced with zero-Google `UnifiedPushReceiver` | Mapped |

---

## 3. Settings and stored preferences

- **Appearance (`kind=9`):** `mob.theme` (`51` presets + animated `RGB`), `mob.layout` (`Original` / `Amniview`), `mob.density` (`Compact` / `Cozy` / `Spacious`), `mob.icon_pack` (`Native` / `Line` / `Glyphs` / `Emoji`), `mob.accent` (`8` swatches + reset), `mob.fx` (`Theme Effects`), `mob.braid_form` (`Braid` cross-theme `1.35×` corners), `mob.lite` (`Lite Mode`), `mob.clear_edges` (`Clear Edges`), `mob.dms_first` (`DMs Above Channels`).
- **Accessibility (`kind=15`):** `mob.ui_scale` (`80%–200%`), `mob.msg_scale` (`80%–200%`), `mob.line_sp` (`Normal` / `Relaxed` / `Loose`), `mob.readable` (`Atkinson Hyperlegible`), `mob.contrast` (`High Contrast`), `mob.underline` (`Underline Links`), `mob.large` (`Large Touch Targets` >= `48dp`), `mob.motion` (`Reduce Motion`).
- **Chat, Privacy & OS Controls (`kind=12` + `kind=27`):** `mob.quiet` (`Quiet Mode`), `mob.hide_media` (`Hide Media Until Tap`), `mob.hide_embeds` (`Hide External Embeds`), `mob.swipe_dir` (`Swipe Left` / `Swipe Right` / `Off`), `mob.swipe_mode` (`reply` / `quote`), `mob.swipe_res` (`Easy` / `Normal` / `Firm`), `mob.quick_emoji` (`5` quick-react emojis), `mob.dtap_own` (`same` / `edit` / `reply` / `off`), `mob.gutter` (`0–28dp`), `mob.chat_bg` (custom wallpaper picker/reset), `mob.avatar_shape` (`circle` / `rounded` / `hex` / `diamond`), `mob.auto_scroll` (`hybrid` / `always` / `manual`), `mob.embed_size` (`full` / `medium` / `small`), `mob.previews_folded`, `mob.emote_words`, `mob.official_mode` & `mob.highlight_staff`, `mob.hide_nsfw`, `mob.read_rcpt` & `mob.chan_rcpt`, `mob.skip_anims`, `mob.activity` (custom "Playing…" status), `mob.app_lang` (`8` UI tables: `en/pt/es/fr/de/pl/ru/uk`), `mob.launcher_icon` (`8` dynamic adaptive launcher icons), `mob.app_lock` / `mob.lock_after` / `mob.lock_pin` (salted PBKDF2-HMAC-SHA256), `mob.cert_pin` (TOFU / SPKI SHA-256 TLS pinning + Clear/Re-pin + Hardware Token Vault status), `mob.tutorial_done`, plus zero-Google in-RAM **UnifiedPush** registration.

---

## 4. Built-In Arcade (`13` Games) & Offline Utilities (`4` Tools)

- **13 Offline Mini-Games (`src/mob_games.he`):** `2048`, `Snake`, `Minesweeper`, `Hexsweeper`, `Tetris`, `Connect Four` (vs tactical AI), `Checkers` (vs AI + kinging/captures), `Chess` (vs capture/center AI + promotion), `Sudoku` (generated puzzles + live error highlight), `Solitaire` (Klondike 7-column + draw pile + foundations), `Bejeweled` (8×8 match-3 cascade), `Color Blast` (10×10 flood-fill collapse), `Tower Defense` (Pulse/Beam/Frost towers + Geometric/Idle wave engine) — all tracking persisted high scores in `game_scores.json`.
- **4 Offline Utilities (`src/mob_utils.he`):** `Calculator` (arithmetic + sqrt + copy/send to chat), `Quick Notes` (`quick_notes.json` + send to chat), `Scribblepad` (7 colors, 3 stroke widths, undo/clear, native RGBA→PNG encode & direct chat upload), `Stopwatch & Countdown Timer` (lap history, presets, haptic finish alert).

---

## 5. Intentional Non-Goals (Privacy & Zero-Bloat Guarantees)

- **AdMob / Ad Consent:** Permanently excluded (zero ad SDKs, zero tracking).
- **Google Firebase Cloud Messaging (FCM):** Permanently excluded; replaced by zero-Google open **UnifiedPush** (`UnifiedPushReceiver`, compatible with `ntfy` and any UnifiedPush distributor).
