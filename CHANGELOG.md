# Changelog

## Unreleased

## 9.6.3

### Fixed

- Fixed Android microphone capture silently dying in private and voice calls when communication audio routing activates or switches between phone speaker, earpiece, wired headsets, and Bluetooth earbuds by recovering AAudio recording streams on disconnect instead of terminating the recording device.
- Configured Android voice calls to use the `VOICE_COMMUNICATION` AAudio input preset with universal 16-bit PCM capture and automatic native sample-rate fallback across phone microphones and Bluetooth headsets, while preserving connected earbuds on call join and resetting stale output device selections.
- Removed a duplicate `a=ssrc: msid:` SDP line in WebRTC offers and answers and added a capture-stall recovery check in `rtc`.

## 9.6.2

### Fixed

- Added swipe-down to close threads from the thread header or top of the thread list, with a grab handle and smooth drag-to-dismiss motion.
- Added live text-selection highlighting while using Android keyboard swipe-backspace gestures, with accurate deletion on release.
- Fixed Android password managers not triggering autofill on sign-in fields by hosting virtual username and password autofill views directly on the active input view.

## 9.6.1

### Fixed

- Cut background battery and CPU wake usage on Android by parking idle push-registered connections after 21 seconds, skipping background ping checks, backing off background token and loop timers, and pausing unfocused media, font, and accessibility polling while automatically unparking on foreground return or queued messages.
- Preserved scroll momentum after quick swipes (including Lite mode) and exposed both Android login fields for password-manager autofill.
- Fixed Android system edge-swipe gestures firing phantom taps when canceled (which opened forum threads and broke swipe-to-exit inside forums) and fixed right-swipes in forums and calendars to open the side menu cleanly.
- Reduced per-frame work across Vulkan and OpenGL ES rendering by caching Shippy HUD layout, trimming OpenGL ES vertex uploads per draw call, drawing active games and swipes directly to compatible Vulkan surfaces, and adopting Helium runtime and UI rendering optimizations.

## 9.6.0

### Fixed

- On Android, swipe or press Back twice from a channel to put Haven in the background in either layout. The second swipe works while the prompt is visible.
- Haven opens on phones with a very large emoji font, such as the Nothing Phone (3). It closed about a second after launch while loading the font.
- Shippy Container moves evenly on 90 and 120 Hz screens. The game now runs in fixed steps, and frames keep pace with the screen for the whole round.
- Drew is back as the player in Shippy Container.
- Shippy Container scores count again on Haven 4.32.1 and later, which check each round before saving its score. When a score cannot be saved, the game says so.

### Changed

- Category headings have one look everywhere: a fold arrow, the name, a count where it helps and a thin line. A folded category shows how many unread messages it hides, and sub-channels hang from their channel by a line.
- DMs are sorted into Unread, Online, Groups and Offline. If you made your own DM categories, those are used instead.
- The top of a DM shows that person's picture and status. It used to count everyone online on the server.
- Chats show a line with the date where a new day begins.
- Sharing from another app opens a "Post to" sheet with Channels and DMs on separate tabs. Channels you cannot post in are left out.
- Tags and Spoiler are buttons under the picture you are about to send, so the separate spoiler photo and spoiler video choices are gone.
- In the Focus layout the + menu, a message's menu and a channel's options are grouped under headings, settings that are on or off are switches, and Delete and Leave have their own place at the bottom.
- In the Focus layout tapping a channel's name opens its options directly, without a second menu.
- Support on the You page opens Support & about in Settings.

## 9.5.9

### Fixed

- Android keeps the cursor and draft in sync when a keyboard switches between composing text and sending individual keys. You can move the cursor with a spacebar swipe and scroll long drafts.
- Thread replies now offer @mentions. Suggestions match nicknames, display names and usernames, and retry a missing member list.
- Android recognizes clipboard images even when their links lack a file extension. Pasted images stay with the chat or thread where you pasted them.
- The side menu opens with a wider swipe. Parent channels line up with the rest of the list and sent messages animate again.
- Smoothed out Shippy gameplay and fixed playback issues with embedded videos.
- Android 11 and newer use software rendering for the host window after a native app crash. Galaxy XCover 5 uses it by default. Haven keeps its native renderer for the chat.
- Widgets and the server picker decode large icons at a smaller resolution to save memory.

