#pragma once
#import <UIKit/UIKit.h>
#define HV_GROUP @"group.com.amniscient.haven"
extern NSString *g_bdir;
NSString *hv_take(NSString *name);
void hv_write_str(NSString *name, NSString *val);
UIWindow *hv_key_window(void);
UIViewController *hv_top_vc(void);
void hv_ui(dispatch_block_t work);
NSString *hv_word(NSUInteger i, NSString *plain);
void hv_alerts_start(void);
void hv_alerts_poll(void);
void hv_calls_poll(void);
