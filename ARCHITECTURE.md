# HavenHelium Architecture Map

This document maps the complete source structure, compilation pipeline, runtime loop, native platform bridges, and persistence layout of **HavenHelium 9.5.0**.

## 1. System & Cross-Platform Build Pipeline

```mermaid
flowchart TD
    subgraph Core["Self-Contained Helium Core (src/)"]
        MM["mob_main.he\nUI, Gestures, Forum, Navigation, Sheets"]
        ML["mob_look.he\n51 Themes, Density, Scale, 41 Prefs"]
        MI["mob_icons.he\n68 Vector TTF Glyphs + Hex-H"]
        MF["mob_fx.he\nTheme Ambient & Particle FX"]
        MX["mob_xlat.he\nAuto-Translate Queue & Toggle"]
        ME["mob_extra.he\nLinkGuard, EmoteWords, GIF/Stickers, App Lock, UnifiedPush"]
        SV["sec_vault.he\nAES-256-GCM Token Vault, PBKDF2 PIN, Strict HTTPS, SPKI TOFU Pinning"]
        MU["mob_utils.he\nCalculator, Quick Notes, Scribblepad PNG, Stopwatch & Timer"]
        MG["mob_games.he\n16 Offline Games, Web Game List + Records"]
        CR["core.he\nSocket.IO, REST, State, Channels, Auth"]
        MD["md.he + vfmt.he + emo.he + gif.he\nMessage text engine, Emoji Atlas, Animated GIF"]
        E2E["e2e.he + grp.he + dsa.he\nX25519 + ML-KEM + ML-DSA + Group Epochs"]
        RTC["rtc.he + dtls.he + vpx.he + cam.he + gnm.he + snd.he\nNative Opus / SpeexDSP / VP8 / DTLS WebRTC"]
        MM --> ML & MI & MF & MX & ME & SV & MU & MG & CR & MD
        CR --> SV & E2E & RTC
    end

    HCN["Helium Compiler (hcn --c --static)"]
    Core --> HCN

    subgraph Android["Android Target (arm64-v8a + x86_64 · API 26–36)"]
        ANDC["CMake + NDK Clang -O2\n-Wl,-z,max-page-size=16384"]
        ANDSO["libmain.so\nSDL3 + Nuklear + FreeType + HarfBuzz\nOpus + SpeexDSP + libvpx"]
        ANDHOST["android.gold → android.he → JVM classes\nHavenActivity + VideoViewerActivity\nVoiceKeepAliveService + UnifiedPushReceiver\n8 Adaptive Themed Launcher Icons"]
        APK["app-release.apk (21.5 MB for both processors)\nzipalign -P 16 verified"]
        HCN --> ANDC --> ANDSO --> APK
        ANDHOST --> APK
    end

    subgraph iOS["iOS Target (arm64 · iOS 16+)"]
        IOSXG["XcodeGen + Clang -O2"]
        IOSBR["ios_main.c + ios_bridge.m\nUIKit + CoreText AppleColorEmoji\nAVKit PiP + LocalAuthentication + PHPicker + UNNotifications"]
        IOSAPP["HavenHelium.app\nshare, push, screen share and widget extensions"]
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

The bridge writes `HavenActivity`, `Notices` (channels, wording, posting), `NoticeWork`, `NoticeReply` (inline reply, mark read, mute), `ShareReader`, `UnifiedPushReceiver`, `PushService` and `PushToken` (Firebase), plus the hosting and call services. The application ID is `com.havenapp.mobile` and the class namespace is `com.havenapp.helium`. Set `HV_GOOGLE` to the path of `google-services.json` to include the Firebase settings. A build without it uses UnifiedPush. Set `HV_KEYS` to the path of `keystore.properties` for a signed release build. Without it the script makes a debug build.

On iPhone `ios/push`, `ios/share`, `ios/broadcast` and `ios/widgets` are separate extensions beside the app. They read the shared app group folder. `HN_PUSH_KEY` hands the app its push key from the Keychain. `ios_absent.c` satisfies the names of Android camera and media calls that the shared code mentions and never uses on iPhone.
Edit the component definitions in `android/bridge/android.gold` and run `gold build android.gold` in that directory. The class writer resolves Android and JDK type names, method descriptors, field references, branches, and exception tables. Verify changes on Android because a successful host build alone cannot validate framework method signatures.
## 2. Runtime Data, Crypto & Platform Bridge Flow

```mermaid
flowchart LR
    SRV["Haven Server\nHTTPS REST + Socket.IO\n/api/health · /api/translate · /api/gif/* · /api/stickers"]
    CORE["core.he + mob_xlat.he + mob_extra.he\nNon-Blocking HTTP/WS Pump"]
    E2["e2e.he / grp.he / dsa.he\nSeal & Unseal DM / Group Payloads"]
    UI["mob_main.he + mob_games.he + mob_utils.he\nSDL3 GPU + Nuklear Immediate UI"]
    DISK["Private App Storage\nservers.json (AES-256-GCM enc1 tokens) · vault.key (Keystore-wrapped)\ncert_pins.json (SPKI SHA-256 TOFU) · friends.json · easybots.json\ntrusted_hosts.json · quick_notes.json · games.txt\nprefs-shared · prefs-* (PBKDF2 PIN) · e2e-* · emoji-cache/ · certs/ · fonts/"]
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
| `glyph-req` | Core → OS | Draws letters the app fonts lack with the system text engine | CoreText |
| `script-req` | Core → OS | Runs EasyBot code in a hidden web page. Three lines: `fresh` or `keep`, the call and the page. The page answers through `prompt('haven-bot', …)` into `script-res` | WKWebView |
| `page-req` | Core → OS | Shows a server game page inside the app. `open`, `move` or `close`, the address, left, top, right and bottom in ten-thousandths of the window, a size mark and the background color. A zero box hides the page and pauses it. Scores come back as `game score` lines in `page-res` | WKWebView |
| `tone-req` | Core → OS | Plays the notification sound once when a timer ends | System alert sound |
| `perm-res` / `screen-res` / `image-res` | OS → Core | Results for permission, screen share and picture saving | Results for picture saving |
| `ring-req` | Core → OS | Ringtone and vibration for incoming calls | Ringtone while the app is open |
| `audio-req` / `audio-res` | Bidirectional | Lists and selects the call audio output | `AVAudioSession` routes |
| `pipok-req` | Core → OS | Allows picture in picture during a video call | Not available |
| `copy-img-req` | Core → OS | Copies a picture to the clipboard | `UIPasteboard` |
| `datetime-req` / `datetime-res` | Bidirectional | System date and time pickers. A `d` prefix asks for the date only, `t` for the time only | `UIDatePicker` page |
| `dates-req` / `dates-res` | Bidirectional | Month and weekday names, AM and PM, first weekday and date patterns for a language tag from `DateFormatSymbols`. Kept in `dates.txt` for the next start | The same words from `NSDateFormatter` |
| `note-act` / `note-act-res` | Bidirectional | Handled inside `Notices` | Reply, mark read and silence from a notification |
| `shield-req` | Core → OS | Blocks screenshots with `FLAG_SECURE` | Not available |
| `reader-on` | OS → Core | `1` while an accessibility service runs, from an `AccessibilityManager` listener | VoiceOver and Switch Control notices |
| `reader-req` | Core → OS | Everything on screen for a screen reader, one line per item: kind, x, y, width and height in pixels, text. Kinds are 0 text, 1 button, 2 field, 3 message. Each item becomes a `ReaderSpot` view and unchanged ones stay, so focus holds | `HVSpot` accessibility elements on the root view |
| `reader-do` | OS → Core | `tap x y` or `hold x y`, played as a touch | The same plus `drag x y x y` for scrolling and `back 0 0` for the escape gesture |
| `speak-req` | Core → OS | `announceForAccessibility` for short notices | `UIAccessibilityAnnouncementNotification` |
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
| `icon-want.txt` | Core → OS | Icon name for the current theme. `onStop` enables the matching `com.havenapp.mobile.icons.Icon*` alias and disables the others | Not used |
| `up-req` / `up-endpoint.txt` / `up-status.txt` | Bidirectional | Zero-Google `UnifiedPushReceiver` saves endpoint only (no JWT on disk); Helium `mob_extra::up_sync` registers `/api/push/unifiedpush` from RAM | Local `UNUserNotificationCenter` |
| `notify-req` | Core → OS | `NotificationManager` (`NotificationChannel("haven_msg")`) | `UNUserNotificationCenter` local notification |
| `af-state.txt` / `af-commit` | Bidirectional | Virtual `AutofillManager` credential bridge | Hidden `UITextField` (`username` / `password` contentType) |
| `back-grab` / `back-press` / `bg-task` | Bidirectional | `OnBackInvokedCallback` (API 33+) + `dispatchKeyEvent` → pop overlay or `moveTaskToBack` | Native iOS edge swipe gestures |
| `perm-req` | Core → OS | Requests `RECORD_AUDIO` / `CAMERA` runtime permission | Handled via `Info.plist` usage descriptions |
| `host-req` | Core → OS | Starts or stops `HostService`, which runs `libhavenhost.so` | Not available |
| `share-req` | Core → OS | `ACTION_SEND` share sheet for invite links | `UIActivityViewController` |
| `info-req` / `info-res` | Bidirectional | Network, device, installer and push facts for reports and the connection check. `calm` asks only whether battery saver is on or the phone runs hot, which slows theme effects | The same facts from iOS |
| `captcha-req` / `captcha-res` | Bidirectional | Human check page for servers that ask for one at sign-up: address, key, light or dark, texts, colors and the page | The same page in a web view |
| `file-req` | Core → OS | Shares `image-out` as a named text file | `UIActivityViewController` |
| `bars-req` | Core → OS | Colors of the status and navigation bars with light or dark icons, sent when the screen edges change color | Not used |
| `ready-req` | Core → OS | Sent after the first frame on a new surface. Takes the launcher logo off the screen | Not used |
| `panel-req` | Core → OS | Opens the Wi-Fi or network settings | Opens Settings |
| `incoming-link.txt` | OS → Core | `ACTION_VIEW` `haven://` deep links | `openURLContexts` |
| `incoming-share.txt` | OS → Core | `ACTION_SEND` and `ACTION_SEND_MULTIPLE` through `ShareReader`: `share`, skipped count, file count, private copies, then text. 10 files, 100 MB each | `text` or `file` from `SDL_EVENT_DROP_FILE` |
| `seen-req` | Core → OS | Clears the notifications of a channel that was read | Removes delivered notifications of that channel |
| `update-req` | Core → OS | `check`, `start`, `restart` or `store`, handled by `Updates` with the Play in-app update library | Checks `testflight.json` for a newer beta and opens its link |
| `update-state` | OS → Core | Version code, priority and `available`, `downloaded`, `failed`, `blocked` or `none` | Not available yet |
| `notice-words.txt` | Core → OS | Translated channel names and button labels for `Notices` | Notification button labels |
| `notice-denied` | OS → Core | Notification permission was refused | Not used |