## 9.5.8

### Fixed

- Haven rebuilds damaged cached fonts at startup and falls back to a working font when it cannot load a typeface.
- Android can open Haven with OpenGL ES when Vulkan initialization fails. If startup stops during graphics setup, the next launch tries OpenGL ES first.

## 9.5.7

### Improved

- Completed 100% translation coverage across all 2,562 interface strings in all 115 bundled language tables (112 selectable UI languages plus `es-419`, `fr-CA`, and `pt-BR` regional variants).
- Upgraded bundled AndroidX (`activity` 1.13.1, `fragment` 1.9.2), Firebase Cloud Messaging (26.0.3), and Google Mobile Ads (25.6.0) SDKs, and re-aligned Android version codes (`9.5.7` / `90507`).

## 9.5.5

### Fixed

- Built hardware and OS compatibility directly into the Helium runtime kernels: dynamic 16 KB/64 KB page-isolated array headers, `MAP_PRIVATE` and `MADV_DONTNEED` fallback when `memfd_create` is restricted, tiered `pthread` stack sizing on 64-bit and 32-bit ARM, thread-safe and CheckJNI-safe asset loading, per-thread collision-free atomic file writes (including long paths), FD-free `SYS_getrandom` entropy, variable-font table bounds guards, Vulkan swapchain usage/transform capability masking, SDL HID/sensor startup suppression, and startup error dialogs if window or screen creation fails.
- Fixed `@` mention autofill on Android by refreshing suggestions when member lists arrive, including recent channel speakers and DM peers immediately, completing hints on tap/Tab/Enter, and atomically syncing the Android IME composing buffer before restarting input.

### Faster

- Messages now flush straight to the network socket on the exact tap frame before saving the outbox to disk, and active wake windows watch server sockets so server echoes return immediately.
- Removed the 14 ms post-present sleep cap during touch, scrolling, flings, and animations, and requested the highest matching display refresh rate mode so 120 Hz phones scroll smoothly while still resting near zero idle CPU.

## 9.5.4

### Faster

- Pressing the Android system Back button or swiping Back now wakes the render loop directly through the native input queue instead of polling a temporary file, eliminating Back-navigation lag and making sheet and drawer dismissals immediate.

### Improved

- Completed 100% Simplified Chinese (`zh-CN`) and Traditional Chinese (`zh-TW`) coverage across all 2,562 interface strings.

## 9.5.3

### Faster

- Your active server connects right away on launch while your other servers connect one by one in the background, and custom emojis wait until you open that server.
- Recent channel messages are sealed on your phone when Haven goes to the background, so your channels show their latest messages right away on your next start.
- Scrolling through long chats fetches the next page well ahead of the edge and spreads off-screen text layout across frames so flicks stay smooth.
- Thread lists and forum unread checks pace themselves within the server's request limit so large servers never flood or drop requests.

### Fixed

- Automatic push delivery now stays on Google Firebase when an installed UnifiedPush app such as ntfy is restricted from running in the background by Android battery settings, automatically re-registering your Google push token.
- Graphics startup now keeps anisotropic texture filtering on phones that support it, safely turns off sampler anisotropy when falling back, and allows mobile Vulkan drivers without optional blend, cube-array, or sample-shading features.
- Android activity recreation now relaunches cleanly in a fresh process instead of exiting, and color emoji fonts without bitmap tables no longer re-read from disk on misses.

## 9.5.2

### Faster

- Channels you opened recently show their messages the moment you tap them, then update from the server.
- Messages stay on screen while Haven reconnects.
- The open channel is asked for before unread checks when Haven connects.
- Haven asks the server only about the most recent channels and forums at startup and in the All threads list, so big servers no longer hit the request limit. Older ones load when you open them.

