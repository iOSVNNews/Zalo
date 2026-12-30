// SPDX-License-Identifier: GPL-3.0-or-later
#import <Foundation/Foundation.h>

// A short foreground attempt may end before defaults are flushed. Store only
// a bounded count and a time, never a user, screen or message identifier.
static inline NSInteger PVPreviousStarts(id record, NSTimeInterval now) {
    if (![record isKindOfClass:NSDictionary.class] ||
        ![record[@"at"] isKindOfClass:NSNumber.class] ||
        ![record[@"count"] isKindOfClass:NSNumber.class]) return 0;
    NSTimeInterval age = now - [record[@"at"] doubleValue];
    NSInteger count = [record[@"count"] integerValue];
    return age >= 0 && age <= 900 && count >= 1 && count <= 3 ? count : 0;
}

static inline NSDictionary *PVRecoveryOverrides(void) {
    return @{ @"pvx.glass.inbox": @NO, @"pvx.glass.header": @NO, @"pvx.glass.bubble": @NO,
              @"pvx.glass.composer": @NO, @"pvx.glass.ls": @NO, @"pvx.glass.icontabs": @NO,
              @"pvx.season": @"off", @"pvx.appwall": @NO, @"pvx.wall": @NO, @"pvx.callwall": @NO,
              @"pvx.accent": @"", @"pvfont.family": @"", @"pvfont.scale": @1,
              @"pvx.faces": @"off", @"pvx.super.off": @YES };
}

static inline BOOL PVFontRecordValid(id row) {
    if (![row isKindOfClass:NSDictionary.class] || ![row[@"family"] isKindOfClass:NSString.class] ||
        ![row[@"family"] length] || ![row[@"files"] isKindOfClass:NSArray.class]) return NO;
    for (id file in row[@"files"]) {
        if (![file isKindOfClass:NSString.class] || ![file length] || [file containsString:@"/"] ||
            [file isEqual:@"."] || [file isEqual:@".."]) return NO;
    }
    return YES;
}