## 4. Module Map (`src/`)

`mob_main` owns the frame loop and draws every screen. The `mob_*` modules hold the rules and state it draws. `core` owns servers and events and never draws.

| Area | Module | Uses | Responsibility |
|---|---|---|---|
| Shell | `mob_main` | all app modules | Frame loop, gestures, `Original`, `Amniview` and `3-Pane` layouts, server switch gate, drawer, chat list, composer, sheets, dialogs, picture cache |
| Shell | `mob_flow` | — | Wrapping and scrolling math |
| Shell | `mob_entry` | `mob_flow` | Text fields: selection handles, copy and paste bar, Return behavior, emoji inside text |
| Shell | `mob_look` | `core`, `prefs`, `sec_vault` | Themes, fonts, density, corner radii, layout and appearance settings |
| Shell | `mob_fx`, `mob_icons` | `mob_look` | Theme effects, icon glyphs |
| Shell | `letters` | — | Text shaping for scripts the app fonts lack, drawn from the phone's own text engine through `glyph-req`. Desktop builds read system fonts on a background thread |
| Shell | `say`, `wide` in `mob_main` | `md`, `emo` | The one text painter and its measure. Both split out emoji and draw them from the color atlas `EM`, so labels, menus and messages match |
| Shell | `plain_faces` in `mob_main` | `text/still` | Original layout and 3-Pane use the system font of the phone. `still::face` cuts five fixed weights out of its variable font once and keeps them as `face-*.ttf`. Focus uses Archivo and the readable option uses Atkinson. `EM` and `md::LH` carry the line height of the chosen font |
| Shell | Message rows in `mob_main` | `mob_look`, `core` | `row_flags` decides divider, date line, break line and group end. `fold_of` turns them into spacing. `msg_height` and `msg_row` both read `fold_of`, so measuring and drawing always agree. `band_ink` colors official posts, `bubble` draws joined bubbles, `spine_of` fades avatar link lines |
| Shell | `lang` | — | 112 languages from `app/fonts/words.txt`, `t` and `f` lookups, right-to-left flag  `caps()` upper-cases display text for Latin, Greek, Cyrillic and Armenian. |
| Session | `core` | `delivery`, `rtc`, crypto and rule modules | Socket.IO and REST client, servers, channels, messages, threads, forums, uploads, calls. Covers and burn timers (`reveal`, `expire`) and role menus (`role_pick`, `role_step`) live here and `mob_main` draws them |
| Session | `mob_door` | `sec_vault` | Entry state: terms, last address, stay logged in, tutorial flags, server names and icons the user picked. `page_icon` reads a server's icon from its home page |
| Session | `mob_legacy` | `prefs`, `sec_vault`, `pins`, `serversync` | One-time upgrade from the Kotlin and Swift apps: reads `shared_prefs/*.xml` (on iPhone `ios_carry` exports `NSUserDefaults` to `haven_apple.xml`, `swift()` reshapes it into the Kotlin files and `wipe()` removes them afterwards) and writes servers, logins, private keys, key pins, settings, mutes, followed threads, activity and push keys in this app's formats. Never replaces a file that exists, never deletes the old store |
| Session | `mob_trust` | `net`, `sec_vault` | Certificate and redirect prompts, chain repair, trusted keys per server |
| Session | `delivery` | — | Send queue, retry and duplicate protection |
| Session | `prefs`, `mob_settings`, `mob_data` | `core`, `sec_vault` | Per-account preferences, settings pages, storage and account data |
| Session | `mob_servers`, `mob_identity` | `core`, `e2e` | Saved servers, account sync, profile links |
| Session | `mob_lock`, `mob_access`, `sec_vault` | `mob_look` | App lock, contrast rules, token vault, certificate pinning |
| Chat | `vfmt`, `md`, `tstamp`, `mob_links` | `core`, `lang` | Message formatting, wrapped spans, timestamps, link rules |
| Chat | `mob_compose`, `mob_match`, `mob_share` | `core` | Composer rules, mention and emoji matching, attachments, scheduling |
| Chat | `mob_main` (`tale`, `tale_row`) | `core`, `mob_profile` | Group notices, missed calls and welcomes as centered lines. `core` marks them with `tell` |
| Chat | `mob_actions`, `mob_move`, `mob_search`, `mob_xlat` | `core`, `vfmt` | Message menu, bulk selection, channel tools, moving messages, search, translation |
| Chat | `mob_threads`, `mob_activity` | `core` | Thread index, activity inbox. A call is listed once it is missed |
| Chat | `mob_notice` | `mob_activity`, `mob_push`, `core` | Notification wording, icons, links, timed mute, reminders and custom activity list, saved in `notice.txt` |
| Chat | `mob_push` | `mob_main`, `mob_settings`, `host_main` | Push keys, payload unlock, per-server registration, mute and mention rules for a closed app, inline reply. `libhavenhost.so` runs `push::serve` when `HAVEN_PUSH` is set. State: `push.txt`, `push-room-*`, `push-seen.txt`, `push-facts.txt`, requests in `push-req` |
| Chat | `mob_inbox` | `core`, `mob_actions` | Content shared from other apps, held 10 minutes until a channel is picked |
| Chat | `mob_bots` | `core`, `mob_look` | Bot card model and rules: parts, widgets, answers, sealed payloads. `core` holds waiting clicks and forms (`Tap`, `bot_click`, `bot_form`, `bot_send`), `mob_main` draws cards (`bot_parts`), the menu (77) and the form (79) |
| Chat | `mob_embed` | `mob_trust`, `net` | Link previews: finds the first link, looks it up on three worker threads (X, Bluesky, YouTube, page tags, images), caches 96 cards and keeps fold state. Encrypted messages skip the server lookup. `mob_main` draws cards (`embed_card`) and the size dialog. `mob_webgame` places the inline YouTube player with the server address as Referer |
| Chat | `mob_forum` | `core`, `md`, `mob_look` | Topic titles, tags, sorting, letter art and gradients for list and gallery cards |
| Channels | `mob_cal` | `core`, `tstamp`, `lang` | Calendar channels: month grid, day bars, agenda, event sheet and form, answers, live changes. `cal_page` in `mob_main` draws |
| Channels | `mob_guild` | `core`, `tstamp`, `lang` | Overview, document and bracket channels as pages over the current channel: loading, editing with a newer-version check, seeding, results. `guild_page` in `mob_main` draws |
| Moderation | `mob_patrol` | `core`, `tstamp`, `lang` | Server tools behind Moderation tools: banned users and appeals, IP bans, invite links, audit log, link policy, AutoMod log, blocked names. `core::everywhere` checks server-wide permission. One queue of requests with timeouts. `patrol_page` in `mob_main` draws |
| Reports | `mob_flag` | `core`, `tstamp`, `lang` | Report form, moderator list (open, resolved, dismissed) and community policy. A live count from the server refreshes an open list or raises the Review notice. Hidden on servers without `get-community-policy`. `flag_page` in `mob_main` draws |
| Voice and audio | `mob_tape` | `core`, `images`, `vfmt` | One recorder and one player for the whole app. The phone does the audio work through files: `rec-req` (start, stop, level, cancel) answers in `rec-res` and `rec-level`, `sound-req` (path, position, speed, action) answers in `sound-res`, `awake-req` keeps the screen on. Calls, backgrounding and channel changes stop both. `sound_card` and `tape_bar` in `mob_main` draw |
| Bots | `mob_easybot` | `core`, `md` | EasyBot Studio: bots built from WHEN, IF and THEN blocks, templates, page fetches and JavaScript or Python actions with timeouts. `core` hands each new message over through `EARS`. `bot_page` in `mob_main` draws |
| Chat | `mob_friends`, `mob_group`, `mob_profile`, `mob_blocklist` | `core` | Friends, group picker, profile card, blocking |
| Chat | `mob_mod` | `core`, `tstamp` | Moderation tools on the member card: kick, ban, mute, warn, notes, history, roles and devices |
| Settings | `mob_ask` | `core`, `sec_vault`, `qr` | One dialog for account and server questions: text, numbers, server code, cleanup, admin transfer, two-factor, recovery codes, data export, account deletion |
| Channels | `mob_chan` | `core`, `mob_actions`, `tstamp` | Every channel dialog as one list of rows: topic, name, category, sub-channel, slow mode, expiry, media, private, members, merge, types, layout, group invites, picture tags, readers of official messages. Owns the calls and their answers; `chan_dialog` in `mob_main` only draws |
| Moderation | `mob_crew` | `core`, `mob_profile` | Members list: one `get-all-members` request per opening, filters and search run on the phone (`pick`), at most 150 rows drawn. `crew_sheet` in `mob_main` draws it as sheet 87 |
| Empty and error states | `mob_main` `down_card`, `media_sheet`, `mob_settings` `long` | `core`, `mob_check` | `down_card` replaces the chat after two failed connections and asks the phone for network facts (`facts_ask(7)`) to spot a VPN. `long` gives the full wording of a choice, `label` the short one |
| Home screen | `mob_widget` | none | Widget rules and layout. `push_step` publishes unread counts per server, `push::arrive` adds to them while the app is closed. `paint` writes one drawing plan per widget state under `<files>/widget/` (`all`, `none`, `p<address hash>`, `servers`, `choices`), then `widget-req` asks Android to redraw. The bridge classes `Widgets`, `WidgetHome` and `HavenWidgetConfigActivity` only apply plans. Provider names and the `haven_widget` preference file match 9.4.4, so placed widgets survive the update. On iPhone `paint` writes one file, `widget/feed`, with colors, servers with icons and unread boards. `hv_widgets` in `ios_bridge.m` copies it into the shared app group and `HVWidgets` in `ios_widgets.swift` reloads the timelines. `ios/widgets/` holds the WidgetKit extension with the same kinds as 9.4.4. Icons are packed under 29 KB. |
| Chat | `mob_outbox` | none | Send queue, one line per account: waiting, sent, in doubt, failed. One message is out at a time, retried after 2, 5 and 15 seconds, four tries at most. `core::say_to` adds, `mail_step` seals and sends, `mail_echo` matches the server's copy, `spy_step` asks over a second connection whether a doubtful message arrived, `mail_rows` shows the line at the end of the conversation with negative ids. `mob_main` draws the state (`mail_line`) and the dialog (`mail_panel`) |
| Chat | `mob_xlat` | `core` | Translation queue, newest messages first. Live results arrive through `s.tongues` |
| Encryption | `mob_pins` | `core`, `e2e`, `crypto` | Remembers each person's keys (`pins.*` in prefs) and raises an alarm when one changes. `code` makes the verification digits. `core::send_gate` stops a send that would go out unprotected and `judge` checks who signed a group message. `mob_main` holds the message (`Held`) and asks (`hold_panel`), with a strip above the composer (`foot_strips`) |
| Encryption | `core` (`key_*`, `keys_in`) | `e2e`, `grp`, `dsa` | Key status per server: unchecked, locked, out of sync, different, signing locked, no backup, healthy. Unlock, sync and reset. The public key is published on every connection. After a password change the open connection stores the new backup and waits for the server to close it. `key_dialog` in `mob_main` draws |
| Settings | `mob_board` | `core`, `mob_ask` | Rows, sliders and GIF key field of the Server Settings page |
| Message text | `md`, `mob_main` | `ui`, `emojis`, `core`, `tstamp` | `md::scan` lists the names, links and media lines a message needs. `md_tags` fills them from members, channels, emoji and saved servers. `md::layout` returns a `Page` of fragments, actions, code bands and tables in final pixels. `draw_md_body` paints it. Pages with lookups refresh when members or channels change |
| Server links | `mob_links`, `mob_hop`, `mob_main` | `sec_vault`, `core` | `links::target` reads channel, message, invite and root addresses. `hop_to` jumps on the current server, switches to a saved one and holds the target until it is live, or checks `/api/health` and offers to add the server. Answers are kept 30 minutes for Haven servers and 5 minutes for others |
| Settings | `mob_news` | `core`, `prefs`, `sec_vault` | Release notes: version rules, Markdown, word layout and the popup after a server update |
| Settings | `mob_log` | `prefs` | Debug recording: areas, ring of lines, automatic stop, saved recordings |
| Settings | `mob_report` | `core`, `mob_log`, `sec_vault` | Anonymous bug reports: editable sections, encryption to the report server, sent list with replies |
| Accessibility | `mob_reader` | `mob_main`, `lang` | Screen reader support. `tapped`, `field_box`, message rows and switches leave invisible marks in the draw list while a reader runs. `sweep` pairs the marks with the drawn words, `nodes` builds the reading list and `send` writes it. `next` and `exact` name a control that shows no words. `HN_READER=1` turns it on in a preview |
| Settings | `mob_check` | `net`, `sec_vault` | Connection check: DNS, TCP, TLS and Haven health for each address, plain-language verdict |
| Look | `mob_hue`, `mob_tint` | `mob_look`, `mob_images` | Color math for profile fades and avatar colors, banner color and profile theme editing |
| Media | `mob_images`, `mob_viewer` | `emo`, `gif`, `mob_location` | Background download and decode, avatar and card shapes for still and moving pictures, upload slimming, photo viewer |
| Media | `emo`, `gif`, `mob_emojis`, `mob_emojidata` | — | Emoji atlas, animation, picker data |
| Media | `mob_location` | `vfmt` | Removes location data, reads photo rotation |
| Extras | `mob_extra` | `mob_look` | Link guard, GIFs, stickers, UnifiedPush |
| Extras | `mob_games` | `mob_play`, every game module | Games hub: list, records, page frame, opening, saving and closing a game |
| Extras | `mob_webgame` | `mob_trust`, `sec_vault` | Finds the arcade and town pages of a server, places them and reads their scores. Hidden for servers with a hand-accepted certificate and for plain HTTP on Android |
| Extras | `mob_play`, `mob_sparks` | `mob_look`, `mob_ink` | Kit for games and utilities: saved values, touch, text, buttons, chips, confirm box. Sparks, damage numbers, beams and shake |
| Games | `mob_cookie`, `mob_shippy`, `mob_blast`, `mob_snake`, `mob_twenty`, `mob_tetris`, `mob_mines`, `mob_hexes`, `mob_four`, `mob_checkers`, `mob_sudoku`, `mob_chess`, `mob_sol`, `mob_gems`, `mob_idle`, `mob_geo` | `mob_play` | One file per game, each with `open`, `save` and `frame(area)` |
| Extras | `mob_utils` | `mob_play` | Calculator, stopwatch, timer, notes, scribble pad |
| Look | `mob_ink` | `emo`, `lang` | Text painter for every label: all scripts, right-to-left, emoji in the line |
| Calls | `rtc` | `dtls`, `gnm`, `vpx`, `mic`, `cam`, `shr` | Voice, video and screen share. `core::link_sync` marks a person after 17 seconds without a connection and tells their app, `snags` writes the warning and its details, `spare_relay` adds the public relay on mobile data |
| Calls | `snd` | `rtc` | Notification sounds |
| Crypto | `e2e`, `grp`, `dsa` | — | X25519 with ML-KEM for DMs, group epochs, ML-DSA signatures |
| Hosting | `mob_host`, `qr` | `core` | Hosting controls and invite code in the app |
| Hosting | `host_*` | each other | Phone server, a separate program built from `host_main` |

