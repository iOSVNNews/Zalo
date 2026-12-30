// SPDX-License-Identifier: GPL-3.0-or-later
// Keeps a report short enough to be sent whole. Two reports in a row held nothing but buttons: the
// list of them was longer than all that may be sent, and what had happened was cut off in front.
// Foundation only: AlbumTests/PushCheck.m. Written for Zalỏ Business by iOSVN.
#import <Foundation/Foundation.h>

/// The end of a log, from the start of a line.
static inline NSString *PVLogTail(NSString *log, NSUInteger most) {
    if (log.length <= most) return log ?: @"";
    NSRange line = [log rangeOfString:@"\n" options:0 range:NSMakeRange(log.length - most, most)];
    return line.location == NSNotFound ? [log substringFromIndex:[log rangeOfComposedCharacterSequenceAtIndex:log.length - most].location]
                                       : [log substringFromIndex:NSMaxRange(line)];
}
// Reserve a little space for recent AI, reply and call events if screen or push logs crowd them out.
// Input has already passed the allowlist, redaction and time limit.
static inline NSString *PVReportEvents(NSString *safe) {
    if (safe.length <= 55000) return safe ?: @"";
    NSString *tail = PVLogTail(safe, 50000);
    NSString *earlier = [safe substringToIndex:safe.length - tail.length];
    NSMutableString *important = [NSMutableString string];
    [earlier enumerateLinesUsingBlock:^(NSString *line, BOOL *stop) {
        if ([line containsString:@" ai: "] || [line containsString:@" reply: "] || [line containsString:@" call: "] ||
            [line containsString:@" style: ring "] || [line containsString:@" launch: "] || [line containsString:@" last run: "] || [line containsString:@" crash: "])
            [important appendFormat:@"%@\n", line];
    }];
    NSString *extra = PVLogTail(important, 5000);
    return [extra stringByAppendingString:tail];
}

// "  nút UIButton 5,569 45x45 nền=… gọi=A.b: …": the class and what it calls.
static inline NSString *PVButtonKind(NSString *line) {
    NSArray<NSString *> *parts = [line componentsSeparatedByString:@" "];
    NSString *call = @"";
    for (NSString *p in parts) if ([p hasPrefix:@"gọi="]) call = p;
    return parts.count > 3 ? [NSString stringWithFormat:@"%@ %@ %@", parts[2], parts[3], call] : line;
}
/// Screens, the newest first. Of buttons that are alike (a panel of emoji) three are enough.
static inline NSString *PVShortShots(NSArray<NSString *> *shots, NSUInteger most) {
    NSMutableString *out = [NSMutableString string];
    NSUInteger left = 0;
    for (NSString *shot in shots) {
        NSMutableString *one = [NSMutableString string];
        NSCountedSet *seen = [NSCountedSet set];
        NSUInteger more = 0;
        for (NSString *line in [shot componentsSeparatedByString:@"\n"]) {
            if (!line.length) continue;
            if ([line hasPrefix:@"  "]) {
                NSString *kind = PVButtonKind(line);
                [seen addObject:kind];
                if ([seen countForObject:kind] > 3) { more++; continue; }
            }
            [one appendFormat:@"%@\n", line];
        }
        if (more) [one appendFormat:@"  … thêm %lu nút giống vậy\n", (unsigned long)more];
        if (out.length + one.length > most) { left++; continue; }
        [out appendString:one];
    }
    if (left) [out appendFormat:@"(bỏ bớt %lu màn hình)\n", (unsigned long)left];
    return out;
}
