#import "ios_bridge.h"
#import <Security/Security.h>
#import <UserNotifications/UserNotifications.h>
#import <objc/runtime.h>
#if HV_FIREBASE
@import FirebaseCore;
@import FirebaseMessaging;
static BOOL g_cloud = NO;
#endif
static NSString *const kReply = @"com.havenapp.mobile.ACTION_NOTIF_REPLY";
static NSString *const kRead = @"com.havenapp.mobile.ACTION_NOTIF_MARK_READ";
static NSArray<NSString *> *g_words = nil;
static NSMutableArray<NSDictionary *> *g_errands = nil;
static NSDictionary *g_errand = nil;
NSString *hv_word(NSUInteger i, NSString *plain) { return i < g_words.count && g_words[i].length > 0 ? g_words[i] : plain; }
static NSString *hv_pick(NSDictionary *info, NSArray<NSString *> *keys) {
	for (NSString *k in keys) {
		id v = info[k];
		NSString *s = [v isKindOfClass:NSString.class] ? v : [v isKindOfClass:NSNumber.class] ? [v stringValue] : @"";
		if (s.length > 0) return s;
	}
	return @"";
}
static NSString *hv_address(NSDictionary *info) {
	NSString *code = hv_pick(info, @[@"code"]);
	if ([code containsString:@"?server="]) return code;
	NSString *room = hv_pick(info, @[@"channelCode", @"channel_code", @"code", @"channel"]);
	NSString *base = hv_pick(info, @[@"server_url", @"serverUrl", @"serverURL"]);
	while ([base hasSuffix:@"/"]) base = [base substringToIndex:base.length - 1];
	int root = hv_pick(info, @[@"thread_id", @"threadId", @"root_message_id", @"rootMessageId"]).intValue;
	int msg = hv_pick(info, @[@"message_id", @"messageId", @"msg_id", @"id"]).intValue;
	if (room.length == 0) return @"";
	return [NSString stringWithFormat:@"%@?server=%@%@%@", room, base, root > 0 ? [NSString stringWithFormat:@"&thread=%d", root] : @"", msg > 0 ? [NSString stringWithFormat:@"&message=%d", msg] : @""];
}
static NSString *hv_same_room(NSString *address) {
	NSRange at = [address rangeOfString:@"&"];
	return at.location == NSNotFound ? address : [address substringToIndex:at.location];
}
static void hv_categories(void) {
	UNTextInputNotificationAction *reply = [UNTextInputNotificationAction actionWithIdentifier:kReply title:hv_word(12, @"Reply") options:UNNotificationActionOptionNone textInputButtonTitle:hv_word(16, @"Send") textInputPlaceholder:hv_word(13, @"Reply…")];
	UNNotificationAction *read = [UNNotificationAction actionWithIdentifier:kRead title:hv_word(17, @"Mark read") options:UNNotificationActionOptionNone];
	UNNotificationCategory *full = [UNNotificationCategory categoryWithIdentifier:@"haven_messages" actions:@[reply, read] intentIdentifiers:@[@"INSendMessageIntent"] options:UNNotificationCategoryOptionNone];
	UNNotificationCategory *quiet = [UNNotificationCategory categoryWithIdentifier:@"haven_quiet" actions:@[read] intentIdentifiers:@[] options:UNNotificationCategoryOptionNone];
	[UNUserNotificationCenter.currentNotificationCenter setNotificationCategories:[NSSet setWithObjects:full, quiet, nil]];
}
static void hv_push_facts(BOOL asked) {
	[UNUserNotificationCenter.currentNotificationCenter getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *s) {
		BOOL yes = s.authorizationStatus == UNAuthorizationStatusAuthorized || s.authorizationStatus == UNAuthorizationStatusProvisional || s.authorizationStatus == UNAuthorizationStatusEphemeral;
		BOOL shown = s.alertSetting == UNNotificationSettingEnabled || s.lockScreenSetting == UNNotificationSettingEnabled || s.notificationCenterSetting == UNNotificationSettingEnabled;
		if (asked && s.authorizationStatus == UNAuthorizationStatusDenied) hv_write_str(@"notice-denied", @"1");
		hv_write_str(@"push-facts.txt", [NSString stringWithFormat:@"\n%@\n%@\nBanners=%d\nSounds=%d\nBadges=%d\n", yes ? @"granted" : s.authorizationStatus == UNAuthorizationStatusNotDetermined ? @"not asked" : @"denied", yes ? @"true" : @"false", shown, s.soundSetting == UNNotificationSettingEnabled, s.badgeSetting == UNNotificationSettingEnabled]);
	}];
}
static void hv_token(void) {
#if HV_FIREBASE
	if (!g_cloud) return;
	if (!FIRMessaging.messaging.APNSToken) { [UIApplication.sharedApplication registerForRemoteNotifications]; return; }
	[FIRMessaging.messaging tokenWithCompletion:^(NSString *t, NSError *e) { (void)e; if (t.length > 0) hv_write_str(@"fcm-token.txt", t); }];
#endif
}
static void hv_registered(id me, SEL cmd, UIApplication *app, NSData *token) {
	(void)me; (void)cmd; (void)app;
#if HV_FIREBASE
	if (g_cloud) { FIRMessaging.messaging.APNSToken = token; hv_token(); }
#else
	(void)token;
#endif
}
static void hv_unregistered(id me, SEL cmd, UIApplication *app, NSError *e) { (void)me; (void)cmd; (void)app; NSLog(@"push registration failed: %@", e.localizedDescription); }
void ios_push_hooks(void) {
	Class c = objc_getClass("SDLUIKitDelegate");
	if (!c) return;
	class_addMethod(c, @selector(application:didRegisterForRemoteNotificationsWithDeviceToken:), (IMP)hv_registered, "v@:@@");
	class_addMethod(c, @selector(application:didFailToRegisterForRemoteNotificationsWithError:), (IMP)hv_unregistered, "v@:@@");
}
static UNMutableNotificationContent *hv_content(NSString *title, NSString *body, NSDictionary *info) {
	UNMutableNotificationContent *c = [[UNMutableNotificationContent alloc] init];
	c.title = title.length > 0 ? title : @"Haven";
	c.body = body;
	c.threadIdentifier = @"com.havenapp.mobile.MESSAGES";
	c.userInfo = info ?: @{};
	return c;
}
static void hv_put_up(NSString *key, UNNotificationContent *c) { [UNUserNotificationCenter.currentNotificationCenter addNotificationRequest:[UNNotificationRequest requestWithIdentifier:key content:c trigger:nil] withCompletionHandler:nil]; }
static void hv_clear_badge(void) {
	if (@available(iOS 16.0, *)) [UNUserNotificationCenter.currentNotificationCenter setBadgeCount:0 withCompletionHandler:nil];
}
static int hv_part(NSString *address, NSString *key) {
	NSRange at = [address rangeOfString:key];
	return at.location == NSNotFound ? 0 : [address substringFromIndex:at.location + at.length].intValue;
}
static BOOL hv_goes(NSString *line, NSString *place) {
	if ([hv_same_room(place) caseInsensitiveCompare:hv_same_room(line)] != NSOrderedSame || [line containsString:@"&gone=bell="] || [line containsString:@"&call="]) return NO;
	int msg = hv_part(place, @"&message="), root = hv_part(place, @"&thread="), upto = hv_part(line, @"&gone=upto="), one = hv_part(line, @"&gone="), under = hv_part(line, @"&thread=");
	return upto > 0 ? root == 0 && msg <= upto : one > 0 ? msg == one : under == 0 || root == under;
}
static void hv_drop_room(NSString *line) {
	UNUserNotificationCenter *uc = UNUserNotificationCenter.currentNotificationCenter;
	[uc getDeliveredNotificationsWithCompletionHandler:^(NSArray<UNNotification *> *all) {
		NSMutableArray<NSString *> *gone = [NSMutableArray array];
		for (UNNotification *n in all) if (hv_goes(line, hv_address(n.request.content.userInfo))) [gone addObject:n.request.identifier];
		if (gone.count > 0) [uc removeDeliveredNotificationsWithIdentifiers:gone];
	}];
}
static void hv_next_errand(void) {
	if (g_errand || g_errands.count == 0) return;
	g_errand = g_errands.firstObject;
	[g_errands removeObjectAtIndex:0];
	hv_write_str(@"note-act", [NSString stringWithFormat:@"%@\n%@\n%@", g_errand[@"verb"], g_errand[@"address"], g_errand[@"text"]]);
	NSDictionary *mine = g_errand;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 21 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ if (g_errand == mine) hv_write_str(@"note-act-res", @"failed"); });
}
static void hv_errand_done(NSString *res) {
	BOOL ok = [res hasPrefix:@"sent"];
	NSDictionary *e = g_errand;
	g_errand = nil;
	if (!e) return;
	NSString *said = e[@"plain"], *address = e[@"address"];
	if ([e[@"verb"] isEqualToString:@"reply"]) {
		NSString *open = ok ? address : [NSString stringWithFormat:@"%@&draft=%@", address, e[@"text"]];
		NSString *body = ok ? [NSString stringWithFormat:@"%@: %@", hv_word(11, @"You"), said] : [res hasPrefix:@"unsure"] ? hv_word(19, @"This message may already be there. Check before you try again.") : hv_word(15, @"Couldn't send. Tap to open and finish your reply.");
		hv_put_up(e[@"key"], hv_content(e[@"title"], body, @{@"code": open}));
	}
	((void (^)(void))e[@"done"])();
	hv_next_errand();
}
@interface HvAlerts : NSObject <UNUserNotificationCenterDelegate>
@end
static HvAlerts *g_alerts = nil;
@implementation HvAlerts
- (void)woke:(NSNotification *)n { (void)n; setenv("HN_AWAY", "0", 1); hv_clear_badge(); hv_push_facts(NO); }
- (void)left:(NSNotification *)n { (void)n; setenv("HN_AWAY", "1", 1); }
- (void)userNotificationCenter:(UNUserNotificationCenter *)center willPresentNotification:(UNNotification *)n withCompletionHandler:(void (^)(UNNotificationPresentationOptions))done {
	(void)center;
	BOOL pushed = [n.request.trigger isKindOfClass:UNPushNotificationTrigger.class];
	done(pushed ? UNNotificationPresentationOptionNone : UNNotificationPresentationOptionBanner | UNNotificationPresentationOptionList | UNNotificationPresentationOptionBadge | UNNotificationPresentationOptionSound);
}
- (void)userNotificationCenter:(UNUserNotificationCenter *)center didReceiveNotificationResponse:(UNNotificationResponse *)r withCompletionHandler:(void (^)(void))done {
	(void)center;
	UNNotificationRequest *q = r.notification.request;
	NSString *address = hv_address(q.content.userInfo), *act = r.actionIdentifier;
	hv_clear_badge();
	BOOL reply = [act isEqualToString:kReply], read = [act isEqualToString:kRead];
	if (!reply && !read) {
		if (address.length > 0 && [act isEqualToString:UNNotificationDefaultActionIdentifier]) hv_write_str(@"incoming-link.txt", [@"haven://channel/" stringByAppendingString:address]);
		done();
		return;
	}
	if (read) hv_drop_room(hv_same_room(address));
	NSString *plain = [r isKindOfClass:UNTextInputNotificationResponse.class] ? [((UNTextInputNotificationResponse *)r).userText stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet] : @"";
	if (address.length == 0 || (reply && plain.length == 0)) { done(); return; }
	NSString *b64 = [[[[plain dataUsingEncoding:NSUTF8StringEncoding] base64EncodedStringWithOptions:0] stringByReplacingOccurrencesOfString:@"+" withString:@"-"] stringByReplacingOccurrencesOfString:@"/" withString:@"_"];
	b64 = [b64 stringByReplacingOccurrencesOfString:@"=" withString:@""];
	if (reply) hv_put_up(q.identifier, hv_content(q.content.title, [hv_word(14, @"Sending: %1$s") stringByReplacingOccurrencesOfString:@"%1$s" withString:plain], @{@"code": address}));
	UIApplication *app = UIApplication.sharedApplication;
	__block UIBackgroundTaskIdentifier task = UIBackgroundTaskInvalid;
	void (^end)(void) = ^{ if (task == UIBackgroundTaskInvalid) return; UIBackgroundTaskIdentifier t = task; task = UIBackgroundTaskInvalid; done(); [app endBackgroundTask:t]; };
	task = [app beginBackgroundTaskWithExpirationHandler:end];
	if (task == UIBackgroundTaskInvalid) done();
	[g_errands addObject:@{@"verb": reply ? @"reply" : @"read", @"address": address, @"text": b64, @"plain": plain, @"title": q.content.title ?: @"Haven", @"key": q.identifier, @"done": [end copy]}];
	hv_next_errand();
}
@end
static void hv_post(NSArray<NSString *> *v) {
	NSString *(^at)(NSUInteger) = ^NSString *(NSUInteger i) { return i < v.count ? v[i] : @""; };
	UNMutableNotificationContent *c = hv_content(at(0), at(1), at(2).length > 0 ? @{@"code": at(2)} : nil);
	c.sound = UNNotificationSound.defaultSound;
	c.interruptionLevel = UNNotificationInterruptionLevelTimeSensitive;
	c.categoryIdentifier = [at(8) isEqualToString:@"1"] ? @"haven_messages" : [at(2) containsString:@"&call=1"] ? @"" : @"haven_quiet";
	NSString *key = at(7).length > 0 ? at(7) : NSUUID.UUID.UUIDString;
	UNUserNotificationCenter *uc = UNUserNotificationCenter.currentNotificationCenter;
	[uc getDeliveredNotificationsWithCompletionHandler:^(NSArray<UNNotification *> *all) {
		for (UNNotification *n in all) if (at(2).length > 0 && [n.request.trigger isKindOfClass:UNPushNotificationTrigger.class] && [hv_address(n.request.content.userInfo) isEqualToString:at(2)]) return;
		hv_put_up(key, c);
	}];
}
static NSString *hv_hex(NSData *d) {
	NSMutableString *s = [NSMutableString string];
	const uint8_t *b = d.bytes;
	for (NSUInteger i = 0; i < d.length; i++) [s appendFormat:@"%02x", b[i]];
	return s;
}
void ios_push_key(void) {
	NSDictionary *item = @{(id)kSecClass: (id)kSecClassGenericPassword, (id)kSecAttrService: @"com.amniscient.haven.pushkey", (id)kSecAttrAccount: @"device", (id)kSecAttrAccessGroup: @"SMYWHJKC74.com.amniscient.haven.push"};
	NSMutableDictionary *ask = [item mutableCopy];
	ask[(id)kSecReturnData] = @YES;
	CFTypeRef out = NULL;
	OSStatus st = SecItemCopyMatching((__bridge CFDictionaryRef)ask, &out);
	NSData *have = CFBridgingRelease(out);
	if (st == errSecSuccess && have.length == 48) { setenv("HN_PUSH_KEY", hv_hex(have).UTF8String, 1); return; }
	if (st != errSecItemNotFound && st != errSecSuccess) return;
	NSDictionary *kind = @{(id)kSecAttrKeyType: (id)kSecAttrKeyTypeECSECPrimeRandom, (id)kSecAttrKeySizeInBits: @256};
	SecKeyRef key = SecKeyCreateRandomKey((__bridge CFDictionaryRef)kind, NULL);
	NSData *whole = key ? CFBridgingRelease(SecKeyCopyExternalRepresentation(key, NULL)) : nil;
	if (key) CFRelease(key);
	uint8_t auth[16];
	if (whole.length != 97 || SecRandomCopyBytes(kSecRandomDefault, sizeof auth, auth) != errSecSuccess) return;
	NSMutableData *made = [[whole subdataWithRange:NSMakeRange(65, 32)] mutableCopy];
	[made appendBytes:auth length:sizeof auth];
	NSMutableDictionary *add = [item mutableCopy];
	add[(id)kSecValueData] = made;
	add[(id)kSecAttrAccessible] = (id)kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly;
	SecItemDelete((__bridge CFDictionaryRef)item);
	if (SecItemAdd((__bridge CFDictionaryRef)add, NULL) == errSecSuccess) setenv("HN_PUSH_KEY", hv_hex(made).UTF8String, 1);
}
void hv_alerts_start(void) {
	g_errands = [NSMutableArray array];
	g_alerts = [[HvAlerts alloc] init];
	g_words = [[NSString stringWithContentsOfFile:[g_bdir stringByAppendingPathComponent:@"notice-words.txt"] encoding:NSUTF8StringEncoding error:nil] componentsSeparatedByString:@"\n"];
	UNUserNotificationCenter.currentNotificationCenter.delegate = g_alerts;
	hv_categories();
	NSNotificationCenter *nc = NSNotificationCenter.defaultCenter;
	[nc addObserver:g_alerts selector:@selector(woke:) name:UIApplicationWillEnterForegroundNotification object:nil];
	[nc addObserver:g_alerts selector:@selector(woke:) name:UIApplicationDidBecomeActiveNotification object:nil];
	[nc addObserver:g_alerts selector:@selector(left:) name:UIApplicationDidEnterBackgroundNotification object:nil];
#if HV_FIREBASE
	g_cloud = [NSBundle.mainBundle pathForResource:@"GoogleService-Info" ofType:@"plist"] != nil;
	if (g_cloud) [FIRApp configure];
#endif
}
void hv_alerts_poll(void) {
	NSString *note = hv_take(@"notify-req");
	if (note) hv_post([note componentsSeparatedByString:@"\n"]);
	NSString *seen = hv_take(@"seen-req");
	for (NSString *room in [seen componentsSeparatedByString:@"\n"]) if (room.length > 0) hv_drop_room(room);
	NSString *res = hv_take(@"note-act-res");
	if (res) hv_ui(^{ hv_errand_done(res); });
	static NSDate *stamp = nil;
	NSString *path = [g_bdir stringByAppendingPathComponent:@"notice-words.txt"];
	NSDate *now = [NSFileManager.defaultManager attributesOfItemAtPath:path error:nil].fileModificationDate;
	if (now && ![now isEqualToDate:stamp]) {
		stamp = now;
		NSArray<NSString *> *words = [[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil] componentsSeparatedByString:@"\n"];
		hv_ui(^{ g_words = words; hv_categories(); });
	}
	NSString *ask = hv_take(@"push-req");
	if ([ask hasPrefix:@"facts"]) hv_push_facts(NO);
	if ([ask hasPrefix:@"token"]) hv_ui(^{ hv_token(); });
	if ([ask hasPrefix:@"permit"]) [UNUserNotificationCenter.currentNotificationCenter requestAuthorizationWithOptions:UNAuthorizationOptionAlert | UNAuthorizationOptionBadge | UNAuthorizationOptionSound completionHandler:^(BOOL yes, NSError *e) {
		(void)e;
		dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.4 * NSEC_PER_SEC)), dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{ hv_push_facts(YES); });
		if (yes) hv_ui(^{ [UIApplication.sharedApplication registerForRemoteNotifications]; });
	}];
}
