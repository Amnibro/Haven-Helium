# Android port by source file

Reference `v9.4.2-alpha-mobile` at `310fdc5eb0cb60ee4fdb60145a33e06f9a9e0e1b`. Compare against the source blob in each row before expanding the port. This inventory covers 299 files across the Android Kotlin sources, the layout XML directory and shared Kotlin. It excludes iOS, desktop, assets, other resources and build logic.

**Dropped** marks a feature left out on purpose. **Partial** means an identified behavior has a Helium implementation or check. **Open** means this review has no file-level verification yet. Existing behavior can already be present in either group. No row claims complete equivalence. To close a file, record the corresponding Gold source, test both implementations with the same role and data, exercise phone and expanded widths, check persistence and error paths, and add a regression for each difference.

[Device and test notes](PARITY_AUDIT.md) · [Menu regression source](src/t_menus.gold)

## Protocol candidates

A scan of direct Kotlin socket calls found 224 distinct literal event names. 11 have no corresponding literal in the mobile production Gold files scanned. A different transport, generated string or server revision can account for this. String matches cannot establish working support.

| Source | Check against the server before porting |
| --- | --- |
| `SocketEventRouter.kt` | `connect_error`, `untrusted-server` |
| `BirchView.kt` | `set-game-activity` |
| `ArcadeView.kt` | `set-game-activity` |
| `SocketManager.kt` | `set-custom-activity`, `clear-custom-activity`, `delete-sub-channel`, `set-avatar`, `push-subscribe`, `push-unsubscribe`, `submit-high-score` |

## Android Kotlin

Under `Haven-Mobile/src/main/java/com/havenapp/mobile/`