`t_*.gold` are standalone tests. Each one builds alone and prints a PASS line per check. `t_damage` sends thousands of damaged PNG, JPEG, WebP, GIF and SVG files through `images::process` in guarded threads and fails on any crash. Pictures over 55 million pixels are refused before decoding. `field_box` moves Enter to the next field of a form through `hop_step`.

Android launch: `HavenActivity.unpack` copies fonts, resources and certificates once per install. `files/unpacked` holds the install time. The `Roots` thread refreshes the phone certificates on later launches. `cover` draws the launcher logo over the surface until `ready-req` arrives. `Leave` drops the system splash at once so the logo stays still. `bars` stores `light-look` and picks the light splash on Android 13 and later. A quiet screen sleeps in `doze` on a semaphore that an SDL event watch rings.

Pages: `kit_page`, `kit_card`, `kit_row`, `kit_toggle`, `kit_field` and `kit_button` in `mob_main` lay out full-screen pages from top to bottom. `report_page`, `record_page` and `check_page` use them. `mono_view` shows logs.

Entry flow: `draw_connect` lists saved servers and takes an address, `draw_login` signs in or registers, and `front_layers` draws what sits above them: terms, language, two-factor, new password, server editing, tours and the certificate prompt. `front_tick` decides which one is due. Only the server being opened can raise a certificate or redirect prompt.

