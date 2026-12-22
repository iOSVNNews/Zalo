// SPDX-License-Identifier: GPL-3.0-or-later
#import <UIKit/UIKit.h>

FOUNDATION_EXPORT NSString *const PVOriginalKeyForce; // BOOL, default NO: force quality=2 (ZepLaoModMilanVu)

@interface PVOriginal : NSObject
+ (BOOL)cloudAvailable;
+ (BOOL)forceOriginal;
+ (NSInteger)albumQuality;
+ (void)installForceHooks;
+ (void)offerFrom:(UIViewController *)chat;
@end
