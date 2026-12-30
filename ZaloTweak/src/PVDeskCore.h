// SPDX-License-Identifier: GPL-3.0-or-later
#import <Foundation/Foundation.h>
static inline NSArray *PVDeskOrder(id saved, NSArray *allowed) {
    NSMutableOrderedSet *list = [NSMutableOrderedSet orderedSet];
    if ([saved isKindOfClass:NSArray.class])
        for (id value in saved) if ([allowed containsObject:value]) [list addObject:value];
    [list addObjectsFromArray:allowed];
    return list.array;
}
static inline NSString *PVDeskID(NSString *thread, BOOL group) {
    if (![thread isKindOfClass:NSString.class]) return nil;
    if (group && [thread hasPrefix:@"g"]) thread = [thread substringFromIndex:1];
    if (!thread.length || thread.length > 19 || thread.longLongValue <= 0 ||
        ![[NSString stringWithFormat:@"%lld",thread.longLongValue] isEqual:thread]) return nil;
    return [(group ? @"g" : @"u") stringByAppendingString:thread];
}
static inline float PVDeskRate(float rate) {
    return rate == 1.25f || rate == 1.5f || rate == 2.f ? rate : 1.f;
}
static inline BOOL PVDeskSameDraft(NSString *owner, NSString *nowOwner, NSString *thread, NSString *nowThread, NSString *text, NSString *nowText) {
    return owner.length && [owner isEqual:nowOwner] && thread.length && [thread isEqual:nowThread] && [text isEqual:nowText];
}