Forum flow: `core` pages topics by sort and tag, `mob_forum` turns a message into a `Topic`, `mob_main` draws `topic_card` or `topic_tile` and opens the topic as a thread. `topic_dialog` creates and edits topics. Co-hosts come from `core::Msg` topic data: `mob_forum` builds the byline, `topic_dialog` picks them from `Srv.mem`, `mob_actions` offers "Stop co-hosting", and an edit the server refuses because the text changed opens the conflict window with both versions.

### Drawing, pacing and memory

- `flow::render` decides whether a frame is due. Input, animation, new events and moving pictures ask for one, otherwise the loop rests.
- While something moves the loop waits at most 7 ms and the screen's own refresh sets the pace, so 60 and 120 Hz screens both get one frame per refresh. A fixed 17 ms wait misses every other refresh at 60 Hz.
- `rest` sleeps in short slices and returns as soon as `gfx::stirred` sees input. It rests 70 ms when the screen is still, 140 ms once nothing has moved for a while and 280 ms in the background. A chat with nothing moving is redrawn every 3.7 seconds. `SECONDS` marks a frame that shows a running countdown or clock and keeps the one-second redraw. Calls, voice messages and running requests keep the shorter step.
- `ui::fill_on_demand` looks up, measures and draws a letter the first time it appears on screen. The sheet starts at 1024 × 1024 and doubles when full. Fonts of different sizes share one parsed copy of the font file.
- The app turns off the motion sensor and controller polling that SDL starts by default. Both kept waking the processor.
- A press is judged by where the finger landed and where it lifted, read from the event list. A lift more than 10 units away is a swipe even when both arrive in one frame. A touch on a coasting list only stops it.
- Trusted root certificates stay packed as DER in one buffer (`crypto::Anchors`). `net::tls_judge` parses only the ones whose name matches the chain. `SSL_CERT_DIR` replaces the built-in set.
- Phone builds (`HR_ALIAS`) store byte arrays up to 1 KB in small heap slots. A growing text keeps its outgrown slots until the array is released, so earlier views stay valid. Larger arrays and arrays of other types own at least two memory pages (8 KB) and a file handle, so thousands of tiny ones cost far more than their contents. Prefer one packed buffer with offsets.
- `HR_CHK` with AddressSanitizer builds a checked app that stops on a stale view or a write to an outgrown slot.
- `tidy` returns recycled arrays with `hr_trim` and free heap pages with `mallopt` once a screen settles or the app goes to the background. `lang` keeps every translation in one buffer and `mob_emojis` keeps each emoji group in one buffer with end positions.

