#import "ios_bridge.h"
#import <AVFoundation/AVFoundation.h>
#import <AudioToolbox/AudioToolbox.h>
#import <ReplayKit/ReplayKit.h>
static BOOL g_live = NO;
static NSString *g_way = @"";
static dispatch_source_t g_bell = nil;
static dispatch_source_t g_film = nil;
static NSString *g_reel = nil;
static NSDate *g_shot = nil;
static BOOL g_rolling = NO;
static CFAbsoluteTime g_since = 0;
static AVAudioSessionCategoryOptions hv_options(void) { return AVAudioSessionCategoryOptionAllowBluetoothHFP | AVAudioSessionCategoryOptionAllowBluetoothA2DP | AVAudioSessionCategoryOptionAllowAirPlay | ([g_way isEqualToString:@"receiver"] ? 0 : AVAudioSessionCategoryOptionDefaultToSpeaker); }
static BOOL hv_route(void) {
	AVAudioSession *s = AVAudioSession.sharedInstance;
	AVAudioSessionCategoryOptions want = hv_options();
	BOOL ok = YES;
	if (![s.category isEqualToString:AVAudioSessionCategoryPlayAndRecord] || ![s.mode isEqualToString:AVAudioSessionModeVoiceChat] || (s.categoryOptions & want) != want || ([g_way isEqualToString:@"receiver"] && (s.categoryOptions & AVAudioSessionCategoryOptionDefaultToSpeaker))) ok = [s setCategory:AVAudioSessionCategoryPlayAndRecord mode:AVAudioSessionModeVoiceChat options:want error:nil];
	ok = [s setActive:YES error:nil] && ok;
	if (g_way.length == 0) return ok;
	AVAudioSessionPortDescription *mic = nil;
	for (AVAudioSessionPortDescription *p in s.availableInputs) if ([g_way isEqualToString:[@"in:" stringByAppendingString:p.UID]] || (![g_way hasPrefix:@"in:"] && [p.portType isEqualToString:AVAudioSessionPortBuiltInMic])) mic = p;
	if ([g_way hasPrefix:@"in:"] && !mic) return NO;
	if (![g_way isEqualToString:@"route"]) [s setPreferredInput:mic error:nil];
	return [s overrideOutputAudioPort:[g_way isEqualToString:@"speaker"] ? AVAudioSessionPortOverrideSpeaker : AVAudioSessionPortOverrideNone error:nil] && ok;
}
static NSString *hv_kind(NSString *t) {
	if ([t isEqualToString:AVAudioSessionPortBluetoothHFP] || [t isEqualToString:AVAudioSessionPortBluetoothA2DP]) return @"Bluetooth";
	if ([t isEqualToString:AVAudioSessionPortBluetoothLE]) return @"Bluetooth LE";
	if ([t isEqualToString:AVAudioSessionPortCarAudio]) return @"Car";
	if ([t isEqualToString:AVAudioSessionPortAirPlay]) return @"AirPlay";
	if ([t isEqualToString:AVAudioSessionPortHeadphones] || [t isEqualToString:AVAudioSessionPortHeadsetMic] || [t isEqualToString:AVAudioSessionPortUSBAudio] || [t isEqualToString:AVAudioSessionPortLineOut] || [t isEqualToString:AVAudioSessionPortLineIn] || [t isEqualToString:AVAudioSessionPortHDMI]) return @"Wired";
	return nil;
}
static NSString *hv_outputs(void) {
	AVAudioSession *s = AVAudioSession.sharedInstance;
	NSMutableString *o = [NSMutableString stringWithString:@"speaker\tSpeaker\n"];
	if (UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPhone) [o appendString:@"receiver\tEarpiece\n"];
	NSMutableSet<NSString *> *names = [NSMutableSet set];
	for (AVAudioSessionPortDescription *p in s.availableInputs) {
		NSString *kind = hv_kind(p.portType);
		if (!kind || [names containsObject:p.portName]) continue;
		[names addObject:p.portName];
		[o appendFormat:@"in:%@\t%@ — %@\n", p.UID, kind, p.portName];
	}
	for (AVAudioSessionPortDescription *p in s.currentRoute.outputs) {
		NSString *kind = hv_kind(p.portType);
		if (!kind || [names containsObject:p.portName]) continue;
		[names addObject:p.portName];
		[o appendFormat:@"route\t%@ — %@\n", kind, p.portName];
	}
	return o;
}
static void hv_live(BOOL on) {
	g_live = on;
	UIApplication.sharedApplication.idleTimerDisabled = on;
	if (on) { hv_route(); dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 700 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ if (g_live) hv_route(); }); return; }
	g_way = @"";
	AVAudioSession *s = AVAudioSession.sharedInstance;
	[s overrideOutputAudioPort:AVAudioSessionPortOverrideNone error:nil];
	[s setCategory:AVAudioSessionCategoryAmbient mode:AVAudioSessionModeDefault options:0 error:nil];
	[s setActive:NO withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation error:nil];
}
static void hv_watch_audio(void) {
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		NSNotificationCenter *nc = NSNotificationCenter.defaultCenter;
		[nc addObserverForName:AVAudioSessionInterruptionNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n) { if (g_live && [n.userInfo[AVAudioSessionInterruptionTypeKey] unsignedIntegerValue] == AVAudioSessionInterruptionTypeEnded) hv_route(); }];
		[nc addObserverForName:AVAudioSessionRouteChangeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n) {
			NSUInteger why = [n.userInfo[AVAudioSessionRouteChangeReasonKey] unsignedIntegerValue];
			if (why == AVAudioSessionRouteChangeReasonNewDeviceAvailable || why == AVAudioSessionRouteChangeReasonOldDeviceUnavailable) g_way = @"";
			if (g_live && why != AVAudioSessionRouteChangeReasonOverride) hv_route();
		}];
		[nc addObserverForName:AVAudioSessionMediaServicesWereResetNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n) { (void)n; if (g_live) hv_route(); }];
	});
}
static void hv_bell(BOOL on) {
	if (g_bell) { dispatch_source_cancel(g_bell); g_bell = nil; }
	if (!on) return;
	g_bell = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
	dispatch_source_set_timer(g_bell, DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC, 100 * NSEC_PER_MSEC);
	dispatch_source_set_event_handler(g_bell, ^{ AudioServicesPlayAlertSound(1005); });
	dispatch_resume(g_bell);
}
static void hv_permit(NSString *what) {
	AVMediaType kind = [what isEqualToString:@"cam"] ? AVMediaTypeVideo : AVMediaTypeAudio;
	[AVCaptureDevice requestAccessForMediaType:kind completionHandler:^(BOOL yes) { hv_write_str(@"perm-res", yes ? what : @"no"); }];
}
static NSUserDefaults *hv_shared(void) { return [[NSUserDefaults alloc] initWithSuiteName:HV_GROUP]; }
static void hv_cut(NSString *say) {
	if (g_film) { dispatch_source_cancel(g_film); g_film = nil; }
	g_rolling = NO;
	g_since = 0;
	if (say) hv_write_str(@"screen-res", say);
}
static void hv_reel(void) {
	NSUserDefaults *d = hv_shared();
	NSString *state = [d stringForKey:@"broadcast_state"] ?: @"stopped";
	BOOL on = [state isEqualToString:@"started"] || [state isEqualToString:@"paused"];
	if (on && !g_rolling) { g_rolling = YES; hv_write_str(@"screen-res", @"1"); }
	if (!on && g_rolling) { hv_cut(@"0"); return; }
	if (!g_rolling) {
		if (UIApplication.sharedApplication.applicationState != UIApplicationStateActive) g_since = -1;
		else if (g_since < 0) g_since = CFAbsoluteTimeGetCurrent();
		else if (g_since > 0 && CFAbsoluteTimeGetCurrent() - g_since > 7.0) hv_cut(@"0");
		return;
	}
	NSFileManager *fm = NSFileManager.defaultManager;
	NSURL *src = [[fm containerURLForSecurityApplicationGroupIdentifier:HV_GROUP] URLByAppendingPathComponent:@"broadcast_frame.jpg"];
	NSDate *at = src ? [fm attributesOfItemAtPath:src.path error:nil].fileModificationDate : nil;
	NSString *to = [g_reel stringByAppendingPathComponent:@"shot.jpg"];
	if (!at || [at isEqualToDate:g_shot] || [fm fileExistsAtPath:to]) return;
	NSData *jpg = [NSData dataWithContentsOfURL:src];
	if (jpg.length < 100) return;
	g_shot = at;
	[jpg writeToFile:to atomically:YES];
}
static UIButton *hv_find_button(UIView *v) {
	for (UIView *s in v.subviews) { UIButton *b = [s isKindOfClass:UIButton.class] ? (UIButton *)s : hv_find_button(s); if (b) return b; }
	return nil;
}
static void hv_film(NSString *dir) {
	NSUserDefaults *d = hv_shared();
	if (!d || dir.length == 0) { hv_write_str(@"screen-res", @"0"); return; }
	static RPSystemBroadcastPickerView *pick = nil;
	[d setObject:@"stopped" forKey:@"broadcast_state"];
	[d removeObjectForKey:@"broadcast_leave"];
	hv_cut(nil);
	g_reel = dir;
	g_shot = nil;
	if (!pick) {
		pick = [[RPSystemBroadcastPickerView alloc] initWithFrame:CGRectMake(0, 0, 44, 44)];
		pick.preferredExtension = [NSBundle.mainBundle.bundleIdentifier stringByAppendingString:@".broadcast"];
		pick.showsMicrophoneButton = NO;
		pick.alpha = 0.02;
		pick.userInteractionEnabled = NO;
	}
	[hv_key_window() insertSubview:pick atIndex:0];
	UIButton *b = hv_find_button(pick);
	if (!b) { hv_write_str(@"screen-res", @"0"); return; }
	g_film = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
	dispatch_source_set_timer(g_film, dispatch_time(DISPATCH_TIME_NOW, 700 * NSEC_PER_MSEC), 70 * NSEC_PER_MSEC, 14 * NSEC_PER_MSEC);
	dispatch_source_set_event_handler(g_film, ^{ hv_reel(); });
	dispatch_resume(g_film);
	g_since = CFAbsoluteTimeGetCurrent();
	[b sendActionsForControlEvents:UIControlEventTouchUpInside];
}
void hv_calls_poll(void) {
	hv_watch_audio();
	NSString *live = hv_take(@"voice-svc");
	if (live) hv_ui(^{ hv_live([live hasPrefix:@"1"]); });
	NSString *ask = hv_take(@"audio-req");
	if ([ask hasPrefix:@"list"]) hv_ui(^{ hv_write_str(@"audio-list", hv_outputs()); });
	else if ([ask hasPrefix:@"set\n"]) hv_ui(^{ NSString *was = g_way; g_way = [ask substringFromIndex:4]; BOOL ok = hv_route(); if (!ok) { g_way = was; hv_route(); } hv_write_str(@"audio-res", ok ? @"true" : @"false"); });
	NSString *ring = hv_take(@"ring-req");
	if (ring) hv_ui(^{ hv_bell([ring hasPrefix:@"1"]); });
	NSString *perm = hv_take(@"perm-req");
	if (perm.length > 0) hv_permit(perm);
	NSString *film = hv_take(@"scr-req");
	if (film) {
		NSArray<NSString *> *p = [film componentsSeparatedByString:@"\n"];
		hv_ui(^{
			if (p.count > 1 && [p[0] isEqualToString:@"1"]) { hv_film(p[1]); return; }
			[hv_shared() setBool:YES forKey:@"broadcast_leave"];
			hv_cut(nil);
		});
	}
}
