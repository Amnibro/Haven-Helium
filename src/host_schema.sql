CREATE TABLE users ( id INTEGER PRIMARY KEY AUTOINCREMENT, username TEXT UNIQUE NOT NULL COLLATE NOCASE, password_hash TEXT NOT NULL, is_admin INTEGER DEFAULT 0, created_at DATETIME DEFAULT CURRENT_TIMESTAMP , "must_change_password" INTEGER DEFAULT 0, "temp_password_hash" TEXT DEFAULT NULL, "is_guest" INTEGER DEFAULT 0, "status" TEXT DEFAULT 'online', "status_text" TEXT DEFAULT '', "display_name" TEXT DEFAULT NULL, "display_name_locked" INTEGER DEFAULT 0, "avatar" TEXT DEFAULT NULL, "avatar_shape" TEXT DEFAULT 'circle', "animate_profile" TEXT DEFAULT 'trigger', "border" TEXT DEFAULT NULL, "border_transform" TEXT DEFAULT NULL, "bio" TEXT DEFAULT '', "banner_color" TEXT DEFAULT NULL, "avatar_color" TEXT DEFAULT NULL, "banner" TEXT DEFAULT NULL, "profile_theme_top" TEXT DEFAULT NULL, "profile_theme_bottom" TEXT DEFAULT NULL, "profile_links" TEXT DEFAULT NULL, "birthday" TEXT DEFAULT NULL, "birthday_set_at" TEXT DEFAULT NULL, "birthday_hide_year" INTEGER DEFAULT 1, "birthday_hidden" INTEGER DEFAULT 0, "public_key" TEXT DEFAULT NULL, "signing_key" TEXT DEFAULT NULL, "signing_backup" TEXT DEFAULT NULL, pq_public_key TEXT DEFAULT NULL, pq_signing_key TEXT DEFAULT NULL, pq_encrypted_key TEXT DEFAULT NULL, pq_key_salt TEXT DEFAULT NULL, "encrypted_private_key" TEXT DEFAULT NULL, "e2e_key_salt" TEXT DEFAULT NULL, "e2e_secret" TEXT DEFAULT NULL, "e2e_passphrase" INTEGER DEFAULT 0, "oidc_subject" TEXT DEFAULT NULL, "ldap_dn" TEXT DEFAULT NULL, "oidc_issuer" TEXT DEFAULT NULL, "password_version" INTEGER DEFAULT 1, "totp_secret" TEXT DEFAULT NULL, "totp_enabled" INTEGER DEFAULT 0, "encrypted_servers" TEXT DEFAULT NULL, "official_mode" INTEGER NOT NULL DEFAULT 1, "is_bot" INTEGER NOT NULL DEFAULT 0, "bot_disabled" INTEGER NOT NULL DEFAULT 0, "bot_created_by" INTEGER DEFAULT NULL, "bot_audit_stream" INTEGER NOT NULL DEFAULT 0, "auto_delete_days" INTEGER NOT NULL DEFAULT 0);
CREATE TABLE channels ( id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, code TEXT UNIQUE NOT NULL, created_by INTEGER REFERENCES users(id), created_at DATETIME DEFAULT CURRENT_TIMESTAMP , "show_welcome" INTEGER DEFAULT 0, "topic" TEXT DEFAULT '', "is_dm" INTEGER DEFAULT 0, code_visibility TEXT DEFAULT 'public', code_mode TEXT DEFAULT 'static', code_rotation_type TEXT DEFAULT 'time', code_rotation_interval INTEGER DEFAULT 60, code_rotation_counter INTEGER DEFAULT 0, code_last_rotated DATETIME DEFAULT NULL, "default_role_id" INTEGER DEFAULT NULL REFERENCES roles(id) ON DELETE SET NULL, "parent_channel_id" INTEGER DEFAULT NULL REFERENCES channels(id) ON DELETE SET NULL, "position" INTEGER DEFAULT 0, "is_private" INTEGER DEFAULT 0, "expires_at" DATETIME DEFAULT NULL, "is_temp_voice" INTEGER DEFAULT 0, streams_enabled INTEGER DEFAULT 1, music_enabled INTEGER DEFAULT 1, slow_mode_interval INTEGER DEFAULT 0, category TEXT DEFAULT NULL, sort_alphabetical INTEGER DEFAULT 0, cleanup_exempt INTEGER DEFAULT 0, channel_type TEXT DEFAULT 'standard', voice_user_limit INTEGER DEFAULT 0, media_enabled INTEGER DEFAULT 1, notification_type TEXT DEFAULT 'default', voice_enabled INTEGER DEFAULT 1, text_enabled INTEGER DEFAULT 1, soundboard_enabled INTEGER DEFAULT 1, reactions_enabled INTEGER DEFAULT 1, is_forum INTEGER DEFAULT 0, forum_tags TEXT DEFAULT NULL, is_nsfw INTEGER DEFAULT 0, is_calendar INTEGER DEFAULT 0, is_overview INTEGER DEFAULT 0, is_bracket INTEGER DEFAULT 0, is_docs INTEGER DEFAULT 0, subserver_id INTEGER DEFAULT NULL, auto_delete_mode TEXT DEFAULT 'delete', auto_delete_interval_hours INTEGER DEFAULT NULL, role_gate TEXT DEFAULT NULL, forum_layout TEXT DEFAULT NULL, "key_epoch" INTEGER DEFAULT 0, "is_group" INTEGER DEFAULT 0, "is_self_dm" INTEGER DEFAULT 0, "forum_votes" INTEGER DEFAULT 0, "forum_blog" INTEGER DEFAULT 0, "forum_blog_pics_only" INTEGER DEFAULT 0, encrypted INTEGER DEFAULT 0, "discord_channel_id" TEXT DEFAULT NULL, "voice_bitrate" INTEGER DEFAULT 0, "afk_sub_code" TEXT DEFAULT NULL, "afk_timeout_minutes" INTEGER DEFAULT 0, "read_only" INTEGER DEFAULT 0, "former_names" TEXT DEFAULT NULL, "default_notify" TEXT DEFAULT 'all', type_id INTEGER DEFAULT NULL);
CREATE TABLE channel_members ( channel_id INTEGER REFERENCES channels(id) ON DELETE CASCADE, user_id INTEGER REFERENCES users(id) ON DELETE CASCADE, joined_at DATETIME DEFAULT CURRENT_TIMESTAMP, "auto_all_channels" INTEGER NOT NULL DEFAULT 0, "via_role_gate" INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (channel_id, user_id) );
CREATE TABLE messages ( id INTEGER PRIMARY KEY AUTOINCREMENT, channel_id INTEGER REFERENCES channels(id) ON DELETE CASCADE, user_id INTEGER REFERENCES users(id) ON DELETE CASCADE, content TEXT NOT NULL, reply_to INTEGER REFERENCES messages(id) ON DELETE SET NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP , "edited_at" DATETIME DEFAULT NULL, "burn_seconds" INTEGER DEFAULT 0, "burning_started_at" DATETIME DEFAULT NULL, "break_chain" INTEGER DEFAULT 0, "type" TEXT DEFAULT 'user', "original_name" TEXT DEFAULT NULL, "is_webhook" INTEGER DEFAULT 0, "webhook_username" TEXT DEFAULT NULL, "webhook_id" INTEGER DEFAULT NULL, persona_id INTEGER DEFAULT NULL REFERENCES user_personas(id) ON DELETE SET NULL, persona_username TEXT DEFAULT NULL, ferry_target TEXT DEFAULT NULL, persona_avatar TEXT DEFAULT NULL, "blog_comment" INTEGER DEFAULT 0, "nsfw_by" INTEGER DEFAULT NULL, "imported_from" TEXT DEFAULT NULL, "webhook_avatar" TEXT DEFAULT NULL, "discord_message_id" TEXT DEFAULT NULL, "is_archived" INTEGER DEFAULT 0, "poll_data" TEXT DEFAULT NULL, "thread_id" INTEGER DEFAULT NULL REFERENCES messages(id) ON DELETE CASCADE, title TEXT DEFAULT NULL, tags TEXT DEFAULT NULL, closed INTEGER DEFAULT 0, request_status TEXT DEFAULT NULL, topic_kind TEXT DEFAULT NULL, subtasks TEXT DEFAULT NULL, nsfw INTEGER DEFAULT 0, e2e_files TEXT DEFAULT NULL, destruct_at TEXT DEFAULT NULL, "silent" INTEGER NOT NULL DEFAULT 0);
CREATE TABLE reactions ( id INTEGER PRIMARY KEY AUTOINCREMENT, message_id INTEGER NOT NULL REFERENCES messages(id) ON DELETE CASCADE, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, emoji TEXT NOT NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP, UNIQUE(message_id, user_id, emoji) );
CREATE TABLE bans ( id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, banned_by INTEGER NOT NULL REFERENCES users(id), reason TEXT DEFAULT '', created_at DATETIME DEFAULT CURRENT_TIMESTAMP, UNIQUE(user_id) );
CREATE TABLE ban_appeals ( id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, appeal TEXT NOT NULL DEFAULT '', created_at DATETIME DEFAULT CURRENT_TIMESTAMP, UNIQUE(user_id) );
CREATE TABLE mutes ( id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, muted_by INTEGER NOT NULL REFERENCES users(id), reason TEXT DEFAULT '', expires_at DATETIME NOT NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE ip_bans ( ip TEXT PRIMARY KEY, banned_by INTEGER REFERENCES users(id), reason TEXT DEFAULT '', created_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE user_ips ( user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, ip TEXT NOT NULL, last_seen DATETIME DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (user_id, ip) );
CREATE TABLE session_activity ( token_key TEXT PRIMARY KEY, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, last_seen INTEGER NOT NULL );
CREATE TABLE automod_domains ( domain TEXT PRIMARY KEY, mode TEXT NOT NULL DEFAULT 'allow', include_subdomains INTEGER NOT NULL DEFAULT 1, note TEXT DEFAULT '', added_by INTEGER REFERENCES users(id) ON DELETE SET NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE automod_infractions ( id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER REFERENCES users(id) ON DELETE CASCADE, rule TEXT NOT NULL, channel_id INTEGER, host TEXT, excerpt TEXT DEFAULT '', created_at DATETIME DEFAULT CURRENT_TIMESTAMP , "weight" INTEGER NOT NULL DEFAULT 1);
CREATE TABLE server_settings ( key TEXT PRIMARY KEY, value TEXT NOT NULL );
CREATE TABLE user_preferences ( user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, key TEXT NOT NULL, value TEXT NOT NULL, PRIMARY KEY (user_id, key) );
CREATE TABLE eula_acceptances ( id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, version TEXT NOT NULL, ip_address TEXT, accepted_at DATETIME DEFAULT CURRENT_TIMESTAMP, "age_verified" INTEGER DEFAULT 0, UNIQUE(user_id, version) );
CREATE TABLE invite_codes ( id INTEGER PRIMARY KEY AUTOINCREMENT, code TEXT NOT NULL UNIQUE, label TEXT DEFAULT '', channels TEXT DEFAULT '', enabled INTEGER DEFAULT 1, max_uses INTEGER DEFAULT 0, expires_at DATETIME DEFAULT NULL, created_by INTEGER REFERENCES users(id) ON DELETE SET NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP , "spent" INTEGER DEFAULT 0);
CREATE TABLE invite_code_uses ( invite_code_id INTEGER NOT NULL REFERENCES invite_codes(id) ON DELETE CASCADE, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, used_at DATETIME DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (invite_code_id, user_id) );
CREATE TABLE upload_ownership ( rel_path TEXT PRIMARY KEY, user_id INTEGER REFERENCES users(id) ON DELETE CASCADE, bytes INTEGER NOT NULL DEFAULT 0, scope TEXT NOT NULL DEFAULT 'channel', created_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE media_objects ( rel_path TEXT PRIMARY KEY, bytes INTEGER NOT NULL, content_type TEXT, state TEXT NOT NULL DEFAULT 'live', created_at DATETIME DEFAULT CURRENT_TIMESTAMP, deleted_at DATETIME );
CREATE TABLE upload_tags ( id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, name_norm TEXT NOT NULL UNIQUE, created_by INTEGER REFERENCES users(id) ON DELETE SET NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP , "role_id" INTEGER DEFAULT NULL);
CREATE TABLE attachment_tags ( message_id INTEGER NOT NULL REFERENCES messages(id) ON DELETE CASCADE, rel_path TEXT NOT NULL, tag_id INTEGER NOT NULL REFERENCES upload_tags(id) ON DELETE CASCADE, PRIMARY KEY (message_id, rel_path, tag_id) );
CREATE TABLE high_scores ( user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, game TEXT NOT NULL, score INTEGER NOT NULL DEFAULT 0, updated_at DATETIME DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (user_id, game) );
CREATE TABLE user_nicknames ( owner_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, target_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, nickname TEXT NOT NULL, PRIMARY KEY (owner_id, target_id) );
CREATE TABLE whitelist ( id INTEGER PRIMARY KEY AUTOINCREMENT, username TEXT UNIQUE NOT NULL COLLATE NOCASE, added_by INTEGER REFERENCES users(id), created_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE pinned_messages ( id INTEGER PRIMARY KEY AUTOINCREMENT, message_id INTEGER NOT NULL REFERENCES messages(id) ON DELETE CASCADE, channel_id INTEGER NOT NULL REFERENCES channels(id) ON DELETE CASCADE, pinned_by INTEGER NOT NULL REFERENCES users(id), pinned_at DATETIME DEFAULT CURRENT_TIMESTAMP, UNIQUE(message_id) );
CREATE TABLE display_name_history ( id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, name TEXT NOT NULL, changed_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE custom_sounds ( id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT UNIQUE NOT NULL, filename TEXT NOT NULL, uploaded_by INTEGER REFERENCES users(id), created_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE sound_preferences ( id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, sound_name TEXT NOT NULL, hidden INTEGER DEFAULT 0, custom_order INTEGER DEFAULT NULL, UNIQUE(user_id, sound_name) );
CREATE TABLE disabled_builtin_sounds ( name TEXT PRIMARY KEY NOT NULL );
CREATE TABLE sound_volumes ( sound_name TEXT PRIMARY KEY NOT NULL, volume INTEGER NOT NULL DEFAULT 100 );
CREATE TABLE custom_emojis ( id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT UNIQUE NOT NULL, filename TEXT NOT NULL, uploaded_by INTEGER REFERENCES users(id), created_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE stickers ( id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT UNIQUE NOT NULL, pack_name TEXT NOT NULL DEFAULT 'General', filename TEXT NOT NULL, uploaded_by INTEGER REFERENCES users(id), created_at DATETIME DEFAULT CURRENT_TIMESTAMP , "builtin_id" TEXT);
CREATE TABLE builtin_stickers ( builtin_id TEXT PRIMARY KEY NOT NULL, pack_id TEXT NOT NULL, sha256 TEXT, deleted INTEGER NOT NULL DEFAULT 0, updated_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE builtin_sticker_packs ( pack_id TEXT PRIMARY KEY NOT NULL, enabled INTEGER NOT NULL DEFAULT 1 );
CREATE TABLE read_positions ( user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, channel_id INTEGER NOT NULL REFERENCES channels(id) ON DELETE CASCADE, last_read_message_id INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (user_id, channel_id) );
CREATE TABLE dm_delivered ( user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, channel_id INTEGER NOT NULL REFERENCES channels(id) ON DELETE CASCADE, last_id INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (user_id, channel_id) );
CREATE TABLE read_marks ( id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, channel_id INTEGER NOT NULL REFERENCES channels(id) ON DELETE CASCADE, upto_id INTEGER NOT NULL, read_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE thread_reads ( user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, thread_id INTEGER NOT NULL REFERENCES messages(id) ON DELETE CASCADE, last_read_reply_id INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (user_id, thread_id) );
CREATE TABLE user_personas ( id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, name TEXT NOT NULL, avatar TEXT DEFAULT NULL, bio TEXT DEFAULT NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP, UNIQUE(user_id, name COLLATE NOCASE) );
CREATE TABLE roles ( id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, level INTEGER NOT NULL DEFAULT 0, scope TEXT NOT NULL DEFAULT 'server', color TEXT DEFAULT NULL, auto_assign INTEGER NOT NULL DEFAULT 0, created_at DATETIME DEFAULT CURRENT_TIMESTAMP , "link_channel_access" INTEGER NOT NULL DEFAULT 0, "icon" TEXT DEFAULT NULL, "max_upload_mb" INTEGER DEFAULT NULL, "parent_role_id" INTEGER DEFAULT NULL, "transparent" INTEGER NOT NULL DEFAULT 0, "mentionable" INTEGER NOT NULL DEFAULT 1, "show_on_profile" INTEGER NOT NULL DEFAULT 1, "color2" TEXT DEFAULT NULL, "color_shimmer" INTEGER NOT NULL DEFAULT 0);
CREATE TABLE user_roles ( id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, role_id INTEGER NOT NULL REFERENCES roles(id) ON DELETE CASCADE, channel_id INTEGER DEFAULT NULL REFERENCES channels(id) ON DELETE CASCADE, granted_by INTEGER REFERENCES users(id), granted_at DATETIME DEFAULT CURRENT_TIMESTAMP, "custom_level" INTEGER DEFAULT NULL, UNIQUE (user_id, role_id, channel_id) );
CREATE TABLE role_permissions ( role_id INTEGER NOT NULL REFERENCES roles(id) ON DELETE CASCADE, permission TEXT NOT NULL, allowed INTEGER NOT NULL DEFAULT 1, PRIMARY KEY (role_id, permission) );
CREATE TABLE user_role_perms ( id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, role_id INTEGER NOT NULL REFERENCES roles(id) ON DELETE CASCADE, channel_id INTEGER DEFAULT NULL REFERENCES channels(id) ON DELETE CASCADE, permission TEXT NOT NULL, allowed INTEGER NOT NULL DEFAULT 1 );
CREATE TABLE push_subscriptions ( id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, endpoint TEXT NOT NULL, p256dh TEXT NOT NULL, auth TEXT NOT NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP, "scope" TEXT NOT NULL DEFAULT 'all', UNIQUE(user_id, endpoint) );
CREATE TABLE webhooks ( id INTEGER PRIMARY KEY AUTOINCREMENT, channel_id INTEGER NOT NULL REFERENCES channels(id) ON DELETE CASCADE, name TEXT NOT NULL DEFAULT 'Bot', token TEXT UNIQUE NOT NULL, avatar_url TEXT DEFAULT NULL, created_by INTEGER REFERENCES users(id), created_at DATETIME DEFAULT CURRENT_TIMESTAMP, is_active INTEGER DEFAULT 1 , callback_url TEXT DEFAULT NULL, callback_secret TEXT DEFAULT NULL, subscribed_events TEXT DEFAULT '*', last_delivery_status INTEGER DEFAULT NULL, last_delivery_at DATETIME DEFAULT NULL, last_delivery_error TEXT DEFAULT NULL, failure_count INTEGER DEFAULT 0, can_moderate INTEGER DEFAULT 0, can_use_voice INTEGER DEFAULT 0);
CREATE TABLE ferry_links ( id INTEGER PRIMARY KEY AUTOINCREMENT, channel_id INTEGER NOT NULL REFERENCES channels(id) ON DELETE CASCADE, guild_id TEXT NOT NULL, guild_name TEXT, discord_channel_id TEXT NOT NULL, discord_channel_name TEXT, direction TEXT NOT NULL DEFAULT 'both', out_mode TEXT NOT NULL DEFAULT 'command', webhook_id TEXT DEFAULT NULL, webhook_token TEXT DEFAULT NULL, is_active INTEGER NOT NULL DEFAULT 1, last_activity_at DATETIME DEFAULT NULL, last_error TEXT DEFAULT NULL, created_by INTEGER REFERENCES users(id), created_at DATETIME DEFAULT CURRENT_TIMESTAMP, "discord_channel_type" INTEGER DEFAULT NULL, UNIQUE(channel_id, discord_channel_id) );
CREATE TABLE ferry_message_map ( haven_message_id INTEGER NOT NULL, discord_message_id TEXT NOT NULL, discord_channel_id TEXT NOT NULL, discord_author_id TEXT DEFAULT NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (haven_message_id, discord_message_id) );
CREATE TABLE ferry_reactions ( message_id INTEGER NOT NULL, emoji TEXT NOT NULL, discord_user_id TEXT NOT NULL, name TEXT NOT NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (message_id, emoji, discord_user_id) );
CREATE TABLE message_reports ( id INTEGER PRIMARY KEY AUTOINCREMENT, message_id INTEGER NOT NULL, channel_id INTEGER NOT NULL REFERENCES channels(id) ON DELETE CASCADE, reporter_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, author_id INTEGER, category TEXT NOT NULL, reason TEXT NOT NULL DEFAULT '', snapshot TEXT NOT NULL DEFAULT '', status TEXT NOT NULL DEFAULT 'open', handled_by INTEGER, handled_at TEXT, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE ferry_forum_threads ( id INTEGER PRIMARY KEY AUTOINCREMENT, topic_message_id INTEGER NOT NULL REFERENCES messages(id) ON DELETE CASCADE, channel_id INTEGER NOT NULL REFERENCES channels(id) ON DELETE CASCADE, guild_id TEXT NOT NULL, discord_forum_id TEXT NOT NULL, discord_thread_id TEXT NOT NULL, origin TEXT NOT NULL DEFAULT 'discord', created_at DATETIME DEFAULT CURRENT_TIMESTAMP, UNIQUE(topic_message_id, discord_forum_id), UNIQUE(discord_thread_id, channel_id) );
CREATE TABLE fcm_tokens ( id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, token TEXT NOT NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP, "scope" TEXT NOT NULL DEFAULT 'all', "push_p256dh" TEXT DEFAULT NULL, "push_auth" TEXT DEFAULT NULL, UNIQUE(user_id, token) );
CREATE TABLE user_channel_prefs ( user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, channel_code TEXT NOT NULL, muted INTEGER NOT NULL DEFAULT 0, updated_at DATETIME DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (user_id, channel_code) );
CREATE TABLE dm_group_keys ( channel_id INTEGER NOT NULL, epoch INTEGER NOT NULL, recipient_id INTEGER NOT NULL, wrapped_key TEXT NOT NULL, wrapped_by INTEGER NOT NULL, created_at TEXT DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (channel_id, epoch, recipient_id) );
CREATE TABLE forum_votes ( message_id INTEGER NOT NULL REFERENCES messages(id) ON DELETE CASCADE, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, value INTEGER NOT NULL CHECK (value IN (1, -1)), created_at DATETIME DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (message_id, user_id) );
CREATE TABLE dm_group_invites ( channel_id INTEGER NOT NULL, user_id INTEGER NOT NULL, invited_by INTEGER NOT NULL, created_at TEXT DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (channel_id, user_id) );
CREATE TABLE dm_group_rewrap_requests ( channel_id INTEGER NOT NULL, epoch INTEGER NOT NULL, requester_id INTEGER NOT NULL, created_at TEXT DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (channel_id, epoch, requester_id) );
CREATE TABLE user_signing_keys ( user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, fp TEXT NOT NULL, jwk TEXT NOT NULL, created_at TEXT DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (user_id, fp) );
CREATE TABLE dm_group_epochs ( channel_id INTEGER NOT NULL, epoch INTEGER NOT NULL, published_by INTEGER NOT NULL, sig TEXT NOT NULL, roster TEXT NOT NULL, pq_sig TEXT DEFAULT NULL, pq_roster_digest TEXT DEFAULT NULL, PRIMARY KEY (channel_id, epoch) );
CREATE TABLE user_pq_signing_keys ( user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, fp TEXT NOT NULL, key_b64 TEXT NOT NULL, created_at TEXT DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (user_id, fp) );
CREATE TABLE role_channel_access ( role_id INTEGER NOT NULL REFERENCES roles(id) ON DELETE CASCADE, channel_id INTEGER NOT NULL REFERENCES channels(id) ON DELETE CASCADE, grant_on_promote INTEGER NOT NULL DEFAULT 0, revoke_on_demote INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (role_id, channel_id) );
CREATE TABLE totp_backup_codes ( id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, code_hash TEXT NOT NULL, used INTEGER DEFAULT 0, created_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE account_recovery_codes ( id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, code_hash TEXT NOT NULL, used INTEGER DEFAULT 0, created_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE poll_votes ( id INTEGER PRIMARY KEY AUTOINCREMENT, message_id INTEGER NOT NULL REFERENCES messages(id) ON DELETE CASCADE, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, option_index INTEGER NOT NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP, UNIQUE(message_id, user_id, option_index) );
CREATE TABLE scheduled_messages ( id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, channel_id INTEGER NOT NULL REFERENCES channels(id) ON DELETE CASCADE, content TEXT NOT NULL, send_at TEXT NOT NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE deleted_users ( id INTEGER PRIMARY KEY AUTOINCREMENT, username TEXT NOT NULL, display_name TEXT DEFAULT NULL, reason TEXT DEFAULT '', deleted_by INTEGER REFERENCES users(id), deleted_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE user_blocks ( blocker_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, blocked_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, created_at DATETIME DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (blocker_id, blocked_id) );
CREATE TABLE bot_commands ( id INTEGER PRIMARY KEY AUTOINCREMENT, webhook_id INTEGER NOT NULL REFERENCES webhooks(id) ON DELETE CASCADE, command TEXT NOT NULL, description TEXT DEFAULT '', subcommands_json TEXT DEFAULT NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP, "conversational" INTEGER NOT NULL DEFAULT 0, UNIQUE(webhook_id, command) );
CREATE TABLE role_menus ( message_id INTEGER PRIMARY KEY REFERENCES messages(id) ON DELETE CASCADE, channel_id INTEGER NOT NULL, created_by INTEGER, title TEXT DEFAULT '', data TEXT NOT NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE released_uploads ( rel_path TEXT PRIMARY KEY, released_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE audit_log ( id INTEGER PRIMARY KEY AUTOINCREMENT, created_at DATETIME DEFAULT CURRENT_TIMESTAMP, actor_id INTEGER, actor_username TEXT, action TEXT NOT NULL, target_type TEXT, target_id INTEGER, target_name TEXT, details TEXT DEFAULT NULL );
CREATE TABLE message_highlights ( message_id INTEGER PRIMARY KEY REFERENCES messages(id) ON DELETE CASCADE, role_id INTEGER REFERENCES roles(id) ON DELETE SET NULL, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, created_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE message_quotes ( message_id INTEGER PRIMARY KEY REFERENCES messages(id) ON DELETE CASCADE, quote_of INTEGER NOT NULL REFERENCES messages(id) ON DELETE CASCADE );
CREATE TABLE message_bot_parts ( message_id INTEGER PRIMARY KEY REFERENCES messages(id) ON DELETE CASCADE, embeds TEXT, components TEXT );
CREATE TABLE bot_creators ( bot_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, PRIMARY KEY (bot_id, user_id) );
CREATE TABLE mod_cases ( id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, actor_id INTEGER REFERENCES users(id) ON DELETE SET NULL, actor_name TEXT, type TEXT NOT NULL, reason TEXT, severity INTEGER NOT NULL DEFAULT 0, duration_minutes INTEGER, created_at DATETIME DEFAULT CURRENT_TIMESTAMP, seen_at DATETIME, revoked_at DATETIME, revoked_by TEXT );
CREATE TABLE message_log ( id INTEGER PRIMARY KEY AUTOINCREMENT, message_id INTEGER NOT NULL UNIQUE, channel_id INTEGER, channel_name TEXT, thread_id INTEGER, author_id INTEGER, author_username TEXT, author_webhook TEXT, sent_at DATETIME, content TEXT, deleted_at DATETIME, deleted_by_id INTEGER, deleted_by_username TEXT, delete_how TEXT, preserved_at DATETIME, preserved_by_id INTEGER, preserved_by_username TEXT, updated_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE message_log_versions ( id INTEGER PRIMARY KEY AUTOINCREMENT, log_id INTEGER NOT NULL REFERENCES message_log(id) ON DELETE CASCADE, content TEXT, written_at DATETIME, replaced_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE message_log_files ( log_id INTEGER NOT NULL REFERENCES message_log(id) ON DELETE CASCADE, rel_path TEXT NOT NULL, name TEXT, PRIMARY KEY (log_id, rel_path) );
CREATE TABLE forum_topic_mutes ( user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, topic_id INTEGER NOT NULL REFERENCES messages(id) ON DELETE CASCADE, PRIMARY KEY (user_id, topic_id) );
CREATE TABLE calendar_events ( id INTEGER PRIMARY KEY AUTOINCREMENT, channel_id INTEGER NOT NULL REFERENCES channels(id) ON DELETE CASCADE, created_by INTEGER REFERENCES users(id) ON DELETE SET NULL, title TEXT NOT NULL, description TEXT NOT NULL DEFAULT '', location TEXT NOT NULL DEFAULT '', starts_at TEXT NOT NULL, ends_at TEXT NOT NULL, all_day INTEGER NOT NULL DEFAULT 0, color TEXT DEFAULT NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP, updated_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE calendar_rsvps ( event_id INTEGER NOT NULL REFERENCES calendar_events(id) ON DELETE CASCADE, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, status TEXT NOT NULL CHECK (status IN ('going', 'maybe', 'declined')), updated_at DATETIME DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (event_id, user_id) );
CREATE TABLE calendar_availability ( channel_id INTEGER NOT NULL REFERENCES channels(id) ON DELETE CASCADE, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, slot INTEGER NOT NULL, PRIMARY KEY (channel_id, user_id, slot) );
CREATE TABLE layout_votes ( user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, layout TEXT NOT NULL, created_at TEXT NOT NULL DEFAULT (datetime('now')), PRIMARY KEY (user_id, layout) );
CREATE TABLE brackets ( id INTEGER PRIMARY KEY AUTOINCREMENT, channel_id INTEGER NOT NULL REFERENCES channels(id) ON DELETE CASCADE, created_by INTEGER REFERENCES users(id) ON DELETE SET NULL, title TEXT NOT NULL, description TEXT NOT NULL DEFAULT '', entrants TEXT NOT NULL, results TEXT NOT NULL DEFAULT '{}', created_at DATETIME DEFAULT CURRENT_TIMESTAMP, updated_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE subservers ( id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, icon TEXT NOT NULL DEFAULT '', role_gate TEXT DEFAULT NULL, position INTEGER NOT NULL DEFAULT 0, created_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE docs ( id INTEGER PRIMARY KEY AUTOINCREMENT, channel_id INTEGER NOT NULL REFERENCES channels(id) ON DELETE CASCADE, title TEXT NOT NULL, body TEXT NOT NULL DEFAULT '', shared INTEGER NOT NULL DEFAULT 0, version INTEGER NOT NULL DEFAULT 1, created_by INTEGER REFERENCES users(id) ON DELETE SET NULL, updated_by INTEGER REFERENCES users(id) ON DELETE SET NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP, updated_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE badges ( id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, description TEXT NOT NULL DEFAULT '', icon_type TEXT NOT NULL CHECK (icon_type IN ('emoji', 'image', 'builtin')), icon TEXT NOT NULL, icon_key TEXT DEFAULT NULL, kind TEXT NOT NULL CHECK (kind IN ('account_age', 'messages', 'forum_likes', 'role', 'manual')), threshold INTEGER DEFAULT NULL, role_id INTEGER DEFAULT NULL REFERENCES roles(id) ON DELETE SET NULL, enabled INTEGER NOT NULL DEFAULT 1, position INTEGER NOT NULL DEFAULT 0, created_by INTEGER DEFAULT NULL REFERENCES users(id) ON DELETE SET NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE user_badges ( badge_id INTEGER NOT NULL REFERENCES badges(id) ON DELETE CASCADE, user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, granted_by INTEGER DEFAULT NULL REFERENCES users(id) ON DELETE SET NULL, granted_at DATETIME DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (badge_id, user_id) );
CREATE TABLE badge_hidden ( user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, badge_id INTEGER NOT NULL REFERENCES badges(id) ON DELETE CASCADE, PRIMARY KEY (user_id, badge_id) );
CREATE TABLE badge_stats ( user_id INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE, messages INTEGER NOT NULL DEFAULT 0, forum_likes INTEGER NOT NULL DEFAULT 0 );
CREATE TABLE user_connections ( user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, provider TEXT NOT NULL, external_id TEXT, display_name TEXT, access_token TEXT, refresh_token TEXT, expires_at INTEGER DEFAULT 0, created_at DATETIME DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (user_id, provider) );
CREATE TABLE listening_tokens ( user_id INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE, token TEXT UNIQUE NOT NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE channel_types ( id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, icon TEXT NOT NULL, functions TEXT NOT NULL, position INTEGER DEFAULT 0, created_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE VIRTUAL TABLE messages_fts USING fts5( content, content='messages', content_rowid='id', tokenize='unicode61' );
CREATE TABLE privacy_held ( rel_path TEXT PRIMARY KEY, attempts INTEGER NOT NULL DEFAULT 1, last_error TEXT, failed INTEGER NOT NULL DEFAULT 0, updated_at DATETIME DEFAULT CURRENT_TIMESTAMP );
CREATE TABLE message_translations (message_id INTEGER NOT NULL REFERENCES messages(id) ON DELETE CASCADE, content_hash TEXT NOT NULL, target_lang TEXT NOT NULL, source_lang TEXT NOT NULL, translated TEXT NOT NULL, created_at DATETIME DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (message_id, content_hash, target_lang));
CREATE INDEX idx_user_ips_last_seen ON user_ips(user_id, last_seen);
CREATE INDEX idx_session_activity_user ON session_activity(user_id);
CREATE INDEX idx_automod_inf_user ON automod_infractions(user_id, created_at DESC);
CREATE INDEX idx_automod_inf_created ON automod_infractions(created_at DESC);
CREATE INDEX idx_upload_ownership_user ON upload_ownership(user_id);
CREATE INDEX idx_media_objects_state ON media_objects(state, deleted_at);
CREATE INDEX idx_attachment_tags_tag ON attachment_tags(tag_id);
CREATE INDEX idx_attachment_tags_msg ON attachment_tags(message_id);
CREATE INDEX idx_messages_channel ON messages(channel_id, created_at);
CREATE INDEX idx_channel_code ON channels(code);
CREATE INDEX idx_reactions_message ON reactions(message_id);
CREATE INDEX idx_bans_user ON bans(user_id);
CREATE INDEX idx_mutes_user ON mutes(user_id, expires_at);
CREATE INDEX idx_messages_channel_id ON messages(channel_id, id DESC);
CREATE INDEX idx_pinned_channel ON pinned_messages(channel_id);
CREATE INDEX idx_display_name_history_user ON display_name_history(user_id);
CREATE INDEX idx_sound_prefs_user ON sound_preferences(user_id);
CREATE INDEX idx_read_marks_channel ON read_marks(channel_id, upto_id);
CREATE INDEX idx_read_marks_user ON read_marks(user_id, channel_id, id);
CREATE INDEX idx_user_personas_user ON user_personas(user_id);
CREATE INDEX idx_user_roles_user ON user_roles(user_id);
CREATE INDEX idx_user_roles_channel ON user_roles(channel_id);
CREATE UNIQUE INDEX idx_user_roles_no_dupes ON user_roles(user_id, role_id, COALESCE(channel_id, -1));
CREATE INDEX idx_push_subs_user ON push_subscriptions(user_id);
CREATE INDEX idx_webhooks_token ON webhooks(token);
CREATE INDEX idx_webhooks_channel ON webhooks(channel_id);
CREATE INDEX idx_ferry_links_channel ON ferry_links(channel_id);
CREATE INDEX idx_ferry_links_discord ON ferry_links(discord_channel_id);
CREATE INDEX idx_ferry_message_map_discord ON ferry_message_map (discord_message_id);
CREATE INDEX idx_ferry_reactions_message ON ferry_reactions (message_id);
CREATE INDEX idx_message_reports_status ON message_reports(status, channel_id);
CREATE INDEX idx_message_reports_reporter ON message_reports(reporter_id, created_at);
CREATE INDEX idx_ferry_forum_threads_thread ON ferry_forum_threads(discord_thread_id);
CREATE INDEX idx_fcm_tokens_user ON fcm_tokens(user_id);
CREATE INDEX idx_user_channel_prefs_user ON user_channel_prefs(user_id);
CREATE INDEX idx_user_channel_prefs_channel ON user_channel_prefs(channel_code);
CREATE INDEX idx_dm_group_keys_lookup ON dm_group_keys (channel_id, recipient_id, epoch);
CREATE INDEX idx_forum_votes_user ON forum_votes(user_id);
CREATE UNIQUE INDEX idx_users_oidc ON users(oidc_issuer, oidc_subject) WHERE oidc_subject IS NOT NULL;
CREATE UNIQUE INDEX idx_messages_discord_chan_id ON messages(channel_id, discord_message_id) WHERE discord_message_id IS NOT NULL;
CREATE UNIQUE INDEX idx_channels_discord_id ON channels(discord_channel_id) WHERE discord_channel_id IS NOT NULL;
CREATE INDEX idx_rca_role ON role_channel_access(role_id);
CREATE INDEX idx_rca_channel ON role_channel_access(channel_id);
CREATE INDEX idx_totp_backup_user ON totp_backup_codes(user_id);
CREATE INDEX idx_recovery_codes_user ON account_recovery_codes(user_id);
CREATE INDEX idx_poll_votes_msg ON poll_votes(message_id);
CREATE INDEX idx_scheduled_send_at ON scheduled_messages(send_at);
CREATE INDEX idx_user_blocks_blocked ON user_blocks(blocked_id);
CREATE INDEX idx_messages_user ON messages(user_id, id);
CREATE INDEX idx_bot_commands_command ON bot_commands(command);
CREATE INDEX idx_bot_commands_webhook ON bot_commands(webhook_id);
CREATE VIEW role_lineage AS WITH RECURSIVE l(role_id, ancestor_id, depth) AS (SELECT id, id, 0 FROM roles UNION SELECT l.role_id, r.parent_role_id, l.depth + 1 FROM l JOIN roles r ON r.id = l.ancestor_id WHERE r.parent_role_id IS NOT NULL AND l.depth < 7) SELECT DISTINCT role_id, ancestor_id FROM l;
CREATE INDEX idx_messages_thread ON messages(thread_id) WHERE thread_id IS NOT NULL;
CREATE INDEX idx_messages_channel_top ON messages(channel_id, id) WHERE thread_id IS NULL;
CREATE INDEX idx_messages_channel_feed ON messages(channel_id, created_at, id) WHERE thread_id IS NULL;
CREATE INDEX idx_messages_reply_to ON messages(reply_to) WHERE reply_to IS NOT NULL;
CREATE INDEX idx_messages_destruct_at ON messages(destruct_at) WHERE destruct_at IS NOT NULL;
CREATE INDEX idx_messages_burning ON messages(burning_started_at) WHERE burning_started_at IS NOT NULL;
CREATE TRIGGER messages_release_e2e_files AFTER DELETE ON messages WHEN OLD.e2e_files IS NOT NULL AND json_valid(OLD.e2e_files) BEGIN INSERT OR IGNORE INTO released_uploads (rel_path) SELECT value FROM json_each(OLD.e2e_files) WHERE type = 'text'; END;
CREATE TRIGGER messages_keep_protected BEFORE DELETE ON messages WHEN OLD.is_archived = 1 BEGIN SELECT RAISE(ABORT, 'protected message'); END;
CREATE INDEX idx_audit_log_created ON audit_log(created_at DESC);
CREATE INDEX idx_audit_log_actor ON audit_log(actor_id);
CREATE INDEX idx_audit_log_action ON audit_log(action);
CREATE INDEX idx_mod_cases_user ON mod_cases(user_id, created_at DESC);
CREATE INDEX idx_message_log_author ON message_log(author_id);
CREATE INDEX idx_message_log_updated ON message_log(updated_at DESC, id DESC);
CREATE INDEX idx_message_log_deleted ON message_log(deleted_at);
CREATE INDEX idx_message_log_versions_log ON message_log_versions(log_id);
CREATE INDEX idx_message_log_files_path ON message_log_files(rel_path);
CREATE INDEX idx_calendar_events_channel_start ON calendar_events(channel_id, starts_at);
CREATE INDEX idx_calendar_rsvps_user ON calendar_rsvps(user_id);
CREATE INDEX idx_calendar_availability_slot ON calendar_availability(channel_id, slot);
CREATE INDEX idx_brackets_channel ON brackets(channel_id);
CREATE INDEX idx_docs_channel ON docs(channel_id);
CREATE INDEX idx_user_badges_user ON user_badges(user_id);
CREATE TRIGGER badge_stats_msg_ai AFTER INSERT ON messages WHEN NEW.user_id IS NOT NULL AND COALESCE(NEW.is_webhook, 0) = 0 AND COALESCE(NEW.type, 'user') = 'user' BEGIN INSERT INTO badge_stats (user_id, messages) SELECT NEW.user_id, 1 WHERE EXISTS (SELECT 1 FROM channels WHERE id = NEW.channel_id AND is_dm = 0) ON CONFLICT(user_id) DO UPDATE SET messages = messages + 1; END;
CREATE TRIGGER badge_stats_msg_ad AFTER DELETE ON messages WHEN OLD.user_id IS NOT NULL AND COALESCE(OLD.is_webhook, 0) = 0 AND COALESCE(OLD.type, 'user') = 'user' BEGIN UPDATE badge_stats SET messages = MAX(messages - 1, 0) WHERE user_id = OLD.user_id AND EXISTS (SELECT 1 FROM channels WHERE id = OLD.channel_id AND is_dm = 0); END;
CREATE TRIGGER badge_stats_like_ai AFTER INSERT ON forum_votes WHEN NEW.value = 1 BEGIN INSERT INTO badge_stats (user_id, forum_likes) SELECT m.user_id, 1 FROM messages m WHERE m.id = NEW.message_id AND m.user_id IS NOT NULL AND m.user_id <> NEW.user_id ON CONFLICT(user_id) DO UPDATE SET forum_likes = forum_likes + 1; END;
CREATE TRIGGER badge_stats_like_ad AFTER DELETE ON forum_votes WHEN OLD.value = 1 BEGIN UPDATE badge_stats SET forum_likes = MAX(forum_likes - 1, 0) WHERE user_id = (SELECT m.user_id FROM messages m WHERE m.id = OLD.message_id AND m.user_id <> OLD.user_id); END;
CREATE TRIGGER badge_stats_like_au AFTER UPDATE OF value ON forum_votes WHEN (OLD.value = 1) <> (NEW.value = 1) BEGIN INSERT INTO badge_stats (user_id, forum_likes) SELECT m.user_id, CASE WHEN NEW.value = 1 THEN 1 ELSE 0 END FROM messages m WHERE m.id = NEW.message_id AND m.user_id IS NOT NULL AND m.user_id <> NEW.user_id ON CONFLICT(user_id) DO UPDATE SET forum_likes = MAX(forum_likes + CASE WHEN NEW.value = 1 THEN 1 ELSE -1 END, 0); END;
CREATE INDEX idx_user_connections_provider ON user_connections(provider);
CREATE INDEX idx_listening_tokens_token ON listening_tokens(token);
CREATE TRIGGER messages_ai AFTER INSERT ON messages BEGIN INSERT INTO messages_fts(rowid, content) VALUES (new.id, new.content); END;
CREATE TRIGGER messages_ad AFTER DELETE ON messages BEGIN INSERT INTO messages_fts(messages_fts, rowid, content) VALUES ('delete', old.id, old.content); END;
CREATE TRIGGER messages_au AFTER UPDATE ON messages BEGIN INSERT INTO messages_fts(messages_fts, rowid, content) VALUES ('delete', old.id, old.content); INSERT INTO messages_fts(rowid, content) VALUES (new.id, new.content); END;
CREATE INDEX idx_msg_trans_msg ON message_translations(message_id);
INSERT INTO automod_domains (domain,mode,include_subdomains,note,added_by) VALUES
('youtube.com','allow',1,'Seeded default',NULL),
('youtu.be','allow',1,'Seeded default',NULL),
('twitch.tv','allow',1,'Seeded default',NULL),
('x.com','allow',1,'Seeded default',NULL),
('twitter.com','allow',1,'Seeded default',NULL),
('bsky.app','allow',1,'Seeded default',NULL),
('reddit.com','allow',1,'Seeded default',NULL),
('github.com','allow',1,'Seeded default',NULL),
('gitlab.com','allow',1,'Seeded default',NULL),
('stackoverflow.com','allow',1,'Seeded default',NULL),
('wikipedia.org','allow',1,'Seeded default',NULL),
('imgur.com','allow',1,'Seeded default',NULL),
('giphy.com','allow',1,'Seeded default',NULL),
('tenor.com','allow',1,'Seeded default',NULL),
('klipy.com','allow',1,'Seeded default',NULL),
('spotify.com','allow',1,'Seeded default',NULL),
('soundcloud.com','allow',1,'Seeded default',NULL),
('steamcommunity.com','allow',1,'Seeded default',NULL),
('steampowered.com','allow',1,'Seeded default',NULL),
('last.fm','allow',1,'Seeded default',NULL),
('archive.org','allow',1,'Seeded default',NULL),
('haven-app.com','allow',1,'Seeded default',NULL);
INSERT INTO server_settings (key,value) VALUES
('member_visibility','online'),
('member_list_needs_permission','false'),
('cleanup_enabled','false'),
('cleanup_max_age_days','0'),
('cleanup_max_size_mb','0'),
('cleanup_max_uploads_mb','0'),
('whitelist_enabled','false'),
('server_name',''),
('server_icon',''),
('permission_thresholds','{}'),
('server_code',''),
('default_join_channels',''),
('registration_token_enabled','false'),
('invites_bypass_registration_token','false'),
('registration_token',''),
('registration_captcha_enabled','false'),
('turnstile_site_key',''),
('turnstile_secret_key',''),
('registration_rate_limit_enabled','false'),
('registration_rate_limit_per_hour','20'),
('max_invite_uses','0'),
('max_upload_mb','25'),
('max_attachments','10'),
('max_tags_per_attachment','3'),
('max_tag_len','20'),
('automod_ai_enabled','false'),
('auto_translate_enabled','false'),
('auto_translate_default_lang','en'),
('auto_translate_provider','ollama'),
('auto_translate_endpoint',''),
('auto_translate_model',''),
('auto_translate_api_key',''),
('blocked_upload_extensions',''),
('max_poll_options','10'),
('max_message_chars','2000'),
('max_avatar_mb','2'),
('max_banner_mb','5'),
('max_sound_kb','1024'),
('max_emoji_kb','256'),
('max_sticker_kb','1024'),
('unicode_emoji_auto_update','false'),
('setup_wizard_complete','false'),
('update_banner_admin_only','false'),
('update_channel_early','false'),
('media_group_layout','grid'),
('allow_self_purge','false'),
('session_duration_days','0'),
('idle_signout_hours','0'),
('published_themes','[]'),
('admin_password_reset_enabled','false'),
('ios_latest_version',''),
('guests_enabled','false'),
('guest_channels',''),
('guests_allow_voice','true'),
('stun_urls',''),
('voice_ice_disabled','false'),
('turn_url',''),
('turn_username',''),
('turn_password',''),
('voice_force_relay','false'),
('automod_link_exempt_level','50'),
('automod_link_min_account_hours','24'),
('automod_new_account_post_minutes','0'),
('automod_escalation','{"windowHours":24,"warnAt":1,"muteAt":3,"muteMinutes":60,"banAt":0}'),
('automod_ban_ip','false'),
('audit_events_channel',''),
('fcm_enabled','true'),
('message_log_days','0'),
('bots_see_message_text','false'),
('fcm_hide_content','true'),
('fcm_hide_default_applied','true'),
('automod_seeded','true'),
('automod_haven_site_v4170','true'),
('automod_klipy_v4270','true'),
('automod_enabled','true'),
('automod_link_mode','allowlist'),
('automod_preview_allowlist_only','true'),
('automod_scan_edits','true'),
('automod_scan_dms','true'),
('automod_scan_profile','true'),
('automod_block_ip_urls','true'),
('automod_block_punycode','true'),
('automod_block_obfuscated','true'),
('media_proxy_enabled','true'),
('automod_defaults_v343','true'),
('self_dm_backfill_checked','1'),
('role_links_migrated','1'),
('perm_send_self_destruct','1'),
('admin_role_id','4'),
('admin_role_converted','1'),
('admin_role_perms_trimmed','1'),
('perm_split_manage_channel_settings','1'),
('perm_split_move_messages','1'),
('server_name_env_reclaim','1'),
('default_update_automod_escalation_2026_10','done'),
('import_authors_cleared','1'),
('privacy_sweep','{"done":true,"full":false}'),
('media_index_built','1');
INSERT INTO builtin_sticker_packs (pack_id,enabled) VALUES
('reactions',1),
('haven',1),
('gaming',1);
INSERT INTO roles (id,name,level,scope,color,auto_assign,link_channel_access,icon,max_upload_mb,parent_role_id,transparent,mentionable,show_on_profile,color2,color_shimmer) VALUES
(1,'Mod',50,'server','#3498db',0,0,NULL,NULL,NULL,0,1,1,NULL,0),
(2,'Channel Mod',25,'channel','#2ecc71',0,0,NULL,NULL,NULL,0,1,1,NULL,0),
(3,'Member',1,'server','#95a5a6',1,0,NULL,NULL,NULL,0,1,1,NULL,0),
(4,'Admin',99,'server','#e74c3c',0,0,NULL,NULL,NULL,0,1,1,NULL,0);
INSERT INTO role_permissions (role_id,permission,allowed) VALUES
(1,'edit_own_messages',1),
(1,'delete_own_messages',1),
(1,'send_self_destruct',1),
(1,'upload_files',1),
(1,'use_voice',1),
(1,'use_tts',1),
(1,'view_history',1),
(1,'view_channel_members',1),
(1,'delete_message',1),
(1,'delete_lower_messages',1),
(1,'move_messages',1),
(1,'pin_message',1),
(1,'archive_messages',1),
(1,'kick_user',1),
(1,'mute_user',1),
(1,'ban_user',1),
(1,'ban_ip',1),
(1,'rename_channel',1),
(1,'rename_sub_channel',1),
(1,'set_channel_topic',1),
(1,'manage_sub_channels',1),
(1,'manage_channel_settings',1),
(1,'create_channel',1),
(1,'create_temp_channel',1),
(1,'invite_users',1),
(1,'mention_everyone',1),
(1,'view_all_members',1),
(1,'manage_webhooks',1),
(1,'use_ferry',1),
(1,'manage_emojis',1),
(1,'manage_stickers',1),
(1,'manage_soundboard',1),
(1,'manage_music_queue',1),
(1,'manage_tags',1),
(1,'promote_user',1),
(1,'read_only_override',1),
(1,'view_audit_log',1),
(1,'manage_display_names',1),
(1,'highlight_messages',1),
(2,'kick_user',1),
(2,'mute_user',1),
(2,'delete_message',1),
(2,'pin_message',1),
(2,'manage_sub_channels',1),
(2,'rename_sub_channel',1),
(2,'delete_lower_messages',1),
(2,'move_messages',1),
(2,'upload_files',1),
(2,'use_voice',1),
(2,'view_history',1),
(2,'view_channel_members',1),
(2,'manage_music_queue',1),
(2,'delete_own_messages',1),
(2,'edit_own_messages',1),
(2,'send_self_destruct',1),
(3,'edit_own_messages',1),
(3,'delete_own_messages',1),
(3,'send_self_destruct',1),
(3,'upload_files',1),
(3,'use_voice',1),
(3,'use_tts',1),
(3,'view_history',1),
(3,'view_channel_members',1),
(4,'edit_own_messages',1),
(4,'delete_own_messages',1),
(4,'delete_message',1),
(4,'delete_lower_messages',1),
(4,'move_messages',1),
(4,'pin_message',1),
(4,'archive_messages',1),
(4,'kick_user',1),
(4,'mute_user',1),
(4,'ban_user',1),
(4,'ban_ip',1),
(4,'rename_channel',1),
(4,'rename_sub_channel',1),
(4,'set_channel_topic',1),
(4,'manage_sub_channels',1),
(4,'manage_channel_settings',1),
(4,'create_channel',1),
(4,'create_temp_channel',1),
(4,'invite_users',1),
(4,'upload_files',1),
(4,'use_voice',1),
(4,'use_tts',1),
(4,'send_self_destruct',1),
(4,'manage_webhooks',1),
(4,'manage_bots',1),
(4,'mention_everyone',1),
(4,'view_history',1),
(4,'use_ferry',1),
(4,'view_all_members',1),
(4,'view_channel_members',1),
(4,'manage_emojis',1),
(4,'manage_stickers',1),
(4,'manage_soundboard',1),
(4,'manage_music_queue',1),
(4,'manage_tags',1),
(4,'manage_badges',1),
(4,'promote_user',1),
(4,'read_only_override',1),
(4,'view_audit_log',1),
(4,'manage_display_names',1),
(4,'highlight_messages',1);
INSERT INTO badges (id,name,description,icon_type,icon,icon_key,kind,threshold,role_id,enabled,position,created_by) VALUES
(1,'One month','Has been a member for a month','builtin','sprout','builtin:sprout','account_age',30,NULL,0,0,NULL),
(2,'Six months','Has been a member for six months','builtin','clock','builtin:clock','account_age',180,NULL,0,1,NULL),
(3,'One year','Has been a member for a year','builtin','calendar','builtin:calendar','account_age',365,NULL,0,2,NULL),
(4,'Chatty','Posted 100 messages','builtin','chat','builtin:chat','messages',100,NULL,0,3,NULL),
(5,'Regular','Posted 1,000 messages','builtin','star','builtin:star','messages',1000,NULL,0,4,NULL);
INSERT INTO channel_types (id,name,icon,functions,position) VALUES
(1,'Voice only','🔊','{"text":0,"media":0,"reactions":1,"read_only":0,"voice":1,"streams":1,"music":1,"soundboard":1}',0),
(2,'Text only','💬','{"text":1,"media":1,"reactions":1,"read_only":0,"voice":0,"streams":0,"music":0,"soundboard":0}',1),
(3,'Announcements','📢','{"text":1,"media":1,"reactions":1,"read_only":1,"voice":0,"streams":0,"music":0,"soundboard":0}',2);
INSERT INTO server_settings (key,value) VALUES ('server_fingerprint',lower(hex(randomblob(16))));