| File | Original blob | Status | Comparison evidence and remaining work |
| --- | --- | --- | --- |
| `A11y.kt` | `9547a7af8c38` | Partial | `mob_access`, `mob_look`, `t_access` · device settings, scale rules, line spacing, link display, reduced motion, contrast and text raster budget. Large sizes outside the checked screens still need review. |
| `adapter/AudioCard.kt` | `3130a5006083` | Partial | `mob_tape`, `sound_card` in `mob_main`, `t_tape` · play, seek, three speeds, park on background. Real playback on a device untested. |
| `main/VoiceMessageController.kt` | `8a39b152d973` | Partial | `mob_tape`, `tape_bar` in `mob_main`, `Tune` in `android/bridge/android` · record, level, cancel and send. Microphone on a device untested. |
| `rules/KeyOwner.kt` | `5748aa01d3b5` | Done | `kslot`, `kadopt` in `core`, `keys` in `mob_legacy`, `t_legacy` |
| `rules/TwoStepCode.kt` | `5d51b9f6753c` | Done | `code_of`, `code_ready` in `mob_door`, `front_dialog` |
| `rules/VoiceNotes.kt` | `a3d6dfe8b7c7` | Done | `mob_tape`, `t_tape` |
| `rules/WidgetBoard.kt` | `8b772c368034` | Done | `mob_widget`, `t_widget` with the shared cases |
| `AccessibilityActivity.kt` | `053475ab04b8` | Partial | `access_page` · full-height page, preview, sizing sliders, radio choices, font licenses and reset. Compared API 35 at default and tested max text size, saved choices, readable font and reset. |
| `AppLock.kt` | `2ef5bf344a8d` | Partial | `mob_lock` · credential-gated enrollment and removal, app-wide timeout, picker grace and private Recent Apps. Checked API 35 including direct overview. Older Android needs checks. |
| `AppLockActivity.kt` | `6f5d92bf8f2b` | Partial | `android/bridge/android`, `mob_extra` · secure system credential prompt, cancel, retry and closed gate. Fingerprint hardware and older API fallback untested. |
| `AvatarShaper.kt` | `3848e0f7325a` | Partial | `mob_images`, `mob_main`, `t_images` · per-person shapes, photo crop, alpha edges and fallback geometry |
| `BotScriptEngine.kt` | `ab6c1f04b555` | Done | `src/mob_easybot.gold`, `android/bridge/android.gold` |
| `BugReport.kt` | `f87efac8bbf6` | Partial | `mob_report`, `t_report` · phone facts need a device check |
| `ChannelMuteStore.kt` | `d430d8363f01` | Partial | `core`, `mob_actions` and `t_menus` cover channel defaults, timed mute, personal levels and server mute with DM exemption. Background push needs comparison. |
| `ChannelPrefsSync.kt` | `8aa500bdf67b` | Partial | `core` · explicit member choices from all and muted arrays, union on reconnect and updates per channel. Test changes on another signed-in client separately. |
| `ClipboardImages.kt` | `39ad02dd3871` | Partial | Android bridge accepts image MIME or an image suffix before a query, deduplicates URIs and restores missing image extensions. Keyboard and long-press paste used the disposable emulator clipboard. |
| `ConnectActivity.kt` | `8bf1aa08cc04` | Done | `draw_connect`, `draw_chips`, `front_dialog`, `mob_door` |
| `DataControls.kt` | `bbce03c75a6c` | Partial | `mob_data`, `core`, `mob_profile` · permissions, age, blocked senders and account events. Verify export to Downloads separately |
| `DataListActivity.kt` | `b1d44c8f9486` | Partial | `mob_data` and `mob_main` · session and blocked lists, refresh and sign-out confirmation. No real session revocation or unblock performed |
| `DebugRecordingActivity.kt` | `6a5c1bb7240a` | Partial | `record_page`, `mob_log`, `t_log` · phone facts need a device check |
| `DebugReport.kt` | `5f62b2cba95b` | Partial | `mob_report`, `mob_log` · phone facts need a device check |
| `DmPinList.kt` | `081be0e52b08` | Partial | `mob_actions` reads account sort, pins and manual order. Local categories and folded state are scoped by server and user. |
| `E2EKeyStatusDialog.kt` | `70b122e7db9c` | Done | `core` `key_*`, `key_dialog`, `t_keys` · every state, unlock, sync, reset and password change against a test server |
| `EasyBot.kt` | `fd236562269e` | Done | `src/mob_easybot.gold` |
| `EasyBotActivity.kt` | `714ba01fa75e` | Done | `src/mob_easybot.gold`, `src/mob_main.gold` |
| `EdgePreview.kt` | `770af982323c` | Open | — |
| `EmojiData.kt` | `d66f0aec00ec` | Partial | `mob_emojidata`, `mob_emojis` · categories and shortcode lookup. |
| `EmojiFavorites.kt` | `0b28a033b1f3` | Partial | `core.star`, `t_compose` · remote adoption, clear, offline refusal and ARM64 long press. |
| `ForumPostDrafts.kt` | `e70b76398422` | Partial | `mob_forum`, `t_forum` |
| `FriendsActivity.kt` | `affc20ecc904` | Partial | `mob_main.friends_page` · open from You or DMs, profile, chat, removal with confirmation |
| `FriendsManager.kt` | `6dd90b2f7d0d` | Partial | `mob_friends`, `core`, `t_friends` · account-scoped roster and cached labels, request permitted server members |
| `GamesActivity.kt` | `15473b7cfe0b` | Partial | `mob_games`, `t_games` |
| `GuildPageActivity.kt` | `f8d8a85b086f` | Done | `mob_guild`, `guild_page` in `mob_main` |
| `HavenActivity.kt` | `6189e541c831` | Open | — |
| `HavenApplication.kt` | `aad17fee1af8` | Open | — |
| `HavenGlideModule.kt` | `9d82ed623c17` | Open | — |
| `IconSwitcher.kt` | `ae2ff3476cb5` | Partial | `android/bridge` `icons` and `mob_main.worn` · icon follows the theme when the app closes. Needs a device check. |
| `ImageViewerActivity.kt` | `2abfd1a73408` | Partial | `mob_viewer`, `mob_images`, `mob_main` and the Android provider implement zoom, pan, gallery navigation, protected media and original-byte export. Compared the same 3 photos on the emulator. Verify physical pinch and older file formats. |
| `LinkGuard.kt` | `8dc744dcdc13` | Partial | `mob_links`, `t_links` |
| `LoginActivity.kt` | `e1a0954a44c4` | Partial | `draw_login`, `front_info`, `t_door` · human check needs a device check |
| `MainActivity.kt` | `98c225510161` | Partial | `mob_main` · navigation, touch routing, modal input and back behavior. Activity lifecycle remains open |
| `MyFirebaseMessagingService.kt` | `c7d65f265eb5` | Partial | `mob_push`, `t_push`, `mob_notice`, `t_notice`, `android/bridge/android` |
| `NetCheck.kt` | `4dc1813bf393` | Partial | `mob_check`, `t_check` · phone facts need a device check |
| `NetworkDiagnosticsActivity.kt` | `db3aef3adf17` | Partial | `check_page`, `mob_check` · phone facts need a device check |
| `NicknameStore.kt` | `958fb1607682` | Partial | `mob_profile` · set, clear, account isolation and forty grapheme limit |
| `NotificationPoster.kt` | `865fdc67f302` | Partial | `mob_notice` and bridge `Notices`, `NoticeReply` · types, inline reply, mark read. Needs a device check. |
| `PostActivityInterstitial.kt` | `fa35f647e4da` | Dropped | Removed on purpose. The Helium app has no ads. |
| `ProfileLinksUi.kt` | `26a43a39d38e` | Partial | `mob_profile`, `t_profile` |
| `ProfileLooksUi.kt` | `0426eedab3cf` | Partial | `mob_settings` · name color role list, automatic choice, errors. No live profile change. Banner and links dialogs remain open |
| `QuickReactions.kt` | `33db899f75ba` | Partial | `mob_actions` · usage rank, manual picks, reset and custom emoji. Favorite precedence and editor interactions still differ |
| `ReplyReceiver.kt` | `98563b415c0e` | Partial | `mob_push`, `t_push`, `android/bridge/android` |
| `ReportBugActivity.kt` | `cbff902fee6c` | Partial | `report_page`, `mob_report`, `mob_veil`, `t_veil` · phone facts need a device check |
| `ReportClient.kt` | `9c9645d96648` | Partial | `mob_report`, `t_report` · phone facts need a device check |
| `ReportEnvelope.kt` | `14e8778da7c2` | Partial | `mob_report`, `t_report` · phone facts need a device check |
| `SearchActivity.kt` | `bbe4d7592feb` | Partial | `lookup_page`, `core.search_response` · scopes, chips, sorting, paging, retry, jump and private search. Video stills and rich cards need review |
| `SearchCache.kt` | `d53d25143324` | Partial | `core.search` and `lookup_source` · device-local DM filtering, recent authors and channel roster. Opening a new private search reads the currently loaded messages |
| `ServerLinks.kt` | `0b2c78ea1c4f` | Done | `mob_hop`, `mob_main` `hop_*` |
| `ServerRegistry.kt` | `29328cf2e033` | Partial | `mob_servers`, `t_servers`, `core` |
| `ServerSettingsActivity.kt` | `9a51b24d1172` | Partial | `mob_board`, `mob_ask`, `board_page` · every row, slider, cleanup, server code, GIF key and admin transfer. Channel types are still open |
| `SettingsActivity.kt` | `e17c07bf4449` | Partial | `mob_settings`, `mob_look`, `prefs` · pickers, jumping between sections and saving preferences. Some destinations still use older forms |
| `ShareActivity.kt` | `6a4bfe4c5dfe` | Partial | `mob_inbox`, `mob_main.inbox_dialog` and bridge `ShareReader` · `t_inbox`. Needs a device check. |
| `ShippyContainerView.kt` | `da61050f5de9` | Partial | `mob_shippy` |
| `SkipAnims.kt` | `fddfe1746763` | Open | — |
| `SplashActivity.kt` | `e3ba5b32c87d` | Open | — |
| `SvgGlideSupport.kt` | `acfa659ba773` | Open | — |
| `TagSearch.kt` | `6012d9a4bd67` | Partial | `mob_search` · filter tokens, scope and response tracking. Tag editor, tag chips and tag links in `mob_chan` and `mob_main` |
| `ThemeManager.kt` | `52e4ba33b4a8` | Partial | `mob_look` · Haven palette compared in chat and picker, icon defaults in t_menus. Other effects need checks. |
| `ThreadIndex.kt` | `f32533d3baf5` | Partial | `core`, `mob_threads` · per-account seen counts and followed threads, 120-row channel limit, no offline transcript cache |
| `TimeFormat.kt` | `b326e4980053` | Open | — |
| `TrustPrompt.kt` | `0cd161e55a6e` | Partial | `mob_trust`, `trust_dialog`, `t_trust` · Wi-Fi sign-in needs a device check |
| `VideoViewerActivity.kt` | `117bfe626077` | Partial | `mob_play`, `t_play`, `mob_viewer` |
| `VoiceKeepAliveService.kt` | `0f058cd9e9f9` | Partial | `android/bridge/android` |
| `adapter/BotPartsUi.kt` | `1a6c61b19c2d` | Partial | `bot_parts`, `pick_dialog`, `form_dialog` · every widget, button state, menu and form exercised against a local bot in the preview. No run on a phone engine yet |
| `adapter/ChannelAdapter.kt` | `18f9f05a3708` | Partial | `mob_actions`, `mob_main` and `t_move` · grouped tree, pin and mention badges, sorting, mute control and visual selection. Verify voice rows separately. |
| `adapter/ForumAdapter.kt` | `1e345f3be7e2` | Partial | `mob_forum`, `t_forum` |
| `adapter/FriendAdapter.kt` | `4b90f39edb7d` | Partial | `mob_friends`, `mob_main` · resolved offline names, status, dimming, actions, live badge |
| `adapter/MemberAdapter.kt` | `08772c30ec2a` | Open | — |
| `adapter/MessageAdapter.kt` | `47cf5f55e7e5` | Partial | `mob_main`, `mob_images`, `md` cover inline media, relative time and GIF playback. Bounded worker loads and scales photos independently of touch. Check role decorations, grouping and live edits. |
| `adapter/OfficialBand.kt` | `d3838aaab030` | Open | — |
| `games/ArcadeView.kt` | `77583d6d4c67` | Open | — |
| `games/BejeweledView.kt` | `aeed0004a723` | Partial | `mob_gems` |
| `games/BirchView.kt` | `fd9bd5fb4ced` | Partial | `mob_hop` |
| `games/CheckersView.kt` | `6eea705e9fc5` | Partial | `mob_checkers` |
| `games/ChessEngine.kt` | `27476e671f47` | Partial | `mob_chess` |
| `games/ChessView.kt` | `8c21335ccb48` | Partial | `mob_chess` |
| `games/ColorBlastView.kt` | `c04ce4a6f727` | Partial | `mob_blast` |
| `games/ConnectFourView.kt` | `c58ab4942af5` | Partial | `mob_four` |
| `games/Game2048View.kt` | `ef29d5938fa4` | Partial | `mob_twenty` |
| `games/GameHost.kt` | `473b986dfc93` | Partial | `mob_games`, `t_games` |
| `games/GameRegistry.kt` | `bd152d8beb76` | Partial | `mob_games`, `t_games` |
| `games/GameResult.kt` | `50dbb2dd4eda` | Open | — |
| `games/GeometricTdView.kt` | `bd5216576456` | Partial | `mob_geo` |
| `games/HexsweeperView.kt` | `b52fe3046c42` | Partial | `mob_hexes` |
| `games/IdleTdView.kt` | `0587e9e02807` | Partial | `mob_idle` |
| `games/MinesweeperView.kt` | `34b59fabae5c` | Partial | `mob_mines` |
| `games/SnakeView.kt` | `94065f58105f` | Partial | `mob_snake` |
| `games/SolitaireView.kt` | `539ee43b45f5` | Partial | `mob_sol` |
| `games/SudokuView.kt` | `9ab92e165fad` | Partial | `mob_sudoku` |
| `games/TdFx.kt` | `b3842b15d6b0` | Open | — |
| `games/TetrisView.kt` | `4d1cc6aca8c8` | Partial | `mob_tetris` |
| `main/ActivityInbox.kt` | `64fa386777eb` | Partial | `mob_activity` and `t_activity` cover live entries, grouping, filters, read markers and bounded account storage. Text stays in memory. |
| `main/ActivitySync.kt` | `82a3cceb9c0a` | Partial | `mob_activity` backfills earlier mentions, followed discussions and unread channels with separate request IDs. AVD verified two matching fixture mentions. |
| `main/AdsController.kt` | `b549e4f7d270` | Dropped | Removed on purpose. The Helium app has no ads. |
| `main/AmniUi.kt` | `d3229362bffa` | Partial | `mob_main` · grouped You tiles and Focus sheets. Typography and spacing still differ |
| `main/AmniviewController.kt` | `c9958cf07cd1` | Partial | `mob_main`, `mob_settings`, `mob_share` and `mob_activity` cover Focus rail, header, tabs, channel sheet, attachment tray, server picker, DMs, Activity and You destinations. Multi-pane thread placement and gesture details remain. |
| `main/AppUpdateController.kt` | `a8a1c4b16646` | Open | — |
| `main/CalendarController.kt` | `8b1f674c373e` | Done | `mob_cal`, `cal_page`, `cal_sheet`, `cal_dialog` in `mob_main` |
| `main/CallRingController.kt` | `d4fb495c08bd` | Open | — |
| `main/ChannelActions.kt` | `3f0886081f6b` | Done | `mob_actions`, `mob_chan`, `mob_group`, `channel_menu` and `chan_dialog` · menu order and permissions, every dialog, notification pickers, merge, members, group invites. |
| `main/ChannelManager.kt` | `9bf5cd49bde3` | Done | `mob_chan` layout rows · tested in `t_chan` |
| `main/ChannelPick.kt` | `8b4840b8cc03` | Partial | `mob_actions` and `mob_main` · long press, multi-row selection, highlighted rows, ticks and dismissal. Verify TalkBack separately. |
| `main/ChannelTypeUi.kt` | `e1681e397676` | Done | `mob_chan` types, editor and picker; icon in `draw_chan_row` |
| `main/ChatHost.kt` | `47fd3b863011` | Open | — |
| `main/ComposerTransforms.kt` | `ac5c7c836dee` | Partial | `mob_actions` · quote with existing draft, t_menus. Check rich text and attachment combinations |
| `main/DmReceipts.kt` | `b9e06f3fe979` | Partial | `core`, `mob_look` · separate channel receipt opt-in and DM receipt settings. Server receipt refresh still needs peer verification |
| `main/DrawerFit.kt` | `2f565d6f4b73` | Open | — |
| `main/E2eDmController.kt` | `a715d8033774` | Open | — |
| `main/FcmController.kt` | `806fcdd3462e` | Open | — |
| `main/FocusBar.kt` | `764fda28b0ef` | Partial | `mob_main` and `mob_settings` · editing, order and pinned tabs |
| `main/FocusCards.kt` | `59f16bbf0955` | Open | — |
| `main/ForumController.kt` | `fb603354eba4` | Partial | `mob_forum`, `t_forum` |
| `main/ForumSelection.kt` | `c2ca5df4e88e` | Partial | `mob_move` · bulk move and deletion with permission checks and acknowledgments. Forum UI still needs separate verification. |
| `main/MembersSheet.kt` | `5c0fdb83accf` | Open | — |
| `main/MentionAutocomplete.kt` | `bd179baa19d2` | Partial | `mob_match.people` and `draw_autocomplete` · include offline channel members. Tested a fixture member with different login and display names. Other fields and accessibility need review |
| `main/MentionMatcher.kt` | `dd466fe5e686` | Partial | `mob_match`, `t_compose` · caret boundaries, roles, commands, channels and custom emoji. Full roster needs checking. |
| `main/MentionsButton.kt` | `f3d7f1abc9a5` | Partial | `core.unseen_init`, `draw_left_drawer` · restored badges and all-channel mentions query. Pulse and screen reader output need comparison |
| `main/MessageActions.kt` | `d72edfe077ae` | Partial | `mob_actions` and `mob_main` · Original and Focus long press, ownership, selection, copy, reply, quote and delete confirmation. No delete sent |
| `main/MessageWindow.kt` | `54e36ae4d1e7` | Open | — |
| `main/ModerationController.kt` | `2abf23811299` | Partial | `mob_mod`, `t_mod`, `mob_patrol`, `t_patrol` |
| `main/MovePicker.kt` | `cb6c27407d6b` | Partial | `mob_move` and `mob_main` · nested destinations, disabled current channel, filtering, fold state and recent roots. |
| `main/OutboxController.kt` | `be399221d3e3` | Partial | `mob_outbox`, `t_outbox` |
| `main/PollVotes.kt` | `a6ba3543f5e0` | Open | — |
| `main/PromptQueue.kt` | `1ab526e41365` | Open | — |
| `main/ReactorsSheet.kt` | `884600ccb134` | Done | `reactors_sheet`, `reaction_bar` in `mob_main` |
| `main/ReconnectPolicy.kt` | `fab0642b5596` | Partial | `core.connection_end`, `check_delivery`, `t_delivery` · terminal auth checks and bounded list retries. Transport retry cycles differ |
| `main/RoleInk.kt` | `925eb9613dc4` | Partial | `mob_ink` |
| `main/SearchMedia.kt` | `fc7cbbd8da2d` | Partial | `mob_search`, `t_search` |
| `main/ServerStripController.kt` | `a41c0b8a8ac5` | Partial | `mob_main` implements inline badges on classic long press, the Focus sheet, removal, movement and mute preferences queued for reconnect. Tested classic on the narrow emulator and Focus on the wide emulator. |
| `main/SocketEventRouter.kt` | `e2756801623b` | Partial | `core.on_event`, `t_delivery`, `t_compose` · read state, sign-out, errors, favorites and thread event handling. |
| `main/SwipeReply.kt` | `dfba1532c5fe` | Partial | `mob_main` · separate velocity and hold clocks. Test gesture conflicts on a physical device |
| `main/ThemeApplier.kt` | `df1f25b93419` | Partial | `mob_look` · gallery colors and effects controls. Check other screens on each theme |
| `main/ThreadHub.kt` | `9e8de4a2910d` | Partial | `core` · channel queue, read and update events, filters and counts. Verify server-wide inbox notifications separately |
| `main/UiHost.kt` | `218f6fef89d9` | Open | — |
| `main/UploadController.kt` | `9b58d024989a` | Partial | `mob_main`, `android/bridge/android`, `core`, `t_share`, `t_location` · camera, multi-file, document selection, spoiler and destination staging, location cleanup and preflight. Check E2E transcoding, tags and keyboard content. |
| `main/VoiceVideoController.kt` | `96cbc07358b0` | Open | — |
| `main/WhatsNewUi.kt` | `f036637d74cb` | Done | `mob_news`, `news_dialog` |
| `model/Models.kt` | `038e0e22dd00` | Open | — |
| `network/AuthStore.kt` | `2e3f631b900b` | Open | — |
| `network/AuthedMedia.kt` | `2a789b5c2f47` | Open | — |
| `network/AutoTranslate.kt` | `bef025fdf3ba` | Partial | `mob_xlat` |
| `network/DemoManager.kt` | `c36a3485d438` | Done | `mob_demo`, `demo_start` |
| `network/E2EManager.kt` | `044907569928` | Open | — |
| `network/EmbedResolver.kt` | `944f4ede2186` | Partial | `mob_embed`, `t_embed` |
| `network/GroupCrypto.kt` | `64af2fc11540` | Open | — |
| `network/GroupManager.kt` | `af06510919e0` | Partial | `mob_group` |
| `network/HavenApi.kt` | `402a80fd2a31` | Open | — |
| `network/KeyPins.kt` | `03644e0defdc` | Partial | `mob_trust`, `t_trust` |
| `network/MediaPrivacy.kt` | `14aaf8c137cc` | Partial | `mob_location`, `core`, `t_location` · scrub the upload copy before encryption, retain orientation, reject malformed chunks. Verify Android content providers and extended metadata. |
| `network/NetWatch.kt` | `b6c72459a291` | Partial | `trust_tick`, `mob_check` · phone facts need a device check |
| `network/Outbox.kt` | `2c77e400a3cf` | Partial | `mob_outbox`, `t_outbox` |
| `network/ServerOrigin.kt` | `6c457afd095b` | Open | — |
| `network/ServerSyncManager.kt` | `8898ac9eab7e` | Partial | `serversync` runs GET, worker decrypt and PUT after password sign-in. Isolated test verifies merge, wrong key preservation and switch cancellation. Signed-in destinations stay local when remotely removed. |
| `network/ServerTrust.kt` | `74634ea97ef3` | Partial | `mob_trust`, `t_trust` · iOS needs a device check |
| `network/SocketEventBus.kt` | `96d1482f9e2b` | Open | — |
| `network/SocketManager.kt` | `1e16cb9e7db5` | Partial | `core`, `delivery`, `mob_group` and `mob_settings` · channel watch, member lists, name color, reply push state, account events and active thread recovery. See protocol candidates above |
| `network/SslHelper.kt` | `94d42384e205` | Open | — |
| `network/UploadHandle.kt` | `80f8c8e8bea1` | Open | — |
| `network/VoiceManager.kt` | `f52fc9644288` | Open | — |
| `network/WebViewVoiceManager.kt` | `e0ce679b0473` | Open | — |
| `push/PushTransport.kt` | `a05cabc33546` | Partial | `mob_push`, `t_push` |
| `push/UnifiedPushReceiver.kt` | `3b91afe11c73` | Partial | `mob_push`, `t_push`, `android/bridge/android` |
| `push/UpSetupGuide.kt` | `5cfe99c8c6ab` | Partial | `mob_push`, `t_push` |
| `push/WebPushCrypto.kt` | `db4ea57dee16` | Partial | `mob_push`, `t_push` |
| `ui/AdminTools.kt` | `3a4aa6488e7b` | Done | `mob_patrol`, `patrol_page` in `mob_main`, `t_patrol` |
| `ui/AvatarLink.kt` | `f8f9245503a9` | Open | — |
| `ui/ChannelSheet.kt` | `e736a129cdcb` | Partial | `channel_form`, `core.channel_submit` · name, invitation code, encryption check and both actions. Payload and key availability tested with in-memory transport |
| `ui/ChatEditText.kt` | `485117ee5aa4` | Partial | The Helium input connection advertises image content in chat. The emulator keyboard committed a PNG alongside typed text. The destination serial blocks delayed results after navigation. Check alternate keyboards and multiline expansion. |
| `ui/ColorPickerView.kt` | `b36c41db8f90` | Partial | `mob_hue`, `t_hue` |
| `ui/DialogTheme.kt` | `016551d59253` | Open | — |
| `ui/EffectsView.kt` | `d2adfbae6585` | Partial | `mob_fx` |
| `ui/EmojiSheet.kt` | `9d50c5c3a5d8` | Partial | `mob_main`, `mob_emojis`, `t_compose` · favorites, phone search and expanded panel width. Check custom emoji and large fonts. |
| `ui/GifSheet.kt` | `a45809df8271` | Partial | `mob_compose`, `t_compose` |
| `ui/GlassPanels.kt` | `4237ec21acef` | Open | — |
| `ui/HavenSheet.kt` | `8ac5fd13d175` | Open | — |
| `ui/Icons.kt` | `f0cafbc6f1c9` | Partial | `mob_main` and `mob_icons` · Original message prefix and drawer choices. Check remaining mixed packs |
| `ui/InAppBanner.kt` | `072e1605573c` | Partial | `mob_notice`, `t_notice` |
| `ui/LanguageHelper.kt` | `433f384a51c4` | Open | — |
| `ui/MemberSessions.kt` | `a3fac41cb6b5` | Open | — |
| `ui/MessageItemAnimator.kt` | `f4dfffc2dd5f` | Open | — |
| `ui/PinnedSheet.kt` | `2025f7bd47f7` | Partial | `pin_sheet`, `pin_popup` · cached pins, formatted list, preview, unpin permission, copy and jump |
| `ui/ServerSwitchAnimationView.kt` | `502b91ace808` | Open | — |
| `ui/SettingsPage.kt` | `147853749e28` | Partial | `mob_settings` |
| `ui/SheetFit.kt` | `d068d8445334` | Open | — |
| `ui/StickerSheet.kt` | `63eb025fff23` | Partial | `mob_compose`, `t_compose` |
| `ui/TableBlock.kt` | `3ea2827d5ade` | Done | `mob_main` `draw_grid` |
| `ui/TagUi.kt` | `ae0a24845741` | Partial | `lookup_picker` · filter dialogs, asynchronous suggestions, empty result and retry. Tag editor in `mob_chan` |
| `ui/TermsGate.kt` | `629bcf487581` | Done | `gate_draw`, `mob_door` |
| `ui/ThemeGallery.kt` | `912283da9a50` | Partial | `mob_settings` and `mob_main` · 51 keys, seven sections and filters. Gallery and Christmas preview exercised |
| `ui/ThreadListSheet.kt` | `7928ba6fd30f` | Partial | `thread_index` · this channel, all channels, unread, following, read action and navigation |
| `ui/ThreadSheet.kt` | `37c139678e16` | Partial | `mob_main`, `mob_share` · thread root, Context jump, reply preview, GIF, sticker, photo, camera, file and emoji. Android loopback checks covered draft retention after disconnect |
| `ui/TutorialOverlay.kt` | `6aa15cd1329c` | Done | `tour_draw`, `front_tick` |
| `ui/UserProfileSheet.kt` | `099bd5ce4b89` | Partial | `member_card`, `card_roles`, `warden_dialog`, `mob_mod`, `mob_profile` · 9.4.3 layout, themed card, photo viewing, permission-gated tools, reason and duration forms, history, notes, roles and devices. Verified against a test server in the preview |
| `utilities/CalculatorView.kt` | `8af25cbb0bd9` | Partial | `mob_utils`, `t_utils` |
| `utilities/QuickNoteView.kt` | `4a18c5465158` | Partial | `mob_utils`, `t_utils` |
| `utilities/ScribblepadView.kt` | `99fe36803e8b` | Partial | `mob_utils`, `t_utils` |
| `utilities/StopwatchTimerView.kt` | `404f04372293` | Partial | `mob_utils`, `t_utils` |
| `widget/HavenWidgetConfigActivity.kt` | `8c25a4378b6c` | Partial | `choices` in `mob_widget`, `HavenWidgetConfigActivity` in the bridge. Chooser untested on a device |
| `widget/HavenWidgetProvider.kt` | `9983dc4c5ae8` | Partial | `card`, `view` in `mob_widget`, `t_widget`. Placement untested on a device |
| `widget/ServerWidget.kt` | `235ca1b98513` | Partial | `strip` in `mob_widget`, `t_widget`. Placement untested on a device |
| `widget/WidgetStore.kt` | `6c3f09d612d8` | Done | `store`, `publish`, `arrived`, `wipe` in `mob_widget`, `t_widget` |

