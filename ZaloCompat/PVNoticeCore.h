// SPDX-License-Identifier: GPL-3.0-or-later
// Which notices have been dealt with: { key: time }, kept by the app and by the notification
// extension. Written for Zalỏ Business by iOSVN.
#import <Foundation/Foundation.h>

enum { PVNoticesMost = 1500 };                   // the newest ones
static const double PVNoticesFor = 48 * 3600;    // Apple keeps a push no longer than this for most apps

static inline NSDictionary *PVNoticesKept(NSDictionary *all, double now) {
	NSMutableDictionary *kept = [NSMutableDictionary dictionary];
	for (NSString *k in all) {
		id at = all[k];
		if ([at isKindOfClass:NSNumber.class] && fabs(now - [at doubleValue]) <= PVNoticesFor) kept[k] = at;
	}
	if (kept.count > PVNoticesMost) {
		NSArray *old = [kept keysSortedByValueUsingSelector:@selector(compare:)];
		[kept removeObjectsForKeys:[old subarrayWithRange:NSMakeRange(0, kept.count - PVNoticesMost)]];
	}
	return kept;
}

#import <sys/file.h>
#import <fcntl.h>
#import <unistd.h>

static inline BOOL PVRecentNotice(id time, double now) {
    return [time isKindOfClass:NSNumber.class] && fabs(now - [time doubleValue]) <= PVNoticesFor;
}

// App and service can both be about to post, before either is in the delivered list.
// Store only message numbers and dates. Unavailable shared storage must not block delivery.
static inline BOOL PVNoticeClaim(NSURL *root, long long gid, BOOL releaseClaim) {
    if (!root || gid <= 0) return YES;
    NSURL *url = [root URLByAppendingPathComponent:@"pv-notice-claims.plist"];
    int fd = open([url.path stringByAppendingString:@".lock"].fileSystemRepresentation, O_CREAT|O_RDWR,0600);
    if (fd < 0) return YES;
    int tries = 0;
    while (flock(fd,LOCK_EX|LOCK_NB) != 0) {
        if (++tries >= 25) { close(fd); return YES; }
        usleep(2000);
    }
    BOOL fresh = YES;
    @try {
        NSString *key = [NSString stringWithFormat:@"%lld",gid];
        double now = NSDate.date.timeIntervalSince1970;
        NSMutableDictionary *d = [[NSDictionary dictionaryWithContentsOfURL:url] mutableCopy] ?: [NSMutableDictionary dictionary];
        fresh = !PVRecentNotice(d[key],now);
        if (releaseClaim || fresh) {
            if (releaseClaim) [d removeObjectForKey:key];
            else d[key] = @(now);
            NSData *bytes = [NSPropertyListSerialization dataWithPropertyList:PVNoticesKept(d,now) format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
            [bytes writeToURL:url options:NSDataWritingAtomic|NSDataWritingFileProtectionCompleteUntilFirstUserAuthentication error:NULL];
        }
    } @finally { flock(fd,LOCK_UN); close(fd); }
    return fresh;
}