### Phone server

`ABIS` picks the processor types for `android/build.sh` (default `arm64-v8a x86_64`). Mirrored screens and full-height sheets both draw through `ui::edges`. `android/build.sh` builds `src/host_main.he` into `libhavenhost.so` with SQLite linked in. `HostService` starts it as a child process with the app's data folder, port 3000 and its own process ID to watch. The app reads `haven-host/status.json` for the address, invite code and member counts. `mob_host.he` holds the hosting controls and `qr.he` draws the invite code. `host_tunnel.he` opens a Cloudflare quick tunnel over HTTP/2 and passes its requests to the local port. `host_link.he` writes the status file and reconnects when the network changes.

`host_*` modules share `namespace host`, so every function name is unique across them:

| Module | Job |
|---|---|
| `host_main` | Starts up, opens the database and runs one loop: requests, timers, tunnel, downloads, pushes |
| `host_base`, `host_text` | SQL helpers, JSON output, tokens, time. Text cleaning, length limits and file links that match the original server |
| `host_io`, `host_on` | Socket.IO connections, rooms, pings every 25 seconds, event dispatch, sessions, idle sign-out and timers |
| `host_api`, `host_files` | HTTP routes: health, export, personas, keys for browser pushes. Uploads, downloads, pictures and sounds |
| `host_auth`, `host_door` | Register, log in, terms, two-factor. Invites, domain lists, appeals, blocked names |
| `host_perm`, `host_role`, `host_staff`, `host_mod`, `host_mark` | Who may do what, role menus, kicks, bans and warnings, AutoMod, message marks and tags. `host_mark` and `host_msg` also handle topic co-hosts and edit conflicts. |
| `host_chan`, `host_own`, `host_group`, `host_forum`, `host_plan` | Channels and direct messages, channel settings, group chats and their keys, forum topics, calendars and brackets |
| `host_msg`, `host_find`, `host_log`, `host_set` | Messages, threads, polls. Search, moving, scheduled sends, cleanup. Log channels. Server settings |
| `host_voice`, `host_music`, `host_user` | Calls and call signaling, shared music, profiles, encryption keys, devices |
| `host_push` | Pushes to browsers. Text is sealed per device (RFC 8291) and signed with the server's own `push-key`. Two worker threads send, 404 and 410 drop the device, private addresses are refused. `RELAY` is empty, so nothing leaves for Android or iPhone push services |
| `host_link`, `host_tunnel` | `status.json`, network changes, invite address, Cloudflare quick tunnel over HTTP/2 |