## Layout XML

Under `Haven-Mobile/src/main/res/layout/`

| File | Original blob | Status | Comparison evidence and remaining work |
| --- | --- | --- | --- |
| `activity_connect.xml` | `3d52d4bb2b73` | Partial | `mob_door`, `t_door` |
| `activity_friends.xml` | `5f8b1ec683b7` | Partial | `friends_page` · count, headers, scroll, empty state, back |
| `activity_games.xml` | `1aa4388dd9a8` | Partial | `mob_games`, `t_games` |
| `activity_image_viewer.xml` | `e22f3834ba71` | Partial | `photo_bar` and `photo_view` match the fitted black canvas, top actions and count on two emulator sizes. Compared toolbar and swipe against the reference. |
| `activity_login.xml` | `86f8f43aab9a` | Partial | `mob_door`, `t_door` |
| `activity_main.xml` | `e6f3a84a0a00` | Partial | `mob_main` · drawer footer, settings, Focus tiles, groups, official button and reply preview. Other panes need visual checks. |
| `activity_search.xml` | `b16499fd3f49` | Partial | `lookup_page` · ARM64 phone and unfolded views, IME, scope button, filter and sort bar. Text measurements differ |
| `activity_settings.xml` | `136194ac0ee1` | Partial | `mob_settings` and `mob_main` · 74 row IDs and order checked by t_menus, narrow and wide views checked |
| `activity_splash.xml` | `762c27f2e0f5` | Open | — |
| `activity_video_viewer.xml` | `0d487375fe79` | Open | — |
| `dialog_ad_consent.xml` | `a277c92969a8` | Dropped | Removed on purpose. The Helium app has no ads. |
| `item_category_header.xml` | `bfbee17f3692` | Open | — |
| `item_channel.xml` | `d50aa6cf83c1` | Partial | `draw_chan_row` · regular-density height, indentation, indicator, speaker, unread count and DM lock. |
| `item_friend.xml` | `d54fb3a6b180` | Partial | `friends_page` · nickname, avatar and status, message and remove actions |
| `item_inline_player.xml` | `da4b49763c66` | Open | — |
| `item_member.xml` | `e8785652f90f` | Open | — |
| `item_message.xml` | `6f20d388fc32` | Partial | `mob_main` · compared GIF widths and heights on phone and expanded screens. Check rich and grouped cards. |
| `item_pinned.xml` | `44970fc0ee99` | Partial | `thread_row` · author, date, rich text and unpin control |
| `item_search_result.xml` | `34553030ada9` | Partial | `lookup_row` · sender, timestamp, channel, content and jump. Media and mention styling differ |
| `item_thread_entry.xml` | `e2d384d9bfc4` | Partial | `thread_card` · reply count, unread marker, channel and context. The AmniView section headers still differ |
| `item_voice_user.xml` | `697dfbbe5f46` | Open | — |
| `sheet_channel.xml` | `4188c856f837` | Partial | `channel_form` · compared both widths, reset after dismiss, checked validation. Expanded drawer behavior differs |
| `sheet_pinned.xml` | `0c23061b4e60` | Partial | `pin_sheet` · content height and scrolling with no nine-row cap |
| `sheet_thread.xml` | `821f98f752d8` | Partial | `thread_page` · bottom composer, root summary and replies checked at 1080 × 2400 and 2208 × 1768 |
| `sheet_thread_list.xml` | `628d49b166ce` | Partial | `thread_index` · bottom sheet, tabs, loading and empty states |
| `sheet_user_profile.xml` | `d62c0d48c2b5` | Partial | `member_card` · profile details and permission-based action rows |