### Fixed

- Haven no longer closes at launch on phones whose graphics chip lacks optional features such as clip distance and depth clamping.
- When a phone cannot run Haven at all, a message now gives the reason.

## 9.5.0

First public release of the Helium phone app. It replaces the Kotlin and Swift apps and matches Haven mobile 9.4.6.

### New

- Updating from an earlier version keeps your servers, logins, encryption keys, settings, mutes, nicknames, followed threads and activity on Android and iPhone. A muted server stays muted.
- Games draw only the game, pause idle redraws, follow the clock, and use less battery and memory. A quick flick counts within one frame, a side swipe during a game stays inside the game, and messages that arrive while a game is open stay unread until you return to chat.
- Shippy Container has a styled leaderboard, an in-game trophy button, and synced server high scores via the authenticated arcade link.
- Inline Giphy, Tenor, and direct GIF links render in chat, and animated WebP custom emotes play smoothly.
- Full DM and Group DM parity: Direct Messages drawer with Notes, + Group, and Friends search, group member management, and creator/admin controls.
- Cross-device E2EE verification now accepts own key history and pre-halved signatures with fast retry so messages from desktop and mobile verify reliably.
- Unread badges clear only once messages are on screen, deleted mentions leave the badge, and merged-channel history paging stays complete.
- Push notifications deduplicate and clear by message ID on Android and iPhone, and the Android keyboard opens with one tap after closing a dialog.
- Anonymous bug reports mask names, servers, and invite codes across 114 languages, and cards stay scrollable and off active calls.
- The first start after updating from the old app explains why Haven was rebuilt and shows the measured savings. You can read it again in Settings under What's New. It stays away if you turned release notes off.
- Report a Bug has its own row at the top of Settings. That page and Debug recording are translated into every app language.
- Hexsweeper has motion, sounds and short buzzes. It says how many flags a number still needs. A speaker button turns the sound off, and the buttons sit beside the board when the phone is sideways.
- Home servers with a plain name such as `http://homeserver:3000` connect over http.
- A public server that uses http keeps working after the update from the old app. Haven tells you that the connection is not private.
- Videos play from home servers that use http and from servers whose certificate you approved. A message appears when a video cannot open.
- In the Classic layout the channel drawer stays open behind a channel's menu.
- Large numbers in the stopwatch, calculator and games are drawn sharp.
- Long setting names wrap onto a second line. Headings capitalize accented, Greek and Cyrillic letters correctly.
- The bot studio, games list, connection check, demo server, dialogs and settings follow the app's language, with about 55,000 more translated phrases across 114 languages.
- On iPhone, Settings scrolls under the home bar.
- The app opens faster on Android. Fonts and certificates are unpacked once per install, and the logo stays up until the first screen is drawn.
- The iPhone launch screen is dark like the app.
- Light themes open on a light screen on Android 13 and later.
- A quiet screen on Android rests until you touch it or something arrives.
- The iPhone push report describes Apple delivery, and the profile color strip has smooth corners.
- A server without an icon of its own shows the one from its home page, lettering included.
- Theme and behavior settings apply to every server, and the sign-in page uses your theme.
- A new message on Android alerts once, also when it arrives over two routes or late. The alert goes away once you read the message on any device, and a server you signed out of stays quiet.
- One tap on the message box opens the Android keyboard after a card or dialog closes.
- An unfinished forum post is saved until you post it or cancel it.
- A forum topic can have co-hosts who edit it with you. Topics show who last edited them, and a co-host can step down at any time.
- If someone else edits a topic while you are editing, Haven shows both versions and keeps your text.
- Admins can sign people out after a set time away in Server Settings.
- Servers hosted on a phone support topic co-hosts, warn when two people edit the same topic, and can sign people out after a set time away.
- Voice messages: tap the microphone when the message box is empty, watch the level while you talk, then send or throw it away. They work in threads too. Audio plays inside the message with seeking and three speeds.
- Threads keep your place when a reply arrives and have an arrow back to the newest one.
- Files of up to 2 GB go to servers that allow them, and shared files can be as large.
- Photos of up to 268 megapixels open and are made smaller before they are sent.
- Pictures that could not load without a connection load by themselves once it is back.
- Warnings from moderators that you missed while you were away are shown when you return.
- Dialogs, sheets and drawers reach the top and bottom edges of the screen.
- The keyboard's Next key moves to the following box in every form, and closes the keyboard on the last one.
- Damaged or oversized pictures are refused safely. A bad JPEG or PNG in a message can no longer close the app.
- A forum topic that a moderator closed can be reopened only by a moderator. Servers hosted on a phone follow the same rule.
- Forum tags stay under the top bar while you scroll, and a closed topic's check mark matches the text color.
- With large text, your name, handle and status in the account box each have their own line of space.
- The last open channel appears first at launch, without a glimpse of another channel.
- On iPhone, the keyboard, date picker, alerts and status bar follow the app theme and accent color, and the line between days shows the full date.
- Guild page documents edited more than a week ago show the day they were edited.
- When the server refuses a new display name, Haven shows the reason and keeps the old name.
- Report a message from its menu. Moderators get a notice, a list to resolve or dismiss, and a jump to the message. Admins can write a community policy.
- Moderators who are not admins can open the moderation tools their role allows. Tools that need server-wide permission stay hidden from channel moderators.
- Encryption keys belong to the account they were made for. Signing in as someone else on the same server never uses them.
- Two-step sign-in keeps its window open, explains a wrong or expired code and takes backup codes.
- A message and its pictures are sent together or not at all. If the server refuses a picture, the whole message stays where you wrote it with the reason, and you can retry or delete it from any conversation.
- High scores load from servers that send them under the older name.
- Home-screen widgets show unread and mention counts for one server or all of them, plus a strip of your servers. They list channel names only, never message text or people's names. Placed widgets carry over from earlier versions. iPhone adds lock-screen widgets.
- On iPhone, swipe in from the left edge to go back. The emoji page has a Close button and closes with a pull down.
- TalkBack and VoiceOver read every screen, open menus with a long press and announce notices.
- Try Demo opens a sample server with no account.
- Host a Haven server from an Android phone and share it with friends.
- A hosted server sends browser notifications, sealed for each device, and honors mutes, mentions and Do Not Disturb.
- Personas work on a hosted server.
- Invite friends sits at the top of your own server in both layouts.
- Hosting, inviting and joining pages are translated into 11 languages. Invite and two-step sign-in codes scan correctly in right-to-left languages.
- Server switching opens through a hexagon gate.
- Reply with a GIF or a sticker in channels, direct messages and threads.
- Burn-after-read messages stay covered until you tap them, then count down and disappear.
- Self-destructing messages show the time they have left.
- Role menus: tap a role to take it or drop it, hold it to see who picked it.
- A warning appears when someone's encryption key changes, with a verification code to compare before you trust the new one. Verify in a direct message's options shows the code at any time.
- Group notices, missed calls and welcome lines appear in the conversation. Welcomes show the new member's picture.
- Group invites waiting for you open as soon as you sign in.
- Translations arrive while you read, newest messages first. They follow the app's language and their labels do too.
- Join, leave and welcome lines no longer offer Edit.
- The Members button opens a list of everyone on the server with search, filters for online, offline, new, banned and storage, and an Unban button for admins.
- When a channel is deleted or you are removed from it, Haven returns to the channel list. The next message can no longer land in a different channel.
- Kicks, bans, timeouts, expired channels and delivered scheduled messages each show a notice.
- Replies from bots that only you can see are marked, and silent messages carry a bell.
- Swiping a message can open its thread.
- Messages written without a connection wait in the conversation and send themselves in order once you are back. A message that fails says why, and a tap retries, deletes or copies it. A reply lost on the way never causes a double post.
- Messages that are still waiting are kept with their pictures when you close the app and go out once after the next start. They are stored sealed like your sign-in and removed when you sign out.
- A message that gets no answer no longer holds up your other channels, direct messages and threads.
- If the server may already have a message, Haven asks you to check before it goes out again, so nothing is posted twice.
- Messages waiting for an encrypted channel or a group send themselves after a restart, and every waiting message stays with its channel when the channel gets a new code.
- Waiting messages follow a server to its new address.
- A self-destructing message whose time ends before it could be sent is marked not sent. Retry starts its time over.
- The keyboard stays with the message box after you tap Send.
- Group conversations show the group's name, or its members when it has none.
- A server that cannot be reached says why, with a Retry button and a note when a VPN is on.
- Links show a preview card with the title, text and picture, for X, Bluesky, YouTube, web pages and images. YouTube plays inside the message. Pick small, medium or large from the card, or fold it away.
- Links in encrypted messages are never sent to your server to build a preview.
- Theme effects slow down in battery saver and when the phone runs hot.
- Calls warn you when someone's connection fails. The warning names the person, and a tap shows the likely cause and what an admin can change.
- Calls on mobile data use a public relay when the server has none of its own.
- A group message that cannot be encrypted says which key needs fixing and where to fix it.
- GIF search without a key explains itself, and staff can add the key right there.
- Official messages name the role behind them, and persona messages name the member.

