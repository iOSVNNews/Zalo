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
