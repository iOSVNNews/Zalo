// SPDX-License-Identifier: GPL-3.0-or-later
// Which notices are still remembered, without a phone. AlbumTests/remote.sh runs it.
#import "../ZaloCompat/PVNoticeCore.h"
static int bad, all;
#define CHECK(x) do { all++; if (!(x)) { bad++; printf("FAIL line %d: %s\n", __LINE__, #x); } } while (0)
int main(void) {
    @autoreleasepool {
        double now = 1800000000, hour = 3600;
        NSDictionary *d = PVNoticesKept(@{ @"late": @(now - 11 * 60), @"night": @(now - 9 * hour), @"old": @(now - 49 * hour), @"clock": @(now + 60 * hour), @"odd": @"x" }, now);
        CHECK(d.count == 2 && d[@"late"] && d[@"night"]);   // ten minutes were the limit before
        CHECK(PVNoticesKept(nil, now).count == 0);
        NSMutableDictionary *many = [NSMutableDictionary dictionary];
        for (int i = 0; i < PVNoticesMost + 300; i++) many[[NSString stringWithFormat:@"%d", i]] = @(now - i);
        d = PVNoticesKept(many, now);
        CHECK(d.count == PVNoticesMost && d[@"0"] && d[@"1499"] && !d[@"1500"] && !d[@"1799"]);   // the oldest go first
        NSData *file = [NSPropertyListSerialization dataWithPropertyList:@{ @"done": d } format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil];
        CHECK(file.length && file.length < 120000);
        NSURL *tmp = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString] isDirectory:YES];
        CHECK([NSFileManager.defaultManager createDirectoryAtURL:tmp withIntermediateDirectories:YES attributes:nil error:nil]);
        CHECK(PVNoticeClaim(nil,7,NO) && PVNoticeClaim(tmp,0,NO));
        CHECK(PVNoticeClaim(tmp,7,NO) && !PVNoticeClaim(tmp,7,NO));
        CHECK(PVNoticeClaim(tmp,8,NO));
        PVNoticeClaim(tmp,7,YES);
        CHECK(PVNoticeClaim(tmp,7,NO) && !PVNoticeClaim(tmp,8,NO));
        CHECK(!PVRecentNotice(@(now - 49*hour),now) && PVRecentNotice(@(now - hour),now));
        __block int winners = 0;
        dispatch_apply(6,dispatch_get_global_queue(QOS_CLASS_DEFAULT,0),^(size_t i){
            if (PVNoticeClaim(tmp,42,NO)) @synchronized(tmp) { winners++; }
        });
        CHECK(winners == 1);
        [NSFileManager.defaultManager removeItemAtURL:tmp error:nil];
        printf("%d checks, %d failed\n", all, bad);
    }
    return bad != 0;
}