## Shared Kotlin

Under `HavenShared/src/commonMain/kotlin/com/havenapp/shared/`

| File | Original blob | Status | Comparison evidence and remaining work |
| --- | --- | --- | --- |
| `crypto/GroupTrust.kt` | `ec927e5d4d4a` | Open | — |
| `crypto/HavenPQ.kt` | `9d5288fc2bbc` | Open | — |
| `crypto/PqProtocol.kt` | `80938783e5e9` | Open | — |
| `crypto/Sha256.kt` | `61cf14f16e8d` | Open | — |
| `icons/IconPacks.kt` | `be658b0ccb9d` | Partial | `mob_look` · theme fallback and explicit override in t_menus |
| `icons/IconTable.kt` | `01cb7830b37b` | Partial | `mob_icons` · icon mapping and footer buttons. Check remaining glyph call sites |
| `model/HavenParse.kt` | `d41897c28a44` | Open | — |
| `model/Models.kt` | `fb7c2c84e00f` | Open | — |
| `outbox/Outbox.kt` | `c6bb29cbbff2` | Partial | `mob_outbox`, `t_outbox` |
| `rules/AddAllMembers.kt` | `51419da3b876` | Done | `mob_chan` |
| `rules/AddMembers.kt` | `fe808ff347df` | Done | `mob_chan::roster`, `moves` |
| `rules/AnimatedImage.kt` | `871e1b62e51d` | Open | — |
| `rules/BannerDefaults.kt` | `e560ede684c0` | Open | — |
| `rules/BlockedNames.kt` | `7da6e171b5be` | Partial | `mob_mod`, `t_mod` |
| `rules/BotPartsRules.kt` | `58bdae1a635f` | Partial | `mob_bots` · rules covered by `t_bots`. Sealed clicks and forms compile without a live encrypted bot test |
| `rules/BuiltinEmoji.kt` | `d906870061ae` | Partial | `mob_emojis`, `app/fonts` · seven picture glyphs. |
| `rules/BurnTimer.kt` | `769c3f32cbdc` | Partial | `core` |
| `rules/CalendarRules.kt` | `cfce8d9bf0aa` | Done | `mob_cal`, `t_cal` |
| `rules/Captcha.kt` | `96f1e844090e` | Partial | `front_dialog` · human check needs a device check |
| `rules/ChannelDefaultNotify.kt` | `18a5e3de1157` | Partial | `t_menus` · received channel defaults, preference precedence, explicit personal override and admin-only payload for regular channels. |
| `rules/ChannelDelivery.kt` | `fd97c7c2599d` | Partial | `delivery.Watch`, `core.check_delivery`, `t_delivery` · channel, visibility, traffic, retry and call guards |
| `rules/ChannelLayout.kt` | `e63489a6b935` | Done | `mob_chan` |
| `rules/ChannelMerge.kt` | `48332d4a7334` | Done | `actions::targets`, `mob_chan::preview` |
| `rules/ChannelTypes.kt` | `91ea8dff2475` | Done | `mob_chan` |
| `rules/ColorText.kt` | `29e8341d3613` | Partial | `vfmt.tinted`, `t_compose` · hex and decimal markup in previews. |
| `rules/DmPins.kt` | `f0b31b580395` | Partial | `mob_actions` normalizes pin order, skips stale entries on toggle, appends pins up to 50. `t_menus` covers stale and duplicate pins. |
| `rules/DmSort.kt` | `35bb592a3a86` | Partial | `mob_actions` and `t_menus` cover Latest message, Alphabetical, Manual order, movement, groups and reload. Non-ASCII collation needs a comparison. |
| `rules/EmojiSearch.kt` | `c4f8fb5306b7` | Partial | `mob_emojis.search`, `t_compose` · rank, aliases, flags, short tokens and repeat filtering. |
| `rules/EmojiSearchData.kt` | `4e539ea0b114` | Partial | `mob_emojidata`, `t_compose` · 1,810 indexed entries. |
| `rules/EmoteWords.kt` | `7474dfd6b9e0` | Open | — |
| `rules/EnterKey.kt` | `d822480ece1e` | Open | — |
| `rules/FocusBarRules.kt` | `ba2a8706fb2e` | Partial | `mob_settings` · t_menus checks defaults, pins, landing and limit |
| `rules/ForumOrder.kt` | `5f9ca4241fa0` | Open | — |
| `rules/GifSearch.kt` | `b3cd961f8f0f` | Open | — |
| `rules/GroupKeyRules.kt` | `770c7e230644` | Open | — |
| `rules/GuildPages.kt` | `60cc2350e8ea` | Done | `mob_guild`, `t_guild` |
| `rules/HavenLinks.kt` | `9fa629377855` | Done | `mob_links` `target` |
| `rules/HideMedia.kt` | `32cf6699714c` | Open | — |
| `rules/LinkRules.kt` | `5a312f9cf274` | Partial | `mob_links`, `t_links` |
| `rules/MarkdownTable.kt` | `2106764006de` | Done | `md` tables |
| `rules/MediaLocation.kt` | `b26c62fe129c` | Partial | `mob_location`, `t_location` · bounded ISO boxes, location keys, WebP flag clearing, preserved media offsets and original fixtures. |
| `rules/MentionRank.kt` | `2cd014193176` | Partial | `mob_match.rank`, `t_compose` · exact, prefix, boundary, substring and display vs login. |
| `rules/MentionsInbox.kt` | `89cab6d22e91` | Partial | `mob_search`, `t_search` · ID limit, merge, receipts, clear, reply and personal mention boundaries, legacy fallback. Check migration and muted channel changes |
| `rules/MessageContent.kt` | `aaed731172cf` | Partial | `mob_compose.preview`, `t_compose` · spoilers, files, photos and protected file labels. |
| `rules/MoveTree.kt` | `f473970c014f` | Partial | `mob_actions` and `t_move` · category and subtag visibility, order, search and collapse. |
| `rules/NotifyKind.kt` | `ea7de55812c8` | Partial | `mob_activity.kind` and `core` classify direct messages, replies, mentions, threads, channels and missed calls. Device push remains open. |
| `rules/NotifyRules.kt` | `e158b680915d` | Partial | `core.notification` and `mob_push` · `t_push`, `t_notice`. |
| `rules/Presence.kt` | `aee9980177f5` | Partial | `mob_compose.presence`, `t_compose` · offline, invisible and active colors. |
| `rules/ProfileLinks.kt` | `39754557ebcb` | Partial | `mob_profile`, `t_profile` |
| `rules/ProfileLook.kt` | `51c8981b7671` | Partial | `mob_profile.name_color` · matched all five original name-palette fixtures, including a surrogate pair. `mob_hue` and `mob_tint` cover fades, readable ink, avatar colors and both editors (`t_hue`, `t_mod`) |
| `rules/PushGate.kt` | `42ee8525e36f` | Partial | `mob_push`, `t_push` |
| `rules/ReactionUsers.kt` | `eb2a80896093` | Done | `core.reacts`, `reactors_sheet` |
| `rules/ReadSync.kt` | `0f07b082e765` | Partial | `delivery.read_clears`, `core.read_update`, `t_delivery` · newer arrivals survive stale reads, matching IDs clear unread and mentions |
| `rules/RefusedReconnect.kt` | `91ed8213ed75` | Partial | `delivery.refusal`, `delay_ms`, `core.connection_end`, `t_delivery` · transient retries and jitter, additional terminal auth errors from ReconnectPolicy |
| `rules/ReplyPing.kt` | `b691f61d23e4` | Partial | `core.reply_ping` · preference and notification routing, pending two-user tests. |
| `rules/RetentionNotice.kt` | `23909f86d85f` | Open | — |
| `rules/RoleCopy.kt` | `f0f0ce61e326` | Open | — |
| `rules/RoleMenuDisplay.kt` | `4b03dc177ba0` | Open | — |
| `rules/SearchPreview.kt` | `9d104d5cd69e` | Partial | `mob_search`, `t_search` |
| `rules/ServerListSync.kt` | `69c18dcf38be` | Partial | `mob_servers` combines normalized addresses, active re-additions, removal clocks and newest 200 tombstones. `t_servers` covers merge and encrypted round trips. |
| `rules/SignInErrors.kt` | `9317b1c3bf24` | Open | — |
| `rules/StreamPick.kt` | `59732000a03f` | Open | — |
| `rules/Subtext.kt` | `8a45f41a9744` | Open | — |
| `rules/TagSearch.kt` | `06cc28b1a7c7` | Partial | `mob_search`, `t_search` · scoped filters, date and tag tokens, paging, stale results and retry. Tag validation and attachment limits remain |
| `rules/TermsText.kt` | `1ef946c71173` | Done | `app/fonts/terms.txt` |
| `rules/ThreadFeed.kt` | `f5e871e2287d` | Partial | `mob_threads`, `t_threads` · sort, replacement, count deltas, read baselines, eligibility and request limit |
| `rules/TimeCommand.kt` | `339d6d78a2e5` | Partial | `mob_share`, `t_share` · relative times, calendar values, style tokens, invalid dates and minute offsets. Check locale and DST transitions. |
| `rules/TimeoutNotice.kt` | `7612e0c2db83` | Open | — |
| `rules/UpdateReminder.kt` | `8fa6904da239` | Partial | `mob_door`, `t_door` |
| `rules/UploadBlocklist.kt` | `e5ff73c10fb1` | Partial | `mob_blocklist`, `t_location` · normalized extension lists and suffix handling. `core` applies server exclusions before transport. Check the admin editor. |
| `rules/VideoStart.kt` | `f8a981a47a93` | Partial | `delivery.video_start`, `core.call_video`, `t_delivery` · quoting, absent, empty and overlong stream IDs. Peer playback needs separate verification |
| `rules/WelcomeLine.kt` | `ba1660def1ae` | Open | — |
| `rules/WhatsNew.kt` | `8b3497f28857` | Done | `mob_news`, tested by `t_news` |