### Rebuilt

- The message list matches the original line for line: the phone's own system font, spacing, dividers, grouping, role colored names, official posts, reply previews, reaction and thread chips, joined bubbles and avatar link lines.
- Highlighted staff posts keep their text readable in every theme.
- Select and copy text in messages and message boxes, with multi-line editing everywhere.
- Forums, polls, threads, GIF, sticker, status and support sheets.
- Calendar channels with a month grid, agenda, colored events, answers and live updates.
- Document, bracket and overview channels with their own pages. Brackets seed, shuffle and score round by round.
- Encryption Key Status with unlock by passphrase, sync and reset for encryption and group signing keys. A device that is missing part of its key asks for the passphrase.
- Moderation tools with their own pages: banned users and appeals, IP bans, invite links, audit log, blocked domains, AutoMod log and blocked names.
- Dates, weekdays and the first day of the week follow the chosen language.
- Channel tools with their own screens: members by role, merging with a preview, channel types with icons, a layout editor, slow mode, self-destruct timer and private channels. Group invites open as a prompt.
- EasyBot Studio: build bots from blocks with templates, conditions, page fetches and JavaScript or Python code. Bots from 9.4.3 load as they are.
- Bot cards with every part: buttons, menus, choices, sliders, switches, tables, progress bars, countdowns, pictures and forms. Clicks and answers in encrypted chats are sealed for the bot.
- Calls: video stage, fullscreen, ringing, silence choices, audio output and picture in picture.
- Member cards with banners, profile themes and role colors. Moderators get reasons, durations, history, notes, roles and devices.
- Banner color and profile theme editors with a color picker and avatar colors.
- Server Settings page, two-factor setup with a QR code, recovery codes, data export and account deletion.
- What's New popup after a server update, with a choice of which updates show it.
- Connect and Login pages with saved servers, address suggestions, terms, language choice, two-factor, forced password changes and guided tours.
- Log Out signs out of every server and keeps themes and settings.
- Report a Bug, Debug recording and Connection check pages. Reports and checks include the real network, installer and power settings of the phone.
- A certificate the phone cannot verify opens a prompt with its details. A server renewing its certificate keeps working.
- Notifications name their type: mention, reply, thread, direct message, channel or call. Each type has its own switch, a banner inside the app and a link to the exact message.
- Mute for a set time, update reminders and custom activity apps.
- Push delivery through Google or a self-hosted UnifiedPush app, with a setup guide and diagnostics. Payloads unlock on the phone and follow the same mute and mention rules as the open app.
- Reply to a message straight from the Android notification.
- Share text, photos, videos and files from other apps into any channel or direct message, up to 10 at a time.
- The Android app icon follows the theme, with all 51 icons.
- Message text: headings, nested lists, quotes, highlights, colors, math, spoilers, code with a Copy button and tables that slide sideways. Mentions open the member card. Channel names and links to a saved server open in the app.
- Links to other Haven servers. A saved server opens at the right channel or message. An unknown one is checked first and offered with Add server. Invite links join. Hold a server link for Open in Haven, Open in browser and Copy link.
- 112 languages and a mirrored layout for right-to-left ones.
- Picture tags: add them while sending, edit them later, tap one to search.
- Who reacted: hold a reaction to see the people behind it. Long reaction rows slide sideways.
- Official messages show who has seen them. Moderators can mark, move, protect or delete up to 200 messages at once.
- Every script and emoji, with skin tones and flags. Color emoji look the same in every label, menu and message.
- Games hub with 16 offline games that save where you left off, records per game, and a level of difficulty where it applies.
- Pool, Minigolf and the town open inside the app when the server has them.
- Utilities: calculator, stopwatch, timer that keeps running in the background and chimes when done, quick notes and a scribble pad.
- Theme effects, animated borders and role colors match 9.4.4.
- Settings matches 9.4.4 row for row: spacing, section headers, value colors and the Log Out button at the bottom.
- Rounded corners, circles and avatars stay smooth at every size.
- Server pictures in SVG format show their lettering.

