#import "ios_bridge.h"
#import <AudioToolbox/AudioToolbox.h>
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
NSString *g_bdir = nil;
static UITextField *g_af_user = nil;
static UITextField *g_af_pass = nil;
static UIView *g_shade = nil;
void hv_write_str(NSString *name, NSString *val) {
	if (!g_bdir) return;
	NSString *p = [g_bdir stringByAppendingPathComponent:name];
	NSString *tmp = [p stringByAppendingString:@".tmp"];
	[[val dataUsingEncoding:NSUTF8StringEncoding] writeToFile:tmp atomically:NO];
	rename(tmp.UTF8String, p.UTF8String);
}
NSString *hv_take(NSString *name) {
	NSString *p = [g_bdir stringByAppendingPathComponent:name];
	if (access(p.UTF8String, F_OK) != 0) return nil;
	NSString *s = [NSString stringWithContentsOfFile:p encoding:NSUTF8StringEncoding error:nil] ?: @"";
	unlink(p.UTF8String);
	return s;
}
static NSString *hv_word_req(NSString *name) { return [hv_take(name) stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]; }
void hv_ui(dispatch_block_t work) { dispatch_async(dispatch_get_main_queue(), work); }
UIWindow *hv_key_window(void) {
	for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) {
		if (![sc isKindOfClass:[UIWindowScene class]]) continue;
		UIWindowScene *ws = (UIWindowScene *)sc;
		for (UIWindow *w in ws.windows) { if (w.isKeyWindow) return w; }
		if (ws.windows.count > 0) return ws.windows.firstObject;
	}
	return nil;
}
UIViewController *hv_top_vc(void) {
	UIWindow *w = hv_key_window();
	UIViewController *vc = w.rootViewController;
	while (vc.presentedViewController) vc = vc.presentedViewController;
	return vc;
}
@interface HVSpot : UIAccessibilityElement
@property(nonatomic) int kind;
@property(nonatomic) int across;
@property(nonatomic) int down;
@property(nonatomic) BOOL fresh;
@end
@implementation HVSpot
- (BOOL)accessibilityActivate { hv_write_str(@"reader-do", [NSString stringWithFormat:@"%@ %d %d", self.kind == 3 ? @"hold" : @"tap", self.across, self.down]); return self.kind != 0; }
- (BOOL)accessibilityPerformEscape { hv_write_str(@"reader-do", @"back 0 0"); return YES; }
- (BOOL)accessibilityScroll:(UIAccessibilityScrollDirection)way {
	BOOL on = way == UIAccessibilityScrollDirectionDown || way == UIAccessibilityScrollDirectionNext, back = way == UIAccessibilityScrollDirectionUp || way == UIAccessibilityScrollDirectionPrevious;
	if (!on && !back) return NO;
	CGFloat tall = UIScreen.mainScreen.nativeBounds.size.height;
	hv_write_str(@"reader-do", [NSString stringWithFormat:@"drag %d %d %d %d", self.across, (int)(tall * (on ? 0.7 : 0.3)), self.across, (int)(tall * (on ? 0.3 : 0.7))]);
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.7 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ UIAccessibilityPostNotification(UIAccessibilityPageScrolledNotification, nil); });
	return YES;
}
@end
static void hv_ears(void) { hv_write_str(@"reader-on", UIAccessibilityIsVoiceOverRunning() || UIAccessibilityIsSwitchControlRunning() ? @"1" : @"0"); }
static void hv_spots(NSString *list) {
	UIView *view = hv_key_window().rootViewController.view;
	if (!view) return;
	static NSMutableArray<HVSpot *> *spots = nil;
	NSMutableArray<HVSpot *> *next = NSMutableArray.new;
	CGFloat scale = view.window.screen.nativeScale;
	for (HVSpot *old in spots) old.fresh = NO;
	for (NSString *line in [list componentsSeparatedByString:@"\n"]) {
		NSArray<NSString *> *part = [line componentsSeparatedByString:@" "];
		if (part.count < 6) continue;
		NSString *text = [[part subarrayWithRange:NSMakeRange(5, part.count - 5)] componentsJoinedByString:@" "];
		int kind = part[0].intValue, x = part[1].intValue, y = part[2].intValue, w = part[3].intValue, h = part[4].intValue;
		HVSpot *spot = nil;
		for (HVSpot *old in spots) if (!old.fresh && old.kind == kind && [old.accessibilityLabel isEqualToString:text]) { spot = old; break; }
		if (!spot) spot = [[HVSpot alloc] initWithAccessibilityContainer:view];
		spot.fresh = YES;
		spot.kind = kind;
		spot.across = x + w / 2;
		spot.down = y + h / 2;
		spot.accessibilityLabel = text;
		spot.accessibilityTraits = kind == 1 || kind == 2 ? UIAccessibilityTraitButton : UIAccessibilityTraitStaticText;
		spot.accessibilityFrameInContainerSpace = CGRectMake(x / scale, y / scale, w / scale, h / scale);
		[next addObject:spot];
	}
	spots = next;
	view.isAccessibilityElement = NO;
	view.accessibilityElements = next;
	UIAccessibilityPostNotification(UIAccessibilityLayoutChangedNotification, nil);
}
static void hv_reader_poll(void) {
	static dispatch_once_t once;
	dispatch_once(&once, ^{ hv_ui(^{
		for (NSString *name in @[UIAccessibilityVoiceOverStatusDidChangeNotification, UIAccessibilitySwitchControlStatusDidChangeNotification]) [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n) { (void)n; hv_ears(); }];
		hv_ears();
	}); });
	NSString *list = hv_take(@"reader-req");
	if (list) hv_ui(^{ hv_spots(list); });
	NSString *word = hv_take(@"speak-req");
	if (word.length > 0) hv_ui(^{ UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, word); });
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
static void hv_inbox(void) {
	NSUserDefaults *d = [[NSUserDefaults alloc] initWithSuiteName:HV_GROUP];
	double at = [d doubleForKey:@"share_ts"];
	if (at <= 0) return;
	NSString *text = [d stringForKey:@"share_text"] ?: @"";
	NSArray<NSString *> *paths = [d stringArrayForKey:@"share_paths"] ?: @[];
	for (NSString *k in @[@"share_text", @"share_paths", @"share_ts"]) [d removeObjectForKey:k];
	NSURL *box = [[NSFileManager.defaultManager containerURLForSecurityApplicationGroupIdentifier:HV_GROUP] URLByAppendingPathComponent:@"share_inbox"];
	double now = NSDate.date.timeIntervalSince1970, sent = at > 1e11 ? at / 1000.0 : at;
	NSMutableArray<NSString *> *kept = [NSMutableArray array];
	if (now - sent < 600.0) for (NSString *p in paths) { NSString *c = hv_copy_url([p hasPrefix:@"/"] ? [NSURL fileURLWithPath:p] : [box URLByAppendingPathComponent:p], @"picked-"); if (c.length > 0) [kept addObject:c]; }
	if (box) [NSFileManager.defaultManager removeItemAtURL:box error:nil];
	if (now - sent >= 600.0 || (text.length == 0 && paths.count == 0)) return;
	hv_write_str(@"incoming-share.txt", [NSString stringWithFormat:@"share\n%lu\n%lu\n%@%@%@", (unsigned long)(paths.count - kept.count), (unsigned long)kept.count, [kept componentsJoinedByString:@"\n"], kept.count > 0 ? @"\n" : @"", text]);
}
static void hv_widgets(void) {
	NSUserDefaults *box = [[NSUserDefaults alloc] initWithSuiteName:HV_GROUP];
	NSString *feed = [NSString stringWithContentsOfFile:[g_bdir stringByAppendingPathComponent:@"widget/feed"] encoding:NSUTF8StringEncoding error:nil];
	if (!box || feed.length == 0) return;
	NSMutableDictionary<NSString *, NSString *> *now = [NSMutableDictionary dictionary];
	for (NSString *line in [feed componentsSeparatedByString:@"\n"]) { NSRange cut = [line rangeOfString:@"\t"]; if (cut.location != NSNotFound) now[[line substringToIndex:cut.location]] = [line substringFromIndex:cut.location + 1]; }
	BOOL fresh = NO;
	for (NSString *key in box.dictionaryRepresentation.allKeys) if ([key hasPrefix:@"widget_board|"] && !now[key]) { [box removeObjectForKey:key]; fresh = YES; }
	for (NSString *key in now) if (![[box stringForKey:key] isEqualToString:now[key]]) { [box setObject:now[key] forKey:key]; fresh = YES; }
	if (fresh) hv_ui(^{ [NSClassFromString(@"HVWidgets") performSelector:@selector(reload)]; });
}
static bool hv_drop_watch(void *ud, void *evp) {
	(void)ud;
	hv_drop_ev *ev = (hv_drop_ev *)evp;
	if (!ev || ev->type != 0x1000 || !ev->data || !ev->data[0]) return true;
	NSString *s = [NSString stringWithUTF8String:ev->data];
	if (!s) return true;
	if ([s hasPrefix:@"haven://share"]) hv_inbox();
	else if ([s hasPrefix:@"haven://widget"]) {
		NSString *home = @"", *room = @"";
		for (NSURLQueryItem *q in [NSURLComponents componentsWithString:s].queryItems) { if ([q.name isEqualToString:@"server"]) home = q.value ?: @""; if ([q.name isEqualToString:@"channel"]) room = q.value ?: @""; }
		if (home.length > 0) hv_write_str(@"incoming-link.txt", [NSString stringWithFormat:@"haven://channel/%@?server=%@", room, home]);
	}
	else if ([s hasPrefix:@"haven://"] || [s hasPrefix:@"http://"] || [s hasPrefix:@"https://"]) hv_write_str(@"incoming-link.txt", s);
	else if ([s hasPrefix:@"/"] || [s hasPrefix:@"file:"]) { NSString *p = hv_copy_url([s hasPrefix:@"/"] ? [NSURL fileURLWithPath:s] : [NSURL URLWithString:s], @"picked-"); if (p.length > 0) hv_write_str(@"incoming-share.txt", [NSString stringWithFormat:@"share\n0\n1\n%@\n", p]); }
	return true;
}
static void hv_scale(void) {
	CGFloat s = UIScreen.mainScreen.scale;
	hv_write_str(@"scale.txt", [NSString stringWithFormat:@"%.3f\n%.3f", s, [UIFontMetrics.defaultMetrics scaledValueForValue:100.0] / 100.0]);
}
@interface HvBridge : NSObject <UIDocumentPickerDelegate, PHPickerViewControllerDelegate, UIAdaptivePresentationControllerDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, assign) BOOL pickDone;
@end
static HvBridge *g_bridge = nil;
static UIColor *hv_color(NSString *s) {
	unsigned v = 0;
	[[NSScanner scannerWithString:[s stringByReplacingOccurrencesOfString:@"#" withString:@""]] scanHexInt:&v];
	return [UIColor colorWithRed:((v >> 16) & 255) / 255.0 green:((v >> 8) & 255) / 255.0 blue:(v & 255) / 255.0 alpha:1.0];
}
static UIColor *g_ground;
static void hv_dress(NSString *look) {
	NSArray<NSString *> *p = [look componentsSeparatedByString:@"\n"];
	if (p.count < 3) return;
	if (!hv_key_window()) { hv_write_str(@"bars-req", look); return; }
	g_ground = hv_color(p[1]);
	for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) if ([sc isKindOfClass:[UIWindowScene class]]) for (UIWindow *w in ((UIWindowScene *)sc).windows) {
		w.overrideUserInterfaceStyle = [p[0] isEqualToString:@"1"] ? UIUserInterfaceStyleLight : UIUserInterfaceStyleDark;
		w.tintColor = hv_color(p[2]);
	}
}
@interface HvScript : NSObject <WKUIDelegate, WKNavigationDelegate>
@end
static HvScript *g_gate;
static WKWebView *g_bot;
@implementation HvScript
- (void)webView:(WKWebView *)w runJavaScriptTextInputPanelWithPrompt:(NSString *)p defaultText:(NSString *)t initiatedByFrame:(WKFrameInfo *)f completionHandler:(void (^)(NSString *))done {
	if ([p isEqualToString:@"haven-bot"] && t.length > 0) hv_write_str(@"script-res", t);
	done(nil);
}
- (void)webViewWebContentProcessDidTerminate:(WKWebView *)w {
	[w removeFromSuperview];
	g_bot = w == g_bot ? nil : g_bot;
}
@end
static void hv_script(NSArray<NSString *> *ask) {
	if (g_bot && [ask[0] isEqualToString:@"keep"]) { [g_bot evaluateJavaScript:ask[1] completionHandler:nil]; return; }
	g_gate = g_gate ?: [[HvScript alloc] init];
	[g_bot removeFromSuperview];
	g_bot = [[WKWebView alloc] initWithFrame:CGRectMake(0, 0, 1, 1) configuration:[[WKWebViewConfiguration alloc] init]];
	g_bot.UIDelegate = g_gate;
	g_bot.navigationDelegate = g_gate;
	g_bot.alpha = 0;
	g_bot.userInteractionEnabled = NO;
	g_bot.accessibilityElementsHidden = YES;
	[hv_top_vc().view.window addSubview:g_bot];
	[g_bot loadHTMLString:ask[2] baseURL:[NSURL URLWithString:@"https://havenbot.local/"]];
}
@interface HvPage : NSObject <WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler>
@end
static HvPage *g_keeper;
static WKWebView *g_page;
static void hv_page_shut(void) {
	[g_page.configuration.userContentController removeScriptMessageHandlerForName:@"havenArcade"];
	[g_page stopLoading];
	[g_page removeFromSuperview];
	g_page = nil;
}
@implementation HvPage
- (void)userContentController:(WKUserContentController *)c didReceiveScriptMessage:(WKScriptMessage *)m {
	NSDictionary *said = [m.body isKindOfClass:NSDictionary.class] ? m.body : nil;
	NSString *game = [said[@"game"] isKindOfClass:NSString.class] ? said[@"game"] : nil;
	FILE *f = game.length > 0 && [said[@"score"] isKindOfClass:NSNumber.class] ? fopen([g_bdir stringByAppendingPathComponent:@"page-res"].fileSystemRepresentation, "a") : NULL;
	if (f) { fprintf(f, "%s %lld\n", game.UTF8String, [said[@"score"] longLongValue]); fclose(f); }
}
- (void)webView:(WKWebView *)w decidePolicyForNavigationAction:(WKNavigationAction *)a decisionHandler:(void (^)(WKNavigationActionPolicy))decide {
	NSURL *to = a.request.URL;
	BOOL web = [to.scheme isEqualToString:@"http"] || [to.scheme isEqualToString:@"https"];
	BOOL away = web && w.URL.host.length > 0 && (!a.targetFrame || a.targetFrame.isMainFrame) && !([to.host isEqualToString:w.URL.host] && (to.port ?: @0).intValue == (w.URL.port ?: @0).intValue);
	if (away) [UIApplication.sharedApplication openURL:to options:@{} completionHandler:nil];
	decide(away ? WKNavigationActionPolicyCancel : WKNavigationActionPolicyAllow);
}
- (void)webViewWebContentProcessDidTerminate:(WKWebView *)w {
	[w reload];
}
@end
static void hv_page(NSArray<NSString *> *ask) {
	BOOL open = [ask[0] isEqualToString:@"open"];
	if (![ask[0] isEqualToString:@"move"]) hv_page_shut();
	UIView *under = hv_top_vc().view;
	NSURL *url = open && ask.count > 7 ? [NSURL URLWithString:ask[1]] : nil;
	if (url && under) {
		g_keeper = g_keeper ?: [[HvPage alloc] init];
		WKWebViewConfiguration *set = [[WKWebViewConfiguration alloc] init];
		set.allowsInlineMediaPlayback = YES;
		set.mediaTypesRequiringUserActionForPlayback = WKAudiovisualMediaTypeNone;
		[set.userContentController addScriptMessageHandler:g_keeper name:@"havenArcade"];
		g_page = [[WKWebView alloc] initWithFrame:CGRectZero configuration:set];
		g_page.navigationDelegate = g_keeper;
		g_page.UIDelegate = g_keeper;
		g_page.opaque = NO;
		g_page.backgroundColor = hv_color(ask[7]);
		g_page.scrollView.backgroundColor = hv_color(ask[7]);
		g_page.scrollView.bounces = NO;
		g_page.scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
		[under addSubview:g_page];
		NSMutableURLRequest *go = [NSMutableURLRequest requestWithURL:url];
		if (ask.count > 8) [go setValue:ask[8] forHTTPHeaderField:@"Referer"];
		[g_page loadRequest:go];
	}
	if (!g_page || ask.count < 6) return;
	CGSize all = g_page.superview.bounds.size;
	CGFloat x = ask[2].doubleValue / 10000.0 * all.width, y = ask[3].doubleValue / 10000.0 * all.height;
	CGRect at = CGRectMake(x, y, ask[4].doubleValue / 10000.0 * all.width - x, ask[5].doubleValue / 10000.0 * all.height - y);
	g_page.hidden = at.size.width < 1.0 || at.size.height < 1.0;
	if (!g_page.hidden) g_page.frame = at;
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
- (void)presentPicker:(NSString *)want {
	UIViewController *vc = hv_top_vc();
	if (!self.pickDone) [self finishPick:@""];
	self.pickDone = NO;
	if (!vc) { [self finishPick:@""]; return; }
	BOOL movie = [want isEqualToString:@"video"], many = [want isEqualToString:@"many"];
	UIViewController *next = nil;
	if ([want isEqualToString:@"camera"]) {
		if (![UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypeCamera]) { [self finishPick:@""]; return; }
		UIImagePickerController *cam = [[UIImagePickerController alloc] init];
		cam.sourceType = UIImagePickerControllerSourceTypeCamera;
		cam.mediaTypes = @[UTTypeImage.identifier, UTTypeMovie.identifier];
		cam.videoMaximumDuration = 60;
		cam.videoQuality = UIImagePickerControllerQualityTypeHigh;
		cam.delegate = self;
		next = cam;
	} else if (many) {
		UIDocumentPickerViewController *dp = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeItem] asCopy:YES];
		dp.allowsMultipleSelection = YES;
		dp.delegate = self;
		next = dp;
	} else {
		PHPickerConfiguration *cfg = [[PHPickerConfiguration alloc] init];
		cfg.selectionLimit = [want isEqualToString:@"one"] ? 1 : 20;
		cfg.filter = movie ? PHPickerFilter.videosFilter : PHPickerFilter.imagesFilter;
		PHPickerViewController *pp = [[PHPickerViewController alloc] initWithConfiguration:cfg];
		pp.delegate = self;
		next = pp;
	}
	next.presentationController.delegate = self;
	[vc presentViewController:next animated:YES completion:nil];
}
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)cam { [cam dismissViewControllerAnimated:YES completion:nil]; [self finishPick:@""]; }
- (void)imagePickerController:(UIImagePickerController *)cam didFinishPickingMediaWithInfo:(NSDictionary<UIImagePickerControllerInfoKey, id> *)info {
	[cam dismissViewControllerAnimated:YES completion:nil];
	NSString *stem = [g_bdir stringByAppendingPathComponent:[NSString stringWithFormat:@"picked-camera-%.0f", NSDate.date.timeIntervalSince1970]];
	NSURL *movie = info[UIImagePickerControllerMediaURL];
	if (!movie) {
		NSString *p = [stem stringByAppendingString:@".jpg"];
		NSData *jpg = UIImageJPEGRepresentation(info[UIImagePickerControllerOriginalImage], 0.92);
		[self finishPick:[jpg writeToFile:p atomically:YES] ? p : @""];
		return;
	}
	NSURL *out = [NSURL fileURLWithPath:[stem stringByAppendingString:@".mp4"]];
	AVAssetExportSession *job = [AVAssetExportSession exportSessionWithAsset:[AVURLAsset assetWithURL:movie] presetName:AVAssetExportPreset960x540];
	job.outputURL = out;
	job.outputFileType = AVFileTypeMPEG4;
	job.shouldOptimizeForNetworkUse = YES;
	if (!job) { [self finishPick:hv_copy_url(movie, @"picked-")]; return; }
	[job exportAsynchronouslyWithCompletionHandler:^{ hv_ui(^{ [self finishPick:job.status == AVAssetExportSessionStatusCompleted ? out.path : hv_copy_url(movie, @"picked-")]; }); }];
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
	for (NSUInteger i = 0; i < results.count; i++) [paths addObject:@""];
	[results enumerateObjectsUsingBlock:^(PHPickerResult *r, NSUInteger i, BOOL *stop) {
		(void)stop;
		NSItemProvider *ip = r.itemProvider;
		NSString *tid = nil;
		for (NSString *t in ip.registeredTypeIdentifiers) if (!tid && ([[UTType typeWithIdentifier:t] conformsToType:UTTypeImage] || [[UTType typeWithIdentifier:t] conformsToType:UTTypeMovie])) tid = t;
		if (!tid) return;
		dispatch_group_enter(grp);
		[ip loadFileRepresentationForTypeIdentifier:tid completionHandler:^(NSURL *url, NSError *err) {
			(void)err;
			NSString *p = url ? hv_copy_url(url, [NSString stringWithFormat:@"picked-%lu-", (unsigned long)i]) : @"";
			@synchronized(paths) { paths[i] = p; }
			dispatch_group_leave(grp);
		}];
	}];
	dispatch_group_notify(grp, dispatch_get_main_queue(), ^{
		[paths removeObject:@""];
		[self finishPick:[paths componentsJoinedByString:@"\n"]];
	});
}
- (void)presentationControllerDidDismiss:(UIPresentationController *)pc {
	(void)pc;
	[self finishPick:@""];
}
- (void)hide:(NSNotification *)n {
	(void)n;
	UIWindow *w = hv_key_window();
	if (!w || g_shade || ![NSFileManager.defaultManager fileExistsAtPath:[g_bdir stringByAppendingPathComponent:@"device-lock"]]) return;
	g_shade = [[UIView alloc] initWithFrame:w.bounds];
	g_shade.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	g_shade.backgroundColor = UIColor.blackColor;
	[w addSubview:g_shade];
}
- (void)show:(NSNotification *)n { (void)n; [g_shade removeFromSuperview]; g_shade = nil; hv_inbox(); hv_scale(); }
- (void)resized:(NSNotification *)n { (void)n; hv_scale(); }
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
static NSString *hv_xml(NSString *s) {
	NSString *o = [s stringByReplacingOccurrencesOfString:@"&" withString:@"&amp;"];
	for (NSArray *r in @[@[@"<", @"&lt;"], @[@">", @"&gt;"], @[@"\"", @"&quot;"], @[@"\n", @"&#10;"]]) o = [o stringByReplacingOccurrencesOfString:r[0] withString:r[1]];
	return o;
}
void ios_carry(const char *dir) {
	@autoreleasepool {
		NSString *base = [NSString stringWithUTF8String:dir], *box = [[base stringByDeletingLastPathComponent] stringByAppendingPathComponent:@"shared_prefs"];
		NSFileManager *fm = [NSFileManager defaultManager];
		if ([fm fileExistsAtPath:[base stringByAppendingPathComponent:@"legacy-import"]]) return;
		NSDictionary *all = [[NSUserDefaults standardUserDefaults] persistentDomainForName:[[NSBundle mainBundle] bundleIdentifier]];
		if (!all[@"haven_servers_json"] && !all[@"server_history"] && !all[@"last_server_url"]) return;
		NSMutableString *o = [NSMutableString stringWithString:@"<map>\n"];
		for (NSString *k in all) {
			id v = all[k];
			NSString *t = nil;
			if ([v isKindOfClass:[NSArray class]]) {
				[o appendFormat:@"<set name=\"%@\">\n", hv_xml(k)];
				for (id e in v) if ([e isKindOfClass:[NSString class]]) [o appendFormat:@"<string>%@</string>\n", hv_xml(e)];
				[o appendString:@"</set>\n"];
				continue;
			}
			if ([v isKindOfClass:[NSString class]]) t = v;
			else if ([v isKindOfClass:[NSNumber class]]) t = CFGetTypeID((__bridge CFTypeRef)v) == CFBooleanGetTypeID() ? ([v boolValue] ? @"true" : @"false") : [v stringValue];
			else if ([v isKindOfClass:[NSDictionary class]] && [NSJSONSerialization isValidJSONObject:v]) t = [[NSString alloc] initWithData:[NSJSONSerialization dataWithJSONObject:v options:0 error:nil] encoding:NSUTF8StringEncoding];
			if (t) [o appendFormat:@"<string name=\"%@\">%@</string>\n", hv_xml(k), hv_xml(t)];
		}
		[o appendString:@"</map>\n"];
		[fm createDirectoryAtPath:box withIntermediateDirectories:YES attributes:nil error:nil];
		[[o dataUsingEncoding:NSUTF8StringEncoding] writeToFile:[box stringByAppendingPathComponent:@"haven_apple.xml"] options:NSDataWritingAtomic | NSDataWritingFileProtectionCompleteUntilFirstUserAuthentication error:nil];
	}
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
	g_bridge = [[HvBridge alloc] init];
	g_bridge.pickDone = YES;
	NSNotificationCenter *nc = NSNotificationCenter.defaultCenter;
	[nc addObserver:g_bridge selector:@selector(onKbChange:) name:UIKeyboardWillChangeFrameNotification object:nil];
	[nc addObserver:g_bridge selector:@selector(onKbHide:) name:UIKeyboardWillHideNotification object:nil];
	[nc addObserver:g_bridge selector:@selector(hide:) name:UIApplicationWillResignActiveNotification object:nil];
	[nc addObserver:g_bridge selector:@selector(show:) name:UIApplicationDidBecomeActiveNotification object:nil];
	[nc addObserver:g_bridge selector:@selector(resized:) name:UIContentSizeCategoryDidChangeNotification object:nil];
	hv_alerts_start();
	SDL_AddEventWatch(hv_drop_watch, NULL);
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
static void hv_unlock(NSString *code) {
	LAContext *ctx = [[LAContext alloc] init];
	NSError *err = nil;
	if (![ctx canEvaluatePolicy:LAPolicyDeviceOwnerAuthentication error:&err]) { hv_write_str(@"auth-res", @"missing"); return; }
	[ctx evaluatePolicy:LAPolicyDeviceOwnerAuthentication localizedReason:hv_word(18, @"Unlock Haven") reply:^(BOOL ok, NSError *e) { (void)e; hv_write_str(@"auth-res", ok ? code : @"cancel"); }];
}
static void hv_play(NSString *u) {
	NSURL *url = [NSURL URLWithString:u];
	UIViewController *vc = hv_top_vc();
	if (!vc || !url || ![url.scheme hasPrefix:@"http"]) return;
	AVPlayerViewController *pc = [[AVPlayerViewController alloc] init];
	pc.player = [AVPlayer playerWithURL:url];
	pc.allowsPictureInPicturePlayback = YES;
	[vc presentViewController:pc animated:YES completion:^{ [pc.player play]; }];
}
static void hv_dates(NSString *tag) {
	NSLocale *here = NSLocale.currentLocale, *there = [NSLocale localeWithLocaleIdentifier:tag], *use = [here.languageCode isEqualToString:there.languageCode] ? here : there;
	NSCalendar *cal = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
	cal.locale = use;
	NSDateFormatter *f = [[NSDateFormatter alloc] init];
	f.locale = use;
	f.calendar = cal;
	NSMutableArray<NSString *> *o = [NSMutableArray arrayWithObjects:tag, [NSString stringWithFormat:@"%d", (int)cal.firstWeekday - 1], f.AMSymbol ?: @"", f.PMSymbol ?: @"", nil];
	for (NSArray<NSString *> *part in @[f.monthSymbols, f.shortMonthSymbols, f.standaloneMonthSymbols, f.weekdaySymbols, f.shortWeekdaySymbols]) [o addObjectsFromArray:part];
	for (NSString *form in @[@"yMMMM", @"EEEMMMd", @"EEEEMMMMd", @"MMMd", @"EEEEMMMMdy", @"EEEMMMdy", @"MMMMdy", @"MMMdy"]) [o addObject:[NSDateFormatter dateFormatFromTemplate:form options:0 locale:use] ?: @""];
	hv_write_str(@"dates-res", [o componentsJoinedByString:@"\n"]);
}
static void hv_pick_day(NSString *ask) {
	BOOL day = [ask hasPrefix:@"d"], hour = [ask hasPrefix:@"t"];
	double ms = (day || hour ? [ask substringFromIndex:1] : ask).doubleValue;
	UIViewController *vc = hv_top_vc();
	if (!vc) { hv_write_str(@"datetime-res", @"0"); return; }
	UIDatePicker *dial = [[UIDatePicker alloc] init];
	dial.datePickerMode = hour ? UIDatePickerModeTime : day ? UIDatePickerModeDate : UIDatePickerModeDateAndTime;
	dial.preferredDatePickerStyle = hour ? UIDatePickerStyleWheels : UIDatePickerStyleInline;
	dial.date = [NSDate dateWithTimeIntervalSince1970:ms / 1000.0];
	UIViewController *page = [[UIViewController alloc] init];
	page.view.backgroundColor = g_ground ?: UIColor.systemBackgroundColor;
	dial.translatesAutoresizingMaskIntoConstraints = NO;
	[page.view addSubview:dial];
	UILayoutGuide *safe = page.view.safeAreaLayoutGuide;
	[NSLayoutConstraint activateConstraints:@[[dial.topAnchor constraintEqualToAnchor:safe.topAnchor constant:7.0], [dial.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:14.0], [dial.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-14.0]]];
	UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
	__block BOOL said = NO;
	void (^say)(NSString *) = ^(NSString *t) { if (said) return; said = YES; hv_write_str(@"datetime-res", t); [nav dismissViewControllerAnimated:YES completion:nil]; };
	page.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel primaryAction:[UIAction actionWithHandler:^(UIAction *a) { (void)a; say(@"0"); }]];
	page.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone primaryAction:[UIAction actionWithHandler:^(UIAction *a) { (void)a; say([NSString stringWithFormat:@"%.0f", dial.date.timeIntervalSince1970 * 1000.0]); }]];
	nav.modalInPresentation = YES;
	nav.sheetPresentationController.detents = @[UISheetPresentationControllerDetent.largeDetent];
	[vc presentViewController:nav animated:YES completion:nil];
}
static void hv_hand_over(NSArray *things, void (^done)(void)) {
	UIViewController *vc = hv_top_vc();
	if (!vc) { if (done) done(); return; }
	UIActivityViewController *av = [[UIActivityViewController alloc] initWithActivityItems:things applicationActivities:nil];
	av.completionWithItemsHandler = ^(UIActivityType k, BOOL ok, NSArray *r, NSError *e) { (void)k; (void)ok; (void)r; (void)e; if (done) done(); };
	av.popoverPresentationController.sourceView = vc.view;
	av.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(vc.view.bounds), CGRectGetMidY(vc.view.bounds), 1, 1);
	[vc presentViewController:av animated:YES completion:nil];
}
static void hv_picture(NSString *req, NSString *spec) {
	NSFileManager *fm = NSFileManager.defaultManager;
	NSString *raw = [g_bdir stringByAppendingPathComponent:@"image-out"];
	NSArray<NSString *> *part = [spec componentsSeparatedByString:@"\n"];
	NSData *data = [NSData dataWithContentsOfFile:raw];
	[fm removeItemAtPath:raw error:nil];
	if (data.length == 0) { hv_write_str(@"image-res", @"error"); return; }
	if (part.count > 1) {
		NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent:part[1].lastPathComponent];
		if (![data writeToFile:tmp options:NSDataWritingAtomic | NSDataWritingFileProtectionComplete error:nil]) { hv_write_str(@"image-res", @"error"); return; }
		hv_ui(^{ hv_hand_over(@[[NSURL fileURLWithPath:tmp]], ^{ [fm removeItemAtPath:tmp error:nil]; }); hv_write_str(@"image-res", @"shared"); });
		return;
	}
	if ([req isEqualToString:@"copy-img-req"]) {
		UTType *type = [UTType typeWithFilenameExtension:spec];
		hv_ui(^{ [UIPasteboard.generalPasteboard setData:data forPasteboardType:type ? type.identifier : UTTypePNG.identifier]; hv_write_str(@"image-res", @"copied"); });
		return;
	}
	[PHPhotoLibrary requestAuthorizationForAccessLevel:PHAccessLevelAddOnly handler:^(PHAuthorizationStatus st) {
		if (st != PHAuthorizationStatusAuthorized && st != PHAuthorizationStatusLimited) { hv_write_str(@"image-res", @"denied"); return; }
		[PHPhotoLibrary.sharedPhotoLibrary performChanges:^{ [[PHAssetCreationRequest creationRequestForAsset] addResourceWithType:PHAssetResourceTypePhoto data:data options:nil]; } completionHandler:^(BOOL ok, NSError *e) { (void)e; hv_write_str(@"image-res", ok ? @"photos" : @"error"); }];
	}];
}
static void hv_beta(NSString *what) {
	static NSString *link = nil;
	if ([what hasPrefix:@"start"] || [what hasPrefix:@"restart"] || [what hasPrefix:@"store"]) {
		hv_ui(^{ NSURL *u = link.length > 0 ? [NSURL URLWithString:link] : nil; if (u) [UIApplication.sharedApplication openURL:u options:@{} completionHandler:nil]; });
		return;
	}
	if (![NSBundle.mainBundle.appStoreReceiptURL.lastPathComponent isEqualToString:@"sandboxReceipt"]) return;
	NSURLRequest *ask = [NSURLRequest requestWithURL:[NSURL URLWithString:@"https://updates.amni-scient.com/testflight.json"] cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:17.0];
	[[NSURLSession.sharedSession dataTaskWithRequest:ask completionHandler:^(NSData *d, NSURLResponse *r, NSError *e) {
		(void)r; (void)e;
		id all = d ? [NSJSONSerialization JSONObjectWithData:d options:0 error:nil] : nil;
		id apps = [all isKindOfClass:NSDictionary.class] ? all[@"apps"] : nil;
		id mine = [apps isKindOfClass:NSDictionary.class] ? apps[NSBundle.mainBundle.bundleIdentifier] : nil;
		if (![mine isKindOfClass:NSDictionary.class]) return;
		int build = [[mine[@"build"] description] intValue];
		NSString *open = [mine[@"testflight"] description];
		if (build <= [NSBundle.mainBundle.infoDictionary[@"CFBundleVersion"] intValue] || ![open hasPrefix:@"https://"]) return;
		link = [open copy];
		hv_write_str(@"update-state", [NSString stringWithFormat:@"%d\n0\navailable\n%@", build, [mine[@"version"] description] ?: @""]);
	}] resume];
}
void ios_bridge_poll(void) {
	if (!g_bdir) return;
	hv_alerts_poll();
	hv_reader_poll();
	hv_calls_poll();
	for (NSString *skip in @[@"pip-req", @"pipok-req", @"back-grab", @"bg-task", @"ime-target", @"shield-req", @"host-req"]) hv_take(skip);
	if (hv_take(@"widget-req")) hv_widgets();
	NSString *look = hv_take(@"bars-req");
	if (look) hv_ui(^{ hv_dress(look); });
	NSString *film = hv_word_req(@"play-video");
	if (film.length > 0) hv_ui(^{ hv_play(film); });
	NSString *code = hv_word_req(@"auth-req");
	if (code.length > 0) hv_ui(^{ hv_unlock(code); });
	NSString *know = hv_word_req(@"info-req");
	if ([know isEqualToString:@"calm"]) hv_write_str(@"info-res", NSProcessInfo.processInfo.lowPowerModeEnabled || NSProcessInfo.processInfo.thermalState >= NSProcessInfoThermalStateSerious ? @"calm=true" : @"calm=false");
	else if (know.length > 0) hv_ui(^{ hv_facts(); });
	NSString *panel = hv_word_req(@"panel-req");
	if (panel) hv_ui(^{
		NSString *to = UIApplicationOpenSettingsURLString;
		if (@available(iOS 16.0, *)) to = [panel hasPrefix:@"notifications"] || [panel hasPrefix:@"channel"] ? UIApplicationOpenNotificationSettingsURLString : to;
		[UIApplication.sharedApplication openURL:[NSURL URLWithString:to] options:@{} completionHandler:nil];
	});
	NSArray<NSString *> *human = [hv_take(@"captcha-req") componentsSeparatedByString:@"\n"];
	if (human) hv_ui(^{
		UIViewController *vc = hv_top_vc();
		if (!vc || human.count < 9) { hv_write_str(@"captcha-res", @""); return; }
		HvHuman *h = [[HvHuman alloc] init];
		h.asked = human;
		UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:h];
		nav.sheetPresentationController.detents = @[UISheetPresentationControllerDetent.mediumDetent];
		nav.presentationController.delegate = h;
		[vc presentViewController:nav animated:YES completion:nil];
	});
	NSArray<NSString *> *script = [hv_take(@"script-req") componentsSeparatedByString:@"\n"];
	if (script.count == 3) hv_ui(^{ hv_script(script); });
	if (hv_take(@"clip-img-req")) hv_ui(^{
		NSData *png = UIPasteboard.generalPasteboard.hasImages ? UIImagePNGRepresentation(UIPasteboard.generalPasteboard.image) : nil;
		NSString *dst = [g_bdir stringByAppendingPathComponent:@"clip-paste.png"];
		hv_write_str(@"pick", png.length > 0 && [png writeToFile:dst atomically:YES] ? [dst stringByAppendingString:@"\n"] : @"");
		hv_write_str(@"pick.ok", @"1");
	});
	for (NSString *req in @[@"save-img-req", @"copy-img-req", @"file-req"]) { NSString *spec = hv_word_req(req); if (spec) hv_picture(req, spec); }
	NSString *marks = hv_take(@"emoji-req"), *root = [g_bdir stringByAppendingPathComponent:@"emoji-cache"];
	if (marks.length > 0) dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{ hv_glyphs(marks, root); });
	NSString *signs = hv_take(@"glyph-req"), *done = [g_bdir stringByAppendingPathComponent:@"glyph-out"];
	if (signs.length > 0) dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{ hv_letters(signs, done); });
	NSArray<NSString *> *page = [hv_take(@"page-req") componentsSeparatedByString:@"\n"];
	if (page.count > 0) hv_ui(^{ hv_page(page); });
	if (hv_take(@"tone-req")) AudioServicesPlayAlertSound(1007);
	NSString *link = hv_word_req(@"open-url");
	if ([link hasPrefix:@"http://"] || [link hasPrefix:@"https://"] || [link hasPrefix:@"otpauth://"]) hv_ui(^{
		NSURL *url = [NSURL URLWithString:link];
		if (url) [UIApplication.sharedApplication openURL:url options:@{} completionHandler:^(BOOL ok) { if (!ok) hv_write_str(@"open-fail", link); }];
	});
	NSString *say = hv_word_req(@"share-req");
	if (say.length > 0) hv_ui(^{ hv_hand_over(@[say], nil); });
	NSString *speech = hv_word_req(@"dates-req");
	if (speech.length > 0) hv_dates(speech);
	NSString *day = hv_word_req(@"datetime-req");
	if (day.length > 0) hv_ui(^{ hv_pick_day(day); });
	NSString *beta = hv_word_req(@"update-req");
	if (beta.length > 0) hv_beta(beta);
	NSString *pick = hv_word_req(@"pick-req");
	if (pick.length > 0) hv_ui(^{ [g_bridge presentPicker:pick]; });
	NSArray<NSString *> *box = [hv_take(@"af-state.txt") componentsSeparatedByString:@"\n"];
	if (box.count >= 5) hv_ui(^{
		CGFloat sc = MAX(1.0, UIScreen.mainScreen.scale);
		NSString *kind = [box[0] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
		CGRect r = CGRectMake(box[1].doubleValue / sc, box[2].doubleValue / sc, fmax(1.0, box[3].doubleValue / sc), fmax(1.0, box[4].doubleValue / sc));
		hv_ensure_af();
		if ([kind isEqualToString:@"user"] || [kind isEqualToString:@"email"]) g_af_user.frame = r;
		else if ([kind isEqualToString:@"pass"] || [kind isEqualToString:@"vpass"]) g_af_pass.frame = r;
	});
	if (hv_take(@"af-commit")) hv_ui(^{ g_af_user.text = @""; g_af_pass.text = @""; });
	if (hv_take(@"haptic-req")) hv_ui(^{ [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium] impactOccurred]; });
}
