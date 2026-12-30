// SPDX-License-Identifier: GPL-3.0-or-later
#import <UIKit/UIKit.h>
@class PVMenuItem;
FOUNDATION_EXPORT UIViewController *PVDeskPage(NSArray *toggles);
FOUNDATION_EXPORT UIViewController *PVPushPage(void);
FOUNDATION_EXPORT void PVDeskChat(UIViewController *vc, BOOL visible);
FOUNDATION_EXPORT void PVDeskScreen(UIViewController *vc);
FOUNDATION_EXPORT void PVDeskRow(UIView *cell);
FOUNDATION_EXPORT void PVDeskTabs(UITabBar *bar);
FOUNDATION_EXPORT void PVDeskBubble(UIView *cell, BOOL reuse);
FOUNDATION_EXPORT void PVDeskCover(UIViewController *vc);
FOUNDATION_EXPORT PVMenuItem *PVDeskPin(NSString *thread, BOOL group, NSString *name);
FOUNDATION_EXPORT void PVDeskQR(UIViewController *from, NSMutableDictionary *item, void (^refresh)(void));
FOUNDATION_EXPORT void PVDeskPreview(UIViewController *from, NSData *data, NSString *text, NSString *thread, BOOL group, NSString *name);
FOUNDATION_EXPORT void PVDeskCompose(NSString *action);
FOUNDATION_EXPORT NSString *PVDeskOwner(void);
FOUNDATION_EXPORT BOOL PVDeskOn(NSString *key);