### Lighter

- Fonts load one letter at a time, so memory holds the letters on screen instead of whole alphabets.
- Picture and font working copies are released as soon as they are used. Pictures off screen are released shortly after the app goes to the background.
- Short texts share memory instead of taking a full page each.
- The app rests between frames when nothing moves and stops the motion sensor when no effect needs it.
- The Android app takes less storage. Only the languages you use are read from a packed file.

### Fixed

- Haven stays open and quick on Android. Games and tools fit a short window and rest when nothing moves, and a web game or video that Android ends can be tapped again. Very large photos open with far less memory, long channels keep a steady size, and signing in no longer stops the screen. Files that are too large are refused with a message, and a moderator's warning opens in its own window.
- A reply or thread message with a photo sends even when the connection drops while you pick the photo. It waits, shows "Waiting to send" and goes out once Haven is back online.
- Photos upload in the background with a progress bar, and encrypting them no longer holds up the screen.
- Switching servers keeps the transition up until the channels and messages of the new server are ready.
- Unread badges and phone notifications are colored. Mentions are red, also for mentions that arrived while Haven was closed. The server list, the drawer and the Focus header show when another server has something new.
- The first channel of a server keeps its unread badge when Haven starts.
- Update reminders you put off before upgrading stay put off.
- Your name, handle and status stay readable at the largest text sizes.
- Dialogs grow or scroll at large text sizes and in landscape, so their buttons never cover the text. The field you type in stays in view above the keyboard.
- Pictures from friends appear in the conversation as they arrive. A fast swipe across one scrolls instead of opening it.
- Drawings from Scribblepad, exports and files save to Downloads on Android 10 and later.
- A web game stops working in the background when you leave Haven.
- Birch opens in its light 2D view every time. 3D is one tap away.
- Old messages you selected can still be copied or quoted after you jump back to the newest ones.
- EasyBot Studio opens from Settings.
- Leftover files from the earlier app are cleared after the upgrade.
- Role pickers no longer repeat their buttons as reactions.
- Changing your password keeps you signed in on that phone.
- The Android app icon waits for a call to end before it follows a new theme.
- Long lines of Chinese, Japanese and Korean text wrap inside settings pages.

### Protected

- Encrypted file saving, private photo viewing and sign-out of other devices.
- When a server uses an `http://` address, Haven warns you once that others on the network can read your messages. The warning is available in every app language.