`mob_flat` turns Markdown into one plain line for notices. The server's pushes, the app's notices, Activity and the thread list all use it.

## 5. Private Data Persistence Layout

| Path | Format | Contents |
|---|---|---|
| `servers.json` | JSON Array | Saved servers: `url`, `name`, `icon` (auto-fetched via `/api/health`), AES-256-GCM encrypted `token` (`enc1:...`), `vols` |
| `door.txt` | Key-Value | Terms accepted, last and past addresses, stay logged in, automatic connect, tutorial progress, custom server names and icons |
| `face-*.ttf`, `face.txt` | TrueType, Text | Fixed weights cut from the system font and the version they came from |
| `vault.key` | Binary (`0600`, Android) | `AndroidKeyStore` AES-256-GCM wrapped 32-byte vault master key (iOS stores the master key directly in hardware Keychain) |
| `cert_pins.json` | JSON Object | Per-host SPKI SHA-256 TLS certificate pins (`TOFU`, enforced before any HTTP/Socket.IO data) |
| `friends.json` | Legacy JSON array | Retained locally. The client now reads the account's `friends` preference for each server and combines the IDs with live member status. |
| `easybots.json` | JSON Array | EasyBot Studio bots (`id`, `name`, `emoji`, `enabled`, `trigger`, `conditions`, `actions`), same format as Haven mobile 9.4.3. Older rules convert on load |
| `easybots-python` | Flag | Consent to download the Python runtime |
| `trusted_hosts.json` | JSON Array | LinkGuard trusted external domains |
| `quick_notes.json` | JSON Array | Offline Quick Notes scratchpad entries |
| `games.txt` | Key-Value | Saved games, best scores and utility settings under the key names of Haven mobile 9.4.3 (`g_sol_tab0`, `g_itd_tw`, …) |
| `servers.json` `keys` | Sealed text | Key backup unlock key per server, written only when the vault key exists. Bound to `<url>#keys` |
| `prefs-shared` | Key-Value | Look, behavior, reaction ranking, forum sort and notification settings, common to every server |
| `legacy-import` | Marker | Written once the 9.4.4 upgrade import has finished |
| `prefs-<base>-<uid>` | Key-Value | Settings of one account: key pins, mutes, nicknames, direct message order, followed threads, unfinished forum posts (`forum_draft.<code>`). Older installs also hold the `41` `mob.*` UI/accessibility/chat/privacy/security/OS preferences (salted PBKDF2 `mob.lock_pin`, `mob.cert_pin`) + `xlat.*` translation prefs |
| `e2e-*` | Encrypted Blob | Per-server X25519 + ML-KEM/ML-DSA private key material |
| `up-endpoint.txt` / `up-status.txt` | Plaintext | Zero-Google UnifiedPush registration endpoint & status |
| `certs/` | PEM | Bundled root CA certificates + optional custom server certificates |
| `fonts/` | OTF / TTF | Archivo, Atkinson Hyperlegible, DejaVuSans, DejaVuSansMono (upright and oblique) for code, and `haven_icons_{native,line,glyphs}.ttf` |
| `emoji-cache/` | Raw RGBA | On-demand OS-rendered `32×32` color emoji bitmaps |
| `haven-host/` | SQLite + files | Phone server: `haven.db`, `uploads/`, `key`, `tunnel.json`, `status.json` for the app and `on` while hosting is enabled |
