#import <UIKit/UIKit.h>
#import <CoreText/CoreText.h>
#import <ImageIO/ImageIO.h>
#import <AVKit/AVKit.h>
#import <AVFoundation/AVFoundation.h>
#import <CFNetwork/CFNetwork.h>
#import <LocalAuthentication/LocalAuthentication.h>
#import <Network/Network.h>
#import <Photos/Photos.h>
#import <PhotosUI/PhotosUI.h>
#import <Security/Security.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <UserNotifications/UserNotifications.h>
#import <WebKit/WebKit.h>
#import <sys/sysctl.h>
#import <sys/utsname.h>
#import <stdint.h>
#import <stdbool.h>
#import <stdlib.h>
#import <stdio.h>
#import <string.h>
#import <unistd.h>
typedef struct { uint32_t type; uint32_t reserved; uint64_t timestamp; uint32_t windowID; float x; float y; const char *source; const char *data; } hv_drop_ev;
extern bool SDL_AddEventWatch(bool (*filter)(void *, void *), void *userdata);
static NSString *g_bdir = nil;
static NSString *g_af_last = @"none";
static UITextField *g_af_user = nil;
static UITextField *g_af_pass = nil;
static BOOL g_notif_asked = NO;
static void hv_write_str(NSString *name, NSString *val) {
	if (!g_bdir) return;
	NSString *p = [g_bdir stringByAppendingPathComponent:name];
	NSString *tmp = [p stringByAppendingString:@".tmp"];
	[[val dataUsingEncoding:NSUTF8StringEncoding] writeToFile:tmp atomically:NO];
	rename(tmp.UTF8String, p.UTF8String);
}
static UIWindow *hv_key_window(void) {
	for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) {
		if (![sc isKindOfClass:[UIWindowScene class]]) continue;
		UIWindowScene *ws = (UIWindowScene *)sc;
		for (UIWindow *w in ws.windows) { if (w.isKeyWindow) return w; }
		if (ws.windows.count > 0) return ws.windows.firstObject;
	}
	return nil;
}
static UIViewController *hv_top_vc(void) {
	UIWindow *w = hv_key_window();
	UIViewController *vc = w.rootViewController;
	while (vc.presentedViewController) vc = vc.presentedViewController;
	return vc;
}
static NSString *hv_copy_url(NSURL *u, NSString *prefix) {
	if (!u || !g_bdir) return @"";
	BOOL sec = [u startAccessingSecurityScopedResource];
	NSString *raw = u.lastPathComponent.length > 0 ? u.lastPathComponent : @"file";
	NSCharacterSet *bad = [[NSCharacterSet characterSetWithCharactersInString:@"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-"] invertedSet];
	NSString *safe = [[raw componentsSeparatedByCharactersInSet:bad] componentsJoinedByString:@"_"];
	if (safe.length == 0) safe = @"file";
	NSString *dst = [g_bdir stringByAppendingPathComponent:[NSString stringWithFormat:@"%@%@", prefix, safe]];
	[[NSFileManager defaultManager] removeItemAtPath:dst error:nil];
	NSError *err = nil;
	BOOL ok = [[NSFileManager defaultManager] copyItemAtPath:u.path toPath:dst error:&err];
	if (sec) [u stopAccessingSecurityScopedResource];
	return ok ? dst : @"";
}
static bool hv_drop_watch(void *ud, void *evp) {
	(void)ud;
	hv_drop_ev *ev = (hv_drop_ev *)evp;
	if (!ev || ev->type != 0x1000 || !ev->data || !ev->data[0]) return true;
	NSString *s = [NSString stringWithUTF8String:ev->data];
	if (!s) return true;
	if ([s hasPrefix:@"haven://"] || [s hasPrefix:@"http://"] || [s hasPrefix:@"https://"]) hv_write_str(@"incoming-link.txt", s);
	else hv_write_str(@"incoming-share.txt", [@"file\n" stringByAppendingString:s]);
	return true;
}
@interface HvBridge : NSObject <UIDocumentPickerDelegate, PHPickerViewControllerDelegate, UIAdaptivePresentationControllerDelegate, UNUserNotificationCenterDelegate>
@property (nonatomic, assign) BOOL pickMany;
@property (nonatomic, assign) BOOL pickDone;
@end
static HvBridge *g_bridge = nil;
static UIColor *hv_color(NSString *s) {
	unsigned v = 0;
	[[NSScanner scannerWithString:[s stringByReplacingOccurrencesOfString:@"#" withString:@""]] scanHexInt:&v];
	return [UIColor colorWithRed:((v >> 16) & 255) / 255.0 green:((v >> 8) & 255) / 255.0 blue:(v & 255) / 255.0 alpha:1.0];
}
@interface HvHuman : UIViewController <WKUIDelegate, UIAdaptivePresentationControllerDelegate>
@property (nonatomic, copy) NSArray<NSString *> *asked;
@property (nonatomic, assign) BOOL answered;
@end
@implementation HvHuman
- (void)answer:(NSString *)t {
	if (self.answered) return;
	self.answered = YES;
	hv_write_str(@"captcha-res", t);
	[self.navigationController dismissViewControllerAnimated:YES completion:nil];
}
- (void)leave { [self answer:@""]; }
- (void)presentationControllerDidDismiss:(UIPresentationController *)c { (void)c; [self answer:@""]; }
- (void)webView:(WKWebView *)w runJavaScriptTextInputPanelWithPrompt:(NSString *)p defaultText:(NSString *)t initiatedByFrame:(WKFrameInfo *)f completionHandler:(void (^)(NSString *))done {
	(void)w; (void)f;
	done(nil);
	if ([p isEqualToString:@"haven-captcha"] && t.length > 0) [self answer:t];
}
- (void)viewDidLoad {
	[super viewDidLoad];
	self.view.backgroundColor = hv_color(self.asked[6]);
	self.overrideUserInterfaceStyle = [self.asked[2] isEqualToString:@"light"] ? UIUserInterfaceStyleLight : UIUserInterfaceStyleDark;
	self.title = self.asked[3];
	self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:self.asked[4] style:UIBarButtonItemStylePlain target:self action:@selector(leave)];
	self.navigationItem.leftBarButtonItem.tintColor = hv_color(self.asked[7]);
	UILabel *note = [[UILabel alloc] init];
	note.text = self.asked[5];
	note.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
	note.textColor = UIColor.secondaryLabelColor;
	note.textAlignment = NSTextAlignmentCenter;
	note.numberOfLines = 0;
	WKWebView *web = [[WKWebView alloc] initWithFrame:CGRectZero configuration:[[WKWebViewConfiguration alloc] init]];
	web.opaque = NO;
	web.backgroundColor = UIColor.clearColor;
	web.scrollView.scrollEnabled = NO;
	web.UIDelegate = self;
	UIStackView *rows = [[UIStackView alloc] initWithArrangedSubviews:@[note, web]];
	rows.axis = UILayoutConstraintAxisVertical;
	rows.spacing = 14.0;
	rows.translatesAutoresizingMaskIntoConstraints = NO;
	[self.view addSubview:rows];
	UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
	[NSLayoutConstraint activateConstraints:@[[rows.topAnchor constraintEqualToAnchor:safe.topAnchor constant:21.0], [rows.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:21.0], [rows.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-21.0], [web.heightAnchor constraintEqualToConstant:107.0]]];
	[web loadHTMLString:self.asked[8] baseURL:[NSURL URLWithString:self.asked[0]]];
}
@end
static NSString *hv_yes(BOOL v) { return v ? @"true" : @"false"; }
static NSString *hv_sysctl(const char *name) {
	size_t n = 0;
	if (sysctlbyname(name, NULL, &n, NULL, 0) != 0 || n == 0) return @"";
	NSMutableData *d = [NSMutableData dataWithLength:n + 1];
	return sysctlbyname(name, d.mutableBytes, &n, NULL, 0) == 0 ? [NSString stringWithUTF8String:d.bytes] ?: @"" : @"";
}
static NSString *hv_proxy(NSDictionary *d) {
	return [d[@"ProxyAutoConfigEnable"] intValue] == 1 ? [NSString stringWithFormat:@"auto-config %@", d[@"ProxyAutoConfigURLString"] ?: @"?"] : [d[@"ProxyAutoDiscoveryEnable"] intValue] == 1 ? @"automatic (WPAD)" : [d[@"HTTPEnable"] intValue] == 1 ? [NSString stringWithFormat:@"%@:%@", d[@"HTTPProxy"] ?: @"?", d[@"HTTPPort"] ?: @0] : [d[@"HTTPSEnable"] intValue] == 1 ? [NSString stringWithFormat:@"%@:%@", d[@"HTTPSProxy"] ?: @"?", d[@"HTTPSPort"] ?: @0] : @"";
}
static void hv_facts(void) {
	NSMutableArray<NSString *> *o = [NSMutableArray array];
	NSDictionary *info = NSBundle.mainBundle.infoDictionary, *env = NSProcessInfo.processInfo.environment;
	UIDevice *dev = UIDevice.currentDevice;
	NSString *sim = env[@"SIMULATOR_MODEL_IDENTIFIER"];
	struct utsname sys;
	uname(&sys);
	NSString *model = sim ?: [NSString stringWithUTF8String:sys.machine] ?: @"iPhone";
	NSDictionary *ps = CFBridgingRelease(CFNetworkCopySystemProxySettings());
	BOOL tunnel = NO;
	for (NSString *k in [ps[@"__SCOPED__"] allKeys]) for (NSString *m in @[@"tap", @"tun", @"utun", @"ppp", @"ipsec"]) if ([k.lowercaseString hasPrefix:m]) tunnel = YES;
	[o addObject:@"os=iOS"];
	[o addObject:[NSString stringWithFormat:@"code=%@", info[@"CFBundleVersion"] ?: @""]];
	[o addObject:[NSString stringWithFormat:@"install=%@", [NSBundle.mainBundle.appStoreReceiptURL.lastPathComponent isEqualToString:@"sandboxReceipt"] ? @"testflight" : @"appstore"]];
	[o addObject:[NSString stringWithFormat:@"vpn=%@", hv_yes(tunnel)]];
	[o addObject:[NSString stringWithFormat:@"proxy=%@", hv_proxy(ps)]];
	[o addObject:@"device:Maker: Apple"];
	[o addObject:[NSString stringWithFormat:@"device:Model: %@ (%@)", model, dev.model]];
	[o addObject:[NSString stringWithFormat:@"device:OS: %@ %@ (%@)", dev.systemName, dev.systemVersion, hv_sysctl("kern.osversion")]];
	[o addObject:[NSString stringWithFormat:@"device:CPU: arm64, %lu cores", (unsigned long)NSProcessInfo.processInfo.processorCount]];
	[o addObject:[NSString stringWithFormat:@"device:RAM: about %.0f GB", NSProcessInfo.processInfo.physicalMemory / 1073741824.0]];
	[o addObject:[NSString stringWithFormat:@"device:WebView: system WebKit (%@ %@)", dev.systemName, dev.systemVersion]];
	if (sim) [o addObject:@"device:Simulator: yes"];
	NSInteger bg = UIApplication.sharedApplication.backgroundRefreshStatus;
	[o addObject:[NSString stringWithFormat:@"settings:Background App Refresh: %@", bg == UIBackgroundRefreshStatusAvailable ? @"on" : bg == UIBackgroundRefreshStatusDenied ? @"off" : @"restricted"]];
	[o addObject:[NSString stringWithFormat:@"settings:Low Power Mode: %@", NSProcessInfo.processInfo.lowPowerModeEnabled ? @"on" : @"off"]];
	dispatch_queue_t q = dispatch_queue_create("haven.facts", DISPATCH_QUEUE_SERIAL);
	nw_path_monitor_t mon = nw_path_monitor_create();
	__block BOOL once = NO;
	nw_path_monitor_set_queue(mon, q);
	nw_path_monitor_set_update_handler(mon, ^(nw_path_t p) {
		if (once) return;
		once = YES;
		nw_path_status_t st = nw_path_get_status(p);
		BOOL off = st == nw_path_status_unsatisfied || st == nw_path_status_invalid;
		BOOL wifi = nw_path_uses_interface_type(p, nw_interface_type_wifi);
		NSMutableArray<NSString *> *ways = [NSMutableArray array];
		nw_path_enumerate_interfaces(p, ^bool(nw_interface_t it) { [ways addObject:[NSString stringWithUTF8String:nw_interface_get_name(it)] ?: @"?"]; return true; });
		[o addObject:[NSString stringWithFormat:@"net=%@", off ? @"none" : wifi ? @"Wi-Fi" : nw_path_uses_interface_type(p, nw_interface_type_cellular) ? @"mobile data" : nw_path_uses_interface_type(p, nw_interface_type_wired) ? @"Ethernet" : @"network"]];
		[o addObject:[NSString stringWithFormat:@"validated=%@", hv_yes(st == nw_path_status_satisfied)]];
		[o addObject:[NSString stringWithFormat:@"v4=%@", hv_yes(nw_path_has_ipv4(p))]];
		[o addObject:[NSString stringWithFormat:@"v6=%@", hv_yes(nw_path_has_ipv6(p))]];
		[o addObject:[NSString stringWithFormat:@"saver=%@", hv_yes(nw_path_is_constrained(p))]];
		[o addObject:[NSString stringWithFormat:@"metered=%@", hv_yes(nw_path_is_expensive(p))]];
		[o addObject:[NSString stringWithFormat:@"link=interfaces %@ dns=%@", [ways componentsJoinedByString:@", "], hv_yes(nw_path_has_dns(p))]];
		nw_path_monitor_cancel(mon);
		void (^done)(BOOL) = ^(BOOL portal) { [o addObject:[NSString stringWithFormat:@"captive=%@", hv_yes(portal)]]; hv_write_str(@"info-res", [o componentsJoinedByString:@"\n"]); };
		if (off) { done(NO); return; }
		NSURLSessionConfiguration *cfg = NSURLSessionConfiguration.ephemeralSessionConfiguration;
		cfg.timeoutIntervalForRequest = 3.0;
		cfg.timeoutIntervalForResource = 3.0;
		NSURLSession *s = [NSURLSession sessionWithConfiguration:cfg];
		[[s dataTaskWithURL:[NSURL URLWithString:@"http://captive.apple.com/hotspot-detect.html"] completionHandler:^(NSData *d, NSURLResponse *r, NSError *e) { (void)r; NSString *body = d ? [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding] : nil; dispatch_async(q, ^{ done(!e && ![body ?: @"" containsString:@"Success"]); }); }] resume];
		[s finishTasksAndInvalidate];
	});
	nw_path_monitor_start(mon);
}
@implementation HvBridge
- (void)finishPick:(NSString *)lines {
	if (self.pickDone) return;
	self.pickDone = YES;
	hv_write_str(@"pick", lines ?: @"");
	hv_write_str(@"pick.ok", @"1");
}
- (void)onKbChange:(NSNotification *)n {
	CGRect endR = [n.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
	UIWindow *w = hv_key_window();
	if (!w) return;
	CGRect inW = [w convertRect:endR fromWindow:nil];
	CGFloat ov = CGRectGetHeight(w.bounds) - CGRectGetMinY(inW) - w.safeAreaInsets.bottom;
	if (ov < 0.0) ov = 0.0;
	char buf[32];
	snprintf(buf, sizeof buf, "%.1f", (double)ov);
	setenv("HN_KB", buf, 1);
}
- (void)onKbHide:(NSNotification *)n {
	(void)n;
	setenv("HN_KB", "0", 1);
}
- (void)onAfEdit:(UITextField *)tf {
	(void)tf;
	NSString *u = g_af_user.text ?: @"";
	NSString *p = g_af_pass.text ?: @"";
	if (u.length == 0 && p.length == 0) return;
	NSString *bu = [[u dataUsingEncoding:NSUTF8StringEncoding] base64EncodedStringWithOptions:0];
	NSString *bp = [[p dataUsingEncoding:NSUTF8StringEncoding] base64EncodedStringWithOptions:0];
	hv_write_str(@"af-fill.txt", [NSString stringWithFormat:@"%@\n%@", bu, bp]);
	g_af_user.text = @"";
	g_af_pass.text = @"";
}
- (void)presentPicker:(BOOL)many {
	UIViewController *vc = hv_top_vc();
	if (!vc) { [self finishPick:@""]; return; }
	self.pickMany = many;
	self.pickDone = NO;
	UIAlertController *ac = [UIAlertController alertControllerWithTitle:nil message:nil preferredStyle:UIAlertControllerStyleActionSheet];
	[ac addAction:[UIAlertAction actionWithTitle:@"Photo Library" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
		(void)a;
		PHPickerConfiguration *cfg = [[PHPickerConfiguration alloc] init];
		cfg.selectionLimit = many ? 5 : 1;
		cfg.filter = [PHPickerFilter anyFilterMatchingSubfilters:@[[PHPickerFilter imagesFilter], [PHPickerFilter videosFilter]]];
		PHPickerViewController *pp = [[PHPickerViewController alloc] initWithConfiguration:cfg];
		pp.delegate = self;
		pp.presentationController.delegate = self;
		[vc presentViewController:pp animated:YES completion:nil];
	}]];
	[ac addAction:[UIAlertAction actionWithTitle:@"Browse Files" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
		(void)a;
		UIDocumentPickerViewController *dp = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeItem] asCopy:YES];
		dp.allowsMultipleSelection = many;
		dp.delegate = self;
		dp.presentationController.delegate = self;
		[vc presentViewController:dp animated:YES completion:nil];
	}]];
	[ac addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:^(UIAlertAction *a) {
		(void)a;
		[self finishPick:@""];
	}]];
	if (ac.popoverPresentationController) {
		ac.popoverPresentationController.sourceView = vc.view;
		ac.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(vc.view.bounds), CGRectGetMaxY(vc.view.bounds) - 48.0, 1.0, 1.0);
	}
	[vc presentViewController:ac animated:YES completion:nil];
}
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
	(void)controller;
	NSMutableString *sb = [NSMutableString string];
	for (NSURL *u in urls) {
		NSString *p = hv_copy_url(u, @"picked-");
		if (p.length > 0) [sb appendFormat:@"%@\n", p];
	}
	[self finishPick:sb];
}
- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller {
	(void)controller;
	[self finishPick:@""];
}
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
	[picker dismissViewControllerAnimated:YES completion:nil];
	if (results.count == 0) { [self finishPick:@""]; return; }
	dispatch_group_t grp = dispatch_group_create();
	NSMutableArray<NSString *> *paths = [NSMutableArray array];
	for (PHPickerResult *r in results) {
		NSItemProvider *ip = r.itemProvider;
		NSString *tid = ip.registeredTypeIdentifiers.firstObject ?: UTTypeImage.identifier;
		dispatch_group_enter(grp);
		[ip loadFileRepresentationForTypeIdentifier:tid completionHandler:^(NSURL *url, NSError *err) {
			(void)err;
			if (url) {
				NSString *p = hv_copy_url(url, @"picked-");
				if (p.length > 0) @synchronized(paths) { [paths addObject:p]; }
			}
			dispatch_group_leave(grp);
		}];
	}
	dispatch_group_notify(grp, dispatch_get_main_queue(), ^{
		[self finishPick:[paths componentsJoinedByString:@"\n"]];
	});
}
- (void)presentationControllerDidDismiss:(UIPresentationController *)pc {
	(void)pc;
	[self finishPick:@""];
}
- (void)userNotificationCenter:(UNUserNotificationCenter *)center willPresentNotification:(UNNotification *)notification withCompletionHandler:(void (^)(UNNotificationPresentationOptions))completionHandler {
	(void)center; (void)notification;
	completionHandler(UNNotificationPresentationOptionBanner | UNNotificationPresentationOptionSound);
}
- (void)userNotificationCenter:(UNUserNotificationCenter *)center didReceiveNotificationResponse:(UNNotificationResponse *)response withCompletionHandler:(void (^)(void))completionHandler {
	(void)center;
	NSString *code = response.notification.request.content.userInfo[@"code"];
	if (code.length > 0) hv_write_str(@"incoming-link.txt", [@"haven://channel/" stringByAppendingString:code]);
	completionHandler();
}
@end
static void hv_ensure_af(void) {
	UIWindow *w = hv_key_window();
	if (!w || g_af_user) return;
	g_af_user = [[UITextField alloc] initWithFrame:CGRectMake(0, 0, 1, 1)];
	g_af_pass = [[UITextField alloc] initWithFrame:CGRectMake(0, 0, 1, 1)];
	g_af_user.alpha = 0.01; g_af_pass.alpha = 0.01;
	g_af_user.userInteractionEnabled = NO; g_af_pass.userInteractionEnabled = NO;
	g_af_user.textContentType = UITextContentTypeUsername;
	g_af_pass.textContentType = UITextContentTypePassword;
	g_af_pass.secureTextEntry = YES;
	[g_af_user addTarget:g_bridge action:@selector(onAfEdit:) forControlEvents:UIControlEventEditingChanged];
	[g_af_pass addTarget:g_bridge action:@selector(onAfEdit:) forControlEvents:UIControlEventEditingChanged];
	[w addSubview:g_af_user];
	[w addSubview:g_af_pass];
}
void ios_vault_init(void) {
	NSString *svc = @"com.havenapp.helium.vault";
	NSString *acc = @"master_key_v1";
	NSDictionary *q = @{
		(__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
		(__bridge id)kSecAttrService: svc,
		(__bridge id)kSecAttrAccount: acc,
		(__bridge id)kSecReturnData: @YES,
		(__bridge id)kSecMatchLimit: (__bridge id)kSecMatchLimitOne
	};
	CFTypeRef out = NULL;
	OSStatus st = SecItemCopyMatching((__bridge CFDictionaryRef)q, &out);
	unsigned char raw[32];
	BOOL have = NO;
	if (st == errSecSuccess && out != NULL) {
		NSData *d = (__bridge_transfer NSData *)out;
		if (d.length == 32) { memcpy(raw, d.bytes, 32); have = YES; }
	}
	if (!have) {
		if (SecRandomCopyBytes(kSecRandomDefault, 32, raw) != errSecSuccess) return;
		NSDictionary *del = @{
			(__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
			(__bridge id)kSecAttrService: svc,
			(__bridge id)kSecAttrAccount: acc
		};
		SecItemDelete((__bridge CFDictionaryRef)del);
		NSData *nd = [NSData dataWithBytes:raw length:32];
		NSDictionary *add = @{
			(__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
			(__bridge id)kSecAttrService: svc,
			(__bridge id)kSecAttrAccount: acc,
			(__bridge id)kSecValueData: nd,
			(__bridge id)kSecAttrAccessible: (__bridge id)kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
		};
		if (SecItemAdd((__bridge CFDictionaryRef)add, NULL) != errSecSuccess) { memset_s(raw, 32, 0, 32); return; }
	}
	static const char dg[] = "0123456789abcdef";
	char hex[65];
	for (int i = 0; i < 32; i++) {
		hex[i * 2] = dg[(raw[i] >> 4) & 15];
		hex[i * 2 + 1] = dg[raw[i] & 15];
	}
	hex[64] = '\0';
	setenv("HN_VAULT_KEY", hex, 1);
	memset_s(raw, 32, 0, 32);
	memset_s(hex, 65, 0, 65);
}
void ios_bridge_start(const char *dir) {
	if (!dir || !dir[0]) return;
	g_bdir = [NSString stringWithUTF8String:dir];
	NSString *tongue = [NSLocale preferredLanguages].firstObject;
	if (tongue.length > 0) setenv("HAVEN_LANG", tongue.UTF8String, 1);
	setenv("HN_KB", "0", 1);
	dispatch_async(dispatch_get_main_queue(), ^{
		g_bridge = [[HvBridge alloc] init];
		NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
		[nc addObserver:g_bridge selector:@selector(onKbChange:) name:UIKeyboardWillChangeFrameNotification object:nil];
		[nc addObserver:g_bridge selector:@selector(onKbHide:) name:UIKeyboardWillHideNotification object:nil];
		UNUserNotificationCenter.currentNotificationCenter.delegate = g_bridge;
		SDL_AddEventWatch(hv_drop_watch, NULL);
	});
}
static void hv_glyph(NSString *text, size_t n, NSString *path) {
	uint8_t *px = calloc(n * n, 4);
	CGColorSpaceRef cs = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
	CGContextRef c = px ? CGBitmapContextCreate(px, n, n, 8, n * 4, cs, (CGBitmapInfo)kCGImageAlphaPremultipliedLast) : NULL;
	CGColorSpaceRelease(cs);
	if (!c) { free(px); return; }
	NSAttributedString *s = [[NSAttributedString alloc] initWithString:text attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:n]}];
	CTLineRef line = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)s);
	CGRect b = CTLineGetImageBounds(line, c);
	if (b.size.width > 0 && b.size.height > 0) {
		CGFloat k = 0.94 * n / MAX(b.size.width, b.size.height);
		CGContextTranslateCTM(c, n * 0.5, n * 0.5);
		CGContextScaleCTM(c, k, k);
		CGContextSetTextPosition(c, -CGRectGetMidX(b), -CGRectGetMidY(b));
		CTLineDraw(line, c);
	}
	CFRelease(line);
	CGContextRelease(c);
	for (size_t i = 0; i < n * n; i++) {
		uint8_t *p = px + i * 4;
		if (p[3]) for (int j = 0; j < 3; j++) p[j] = (uint8_t)MIN(255, (p[j] * 255 + p[3] / 2) / p[3]);
	}
	[[NSData dataWithBytesNoCopy:px length:n * n * 4 freeWhenDone:YES] writeToFile:path atomically:YES];
}
static void hv_glyphs(NSString *body, NSString *root) {
	[NSFileManager.defaultManager createDirectoryAtPath:root withIntermediateDirectories:YES attributes:nil error:nil];
	for (NSString *row in [body componentsSeparatedByString:@"\n"]) {
		NSArray<NSString *> *p = [row componentsSeparatedByString:@" "];
		int cp = p.count > 1 ? p[0].intValue : 0;
		int n = p.count > 1 ? p[1].intValue : 0;
		if (cp < 128 || n < 7 || n > 512) continue;
		uint32_t v[2] = {CFSwapInt32HostToLittle((uint32_t)cp), CFSwapInt32HostToLittle(0xFE0F)};
		NSString *text = p.count > 2 && p[2].length > 0 ? p[2] : [[NSString alloc] initWithBytes:v length:cp > 0xFFFF ? 4 : 8 encoding:NSUTF32LittleEndianStringEncoding];
		if (text.length > 0) @autoreleasepool { hv_glyph(text, (size_t)n, [root stringByAppendingPathComponent:[NSString stringWithFormat:@"%d-%d.rgba", cp, n]]); }
	}
}
static void hv_put(NSMutableData *out, int v) {
	uint32_t b = CFSwapInt32HostToBig((uint32_t)v);
	[out appendBytes:&b length:4];
}
static void hv_letter(NSString *text, int px, BOOL strong, NSMutableData *out) {
	CGColorSpaceRef cs = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
	NSAttributedString *s = [[NSAttributedString alloc] initWithString:text attributes:@{NSFontAttributeName: strong ? [UIFont boldSystemFontOfSize:px] : [UIFont systemFontOfSize:px], (id)kCTForegroundColorAttributeName: (id)UIColor.whiteColor.CGColor}];
	CTLineRef line = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)s);
	uint8_t spot[4] = {0};
	CGContextRef probe = CGBitmapContextCreate(spot, 1, 1, 8, 4, cs, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
	CGRect b = probe ? CTLineGetImageBounds(line, probe) : CGRectZero;
	CGContextRelease(probe);
	BOOL blank = CGRectIsNull(b) || CGRectIsInfinite(b) || b.size.width <= 0 || b.size.height <= 0;
	int x0 = blank ? 0 : (int)floor(CGRectGetMinX(b)) - 1, y0 = blank ? 0 : (int)floor(CGRectGetMinY(b)) - 1;
	int w = blank ? 0 : (int)ceil(CGRectGetMaxX(b)) + 1 - x0, h = blank ? 0 : (int)ceil(CGRectGetMaxY(b)) + 1 - y0;
	if (w > 2048 || h > 2048) w = h = 0;
	NSMutableData *pix = [NSMutableData dataWithLength:(size_t)w * h * 4];
	CGContextRef c = w * h > 0 ? CGBitmapContextCreate(pix.mutableBytes, w, h, 8, w * 4, cs, (CGBitmapInfo)kCGImageAlphaPremultipliedLast) : NULL;
	if (c) {
		CGContextSetTextPosition(c, -x0, -y0);
		CTLineDraw(line, c);
		CGContextRelease(c);
	}
	uint8_t *p = pix.mutableBytes;
	for (size_t i = 0; i < pix.length; i += 4) if (p[i + 3]) for (int j = 0; j < 3; j++) p[i + j] = (uint8_t)MIN(255, (p[i + j] * 255 + p[i + 3] / 2) / p[i + 3]);
	hv_put(out, w); hv_put(out, h); hv_put(out, x0); hv_put(out, h + y0);
	hv_put(out, (int)lround(CTLineGetTypographicBounds(line, NULL, NULL, NULL) * 64));
	[out appendData:pix];
	CFRelease(line);
	CGColorSpaceRelease(cs);
}
static void hv_letters(NSString *body, NSString *path) {
	NSMutableData *out = [NSMutableData data];
	for (NSString *row in [body componentsSeparatedByString:@"\n"]) @autoreleasepool {
		NSRange a = [row rangeOfString:@" "];
		NSUInteger from = a.location == NSNotFound ? row.length : a.location + 3;
		if (from >= row.length) { for (int i = 0; i < 5; i++) hv_put(out, 0); continue; }
		hv_letter([row substringFromIndex:from], MAX(1, row.intValue), [row characterAtIndex:a.location + 1] == '1', out);
	}
	[out writeToFile:path atomically:YES];
}
void ios_bridge_poll(void) {
	if (!g_bdir) return;
	NSFileManager *fm = [NSFileManager defaultManager];
	NSString *pvp = [g_bdir stringByAppendingPathComponent:@"play-video"];
	if ([fm fileExistsAtPath:pvp]) {
		NSString *u = [[NSString stringWithContentsOfFile:pvp encoding:NSUTF8StringEncoding error:nil] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
		[fm removeItemAtPath:pvp error:nil];
		if ([u hasPrefix:@"http://"] || [u hasPrefix:@"https://"]) {
			dispatch_async(dispatch_get_main_queue(), ^{
				UIViewController *vc = hv_top_vc();
				NSURL *url = [NSURL URLWithString:u];
				if (!vc || !url) return;
				AVPlayerViewController *pc = [[AVPlayerViewController alloc] init];
				pc.player = [AVPlayer playerWithURL:url];
				pc.allowsPictureInPicturePlayback = YES;
				[vc presentViewController:pc animated:YES completion:^{ [pc.player play]; }];
			});
		}
	}
	NSString *pipp = [g_bdir stringByAppendingPathComponent:@"pip-req"];
	if ([fm fileExistsAtPath:pipp]) [fm removeItemAtPath:pipp error:nil];
	NSString *aup = [g_bdir stringByAppendingPathComponent:@"auth-req"];
	if ([fm fileExistsAtPath:aup]) {
		[fm removeItemAtPath:aup error:nil];
		dispatch_async(dispatch_get_main_queue(), ^{
			LAContext *ctx = [[LAContext alloc] init];
			NSError *err = nil;
			if ([ctx canEvaluatePolicy:LAPolicyDeviceOwnerAuthentication error:&err]) {
				[ctx evaluatePolicy:LAPolicyDeviceOwnerAuthentication localizedReason:@"Unlock Haven" reply:^(BOOL ok, NSError *e) {
					(void)e;
					hv_write_str(@"auth-res", ok ? @"ok" : @"cancel");
				}];
			} else { hv_write_str(@"auth-res", @"ok"); }
		});
	}
	NSString *inp = [g_bdir stringByAppendingPathComponent:@"info-req"];
	if ([fm fileExistsAtPath:inp]) {
		[fm removeItemAtPath:inp error:nil];
		dispatch_async(dispatch_get_main_queue(), ^{ hv_facts(); });
	}
	NSString *pnp = [g_bdir stringByAppendingPathComponent:@"panel-req"];
	if ([fm fileExistsAtPath:pnp]) {
		[fm removeItemAtPath:pnp error:nil];
		dispatch_async(dispatch_get_main_queue(), ^{ [UIApplication.sharedApplication openURL:[NSURL URLWithString:UIApplicationOpenSettingsURLString] options:@{} completionHandler:nil]; });
	}
	NSString *cap = [g_bdir stringByAppendingPathComponent:@"captcha-req"];
	if ([fm fileExistsAtPath:cap]) {
		NSArray<NSString *> *ask = [[NSString stringWithContentsOfFile:cap encoding:NSUTF8StringEncoding error:nil] componentsSeparatedByString:@"\n"];
		[fm removeItemAtPath:cap error:nil];
		dispatch_async(dispatch_get_main_queue(), ^{
			UIViewController *vc = hv_top_vc();
			if (!vc || ask.count < 9) { hv_write_str(@"captcha-res", @""); return; }
			HvHuman *h = [[HvHuman alloc] init];
			h.asked = ask;
			UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:h];
			nav.sheetPresentationController.detents = @[UISheetPresentationControllerDetent.mediumDetent];
			nav.presentationController.delegate = h;
			[vc presentViewController:nav animated:YES completion:nil];
		});
	}
	NSString *clp = [g_bdir stringByAppendingPathComponent:@"clip-img-req"];
	if ([fm fileExistsAtPath:clp]) {
		[fm removeItemAtPath:clp error:nil];
		dispatch_async(dispatch_get_main_queue(), ^{
			UIImage *img = UIPasteboard.generalPasteboard.image;
			NSString *out = @"";
			if (img) {
				NSData *png = UIImagePNGRepresentation(img);
				if (png.length > 0) {
					NSString *dst = [g_bdir stringByAppendingPathComponent:@"clip-paste.png"];
					if ([png writeToFile:dst atomically:YES]) out = [dst stringByAppendingString:@"\n"];
				}
			}
			hv_write_str(@"pick", out);
			hv_write_str(@"pick.ok", @"1");
		});
	}
	for (NSString *req in @[@"save-img-req", @"copy-img-req", @"file-req"]) {
		NSString *sip = [g_bdir stringByAppendingPathComponent:req];
		if (![fm fileExistsAtPath:sip]) continue;
		NSString *spec = [[NSString stringWithContentsOfFile:sip encoding:NSUTF8StringEncoding error:nil] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
		NSString *raw = [g_bdir stringByAppendingPathComponent:@"image-out"];
		[fm removeItemAtPath:sip error:nil];
		NSArray<NSString *> *part = [spec componentsSeparatedByString:@"\n"];
		NSData *data = [NSData dataWithContentsOfFile:raw];
		[fm removeItemAtPath:raw error:nil];
		if (data.length == 0) { hv_write_str(@"image-res", @"error"); continue; }
		if (part.count > 1) {
			NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent:part[1].lastPathComponent];
			if (![data writeToFile:tmp options:NSDataWritingAtomic | NSDataWritingFileProtectionComplete error:nil]) { hv_write_str(@"image-res", @"error"); continue; }
			dispatch_async(dispatch_get_main_queue(), ^{
				UIViewController *vc = hv_top_vc();
				if (!vc) { [fm removeItemAtPath:tmp error:nil]; hv_write_str(@"image-res", @"error"); return; }
				UIActivityViewController *av = [[UIActivityViewController alloc] initWithActivityItems:@[[NSURL fileURLWithPath:tmp]] applicationActivities:nil];
				av.completionWithItemsHandler = ^(UIActivityType k, BOOL done, NSArray *r, NSError *e) { (void)k; (void)done; (void)r; (void)e; [fm removeItemAtPath:tmp error:nil]; };
				av.popoverPresentationController.sourceView = vc.view;
				av.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(vc.view.bounds), CGRectGetMidY(vc.view.bounds), 1, 1);
				[vc presentViewController:av animated:YES completion:nil];
				hv_write_str(@"image-res", @"shared");
			});
			continue;
		}
		if ([req isEqualToString:@"copy-img-req"]) {
			UTType *type = [UTType typeWithFilenameExtension:spec];
			dispatch_async(dispatch_get_main_queue(), ^{
				[UIPasteboard.generalPasteboard setData:data forPasteboardType:type ? type.identifier : UTTypePNG.identifier];
				hv_write_str(@"image-res", @"copied");
			});
			continue;
		}
		[PHPhotoLibrary requestAuthorizationForAccessLevel:PHAccessLevelAddOnly handler:^(PHAuthorizationStatus st) {
			if (st != PHAuthorizationStatusAuthorized && st != PHAuthorizationStatusLimited) { hv_write_str(@"image-res", @"denied"); return; }
			[PHPhotoLibrary.sharedPhotoLibrary performChanges:^{
				[[PHAssetCreationRequest creationRequestForAsset] addResourceWithType:PHAssetResourceTypePhoto data:data options:nil];
			} completionHandler:^(BOOL ok, NSError *e) { (void)e; hv_write_str(@"image-res", ok ? @"photos" : @"error"); }];
		}];
	}
	NSString *emp = [g_bdir stringByAppendingPathComponent:@"emoji-req"];
	if ([fm fileExistsAtPath:emp]) {
		NSString *body = [NSString stringWithContentsOfFile:emp encoding:NSUTF8StringEncoding error:nil];
		NSString *root = [g_bdir stringByAppendingPathComponent:@"emoji-cache"];
		[fm removeItemAtPath:emp error:nil];
		if (body.length > 0) dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{ hv_glyphs(body, root); });
	}
	NSString *glp = [g_bdir stringByAppendingPathComponent:@"glyph-req"];
	if ([fm fileExistsAtPath:glp]) {
		NSString *body = [NSString stringWithContentsOfFile:glp encoding:NSUTF8StringEncoding error:nil];
		NSString *done = [g_bdir stringByAppendingPathComponent:@"glyph-out"];
		[fm removeItemAtPath:glp error:nil];
		if (body.length > 0) dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{ hv_letters(body, done); });
	}
	NSString *icp = [g_bdir stringByAppendingPathComponent:@"icon-req"];
	if ([fm fileExistsAtPath:icp]) {
		NSString *k = [[NSString stringWithContentsOfFile:icp encoding:NSUTF8StringEncoding error:nil] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
		[fm removeItemAtPath:icp error:nil];
		dispatch_async(dispatch_get_main_queue(), ^{
			if (!UIApplication.sharedApplication.supportsAlternateIcons) return;
			NSString *nm = (k.length == 0 || [k isEqualToString:@"haven"]) ? nil : [NSString stringWithFormat:@"HavenIcon%@", k.capitalizedString];
			[UIApplication.sharedApplication setAlternateIconName:nm completionHandler:nil];
		});
	}
	NSString *oup = [g_bdir stringByAppendingPathComponent:@"open-url"];
	if ([fm fileExistsAtPath:oup]) {
		NSString *u = [[NSString stringWithContentsOfFile:oup encoding:NSUTF8StringEncoding error:nil] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
		[fm removeItemAtPath:oup error:nil];
		if ([u hasPrefix:@"http://"] || [u hasPrefix:@"https://"] || [u hasPrefix:@"otpauth://"]) {
			dispatch_async(dispatch_get_main_queue(), ^{
				NSURL *url = [NSURL URLWithString:u];
				if (url) [UIApplication.sharedApplication openURL:url options:@{} completionHandler:nil];
			});
		}
	}
	NSString *prp = [g_bdir stringByAppendingPathComponent:@"pick-req"];
	if ([fm fileExistsAtPath:prp]) {
		NSString *m = [[NSString stringWithContentsOfFile:prp encoding:NSUTF8StringEncoding error:nil] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
		[fm removeItemAtPath:prp error:nil];
		BOOL many = [m isEqualToString:@"many"];
		dispatch_async(dispatch_get_main_queue(), ^{ [g_bridge presentPicker:many]; });
	}
	NSString *afp = [g_bdir stringByAppendingPathComponent:@"af-state.txt"];
	if ([fm fileExistsAtPath:afp]) {
		NSString *s = [NSString stringWithContentsOfFile:afp encoding:NSUTF8StringEncoding error:nil];
		[fm removeItemAtPath:afp error:nil];
		NSArray<NSString *> *ls = [s componentsSeparatedByString:@"\n"];
		if (ls.count >= 5) {
			NSString *kind = [ls[0] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
			CGFloat sc = UIScreen.mainScreen.scale; if (sc < 1.0) sc = 1.0;
			CGRect r = CGRectMake(ls[1].doubleValue / sc, ls[2].doubleValue / sc, fmax(1.0, ls[3].doubleValue / sc), fmax(1.0, ls[4].doubleValue / sc));
			dispatch_async(dispatch_get_main_queue(), ^{
				hv_ensure_af();
				if (!g_af_user || !g_af_pass) return;
				g_af_last = kind;
				if ([kind isEqualToString:@"user"] || [kind isEqualToString:@"email"]) g_af_user.frame = r;
				else if ([kind isEqualToString:@"pass"] || [kind isEqualToString:@"vpass"]) g_af_pass.frame = r;
			});
		}
	}
	NSString *acp = [g_bdir stringByAppendingPathComponent:@"af-commit"];
	if ([fm fileExistsAtPath:acp]) {
		[fm removeItemAtPath:acp error:nil];
		dispatch_async(dispatch_get_main_queue(), ^{
			if (g_af_user) g_af_user.text = @"";
			if (g_af_pass) g_af_pass.text = @"";
		});
	}
	NSString *hp = [g_bdir stringByAppendingPathComponent:@"haptic-req"];
	if ([fm fileExistsAtPath:hp]) {
		[fm removeItemAtPath:hp error:nil];
		dispatch_async(dispatch_get_main_queue(), ^{
			UIImpactFeedbackGenerator *gen = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
			[gen prepare];
			[gen impactOccurred];
		});
	}
	NSString *np = [g_bdir stringByAppendingPathComponent:@"notify-req"];
	if ([fm fileExistsAtPath:np]) {
		NSString *s = [NSString stringWithContentsOfFile:np encoding:NSUTF8StringEncoding error:nil];
		[fm removeItemAtPath:np error:nil];
		NSArray<NSString *> *ls = [s componentsSeparatedByString:@"\n"];
		NSString *title = ls.count > 0 ? ls[0] : @"Haven";
		NSString *body = ls.count > 1 ? ls[1] : @"";
		NSString *code = ls.count > 2 ? ls[2] : @"";
		dispatch_async(dispatch_get_main_queue(), ^{
			UNUserNotificationCenter *uc = UNUserNotificationCenter.currentNotificationCenter;
			if (!g_notif_asked) {
				g_notif_asked = YES;
				[uc requestAuthorizationWithOptions:(UNAuthorizationOptionAlert | UNAuthorizationOptionSound | UNAuthorizationOptionBadge) completionHandler:^(BOOL g, NSError *e) { (void)g; (void)e; }];
			}
			UNMutableNotificationContent *ct = [[UNMutableNotificationContent alloc] init];
			ct.title = title.length > 0 ? title : @"Haven";
			ct.body = body;
			ct.sound = UNNotificationSound.defaultSound;
			if (code.length > 0) ct.userInfo = @{ @"code": code };
			UNNotificationRequest *req = [UNNotificationRequest requestWithIdentifier:NSUUID.UUID.UUIDString content:ct trigger:nil];
			[uc addNotificationRequest:req withCompletionHandler:nil];
		});
	}
}
