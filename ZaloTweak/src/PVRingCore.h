// SPDX-License-Identifier: GPL-3.0-or-later
#import <Foundation/Foundation.h>
// An in-app call has no CallKit ringtone even if the provider is configured.
static inline BOOL PVRingCanStart(BOOL callKitRinging, BOOL inApp, BOOL occupied) {
    return !occupied && !(callKitRinging && !inApp);
}
static inline BOOL PVRingReplacement(NSString *path) {
    if (![path containsString:@"/PVAppearance/"]) return NO;
    NSString *stem=path.lastPathComponent.stringByDeletingPathExtension;
    return [stem isEqual:@"ring"] || [stem hasPrefix:@"ring-ready-"];
}
