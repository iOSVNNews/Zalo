// SPDX-License-Identifier: GPL-3.0-or-later
// Why no notifications arrive, and a report that keeps what matters. AlbumTests/remote.sh runs it.
#import "PVPushCore.h"
#import "PVDeskCore.h"
#import "PVRingCore.h"
#import "PVReportCore.h"
static int bad, all;
#define CHECK(x) do { all++; if (!(x)) { bad++; printf("FAIL line %d: %s\n", __LINE__, #x); } } while (0)
#define IS(x, y) CHECK([(x) ?: @"" isEqualToString:y])
int main(void) {
    @autoreleasepool {
        for (int ios=0;ios<2;ios++) for (int own=0;own<2;own++) for (int busy=0;busy<2;busy++)
            CHECK(PVRingCanStart(ios,own,busy)==(!busy && (own || !ios)));
        CHECK(PVRingReplacement(@"/Library/PVAppearance/ring-ready-123.caf"));
        CHECK(PVRingReplacement(@"/Library/PVAppearance/ring.mp3"));
        CHECK(!PVRingReplacement(@"/Library/PVAppearance/wait-ready-123.caf"));
        CHECK(!PVRingReplacement(@"/Documents/ring.mp3"));
        CHECK(!PVRingReplacement(nil));
        IS(PVDeskID(@"123",NO),@"u123"); IS(PVDeskID(@"g123",YES),@"g123");
        CHECK(!PVDeskID(@"g123",NO)); CHECK(!PVDeskID(@"",YES)); CHECK(!PVDeskID(@"../12",YES));
        CHECK(!PVDeskID((id)@123,YES)); CHECK(!PVDeskID(@"0",NO));
        CHECK(PVDeskRate(1.5)==1.5); CHECK(PVDeskRate(20)==1); CHECK(PVDeskRate(0)==1);
        NSArray *keys=@[@"a",@"b",@"c"], *saved=@[@"b",@"z",@"b",@"a"];
        CHECK([PVDeskOrder(saved,keys) isEqual:(@[ @"b",@"a",@"c" ])]);
        CHECK([PVDeskOrder(nil,keys) isEqual:keys]);
        CHECK(PVDeskSameDraft(@"1",@"1",@"2",@"2",@"a",@"a"));
        CHECK(!PVDeskSameDraft(@"1",@"2",@"2",@"2",@"a",@"a"));
        CHECK(!PVDeskSameDraft(@"1",@"1",@"2",@"3",@"a",@"a"));
        CHECK(!PVDeskSameDraft(@"1",@"1",@"2",@"2",@"a",@"b"));
        PVPushState fine = { .knowsRights = YES, .allowed = YES, .counts = YES, .received = 0, .missed = 0 }, s = fine;
        CHECK(!PVPushFault(@"production", PVPushName, fine));                       // just installed: nothing to say yet
        IS(PVPushFault(nil, PVPushName, fine), @"none");
        IS(PVPushFault(@"development", PVPushName, fine), @"development");
        IS(PVPushFault(@"production", @"com.example.zalo", fine), @"name");
        s = fine; s.received = 3;                                                    // they do arrive, whatever it looks like
        CHECK(!PVPushFault(nil, @"com.example.zalo", s));
        s.allowed = NO; IS(PVPushFault(@"production", PVPushName, s), @"off");
        s = fine; s.missed = 7; CHECK(!PVPushFault(@"production", PVPushName, s));
        s.missed = 8; IS(PVPushFault(@"production", PVPushName, s), @"silent");
        s.counts = NO; CHECK(!PVPushFault(@"production", PVPushName, s));            // jailbroken: the extension is Zalo's own
        s = fine; s.knowsRights = NO; CHECK(!PVPushFault(nil, PVPushName, s));
        s = fine; s.tokenFailed = YES; IS(PVPushFault(@"production", PVPushName, s), @"token");
        for (NSString *f in @[ @"off", @"none", @"development", @"name", @"token", @"silent" ]) CHECK(PVPushWords(f).length > 20);
        CHECK(!PVPushWords(nil));

        IS(PVLogTail(@"aaa\nbbb\nccc\n", 6), @"ccc\n");
        IS(PVLogTail(@"abc", 10), @"abc");
        IS(PVLogTail(nil, 10), @"");
        IS(PVReportEvents(@"a\n"), @"a\n");
        NSMutableString *events = [NSMutableString stringWithString:@"t ai: ask status=503\nt call: coming\nt reply: step=in\n"];
        [events appendString:@"t launch: ready\nt last run: signal=6\nt crash: test\n"];
        for (int i = 0; i < 6000; i++) [events appendString:@"t ui: another screen\n"];
        [events appendString:@"t call: over\n"];
        NSString *report = PVReportEvents(events);
        CHECK([report hasPrefix:@"t ai: ask status=503\nt call: coming\nt reply: step=in\n"]);
        CHECK([report containsString:@"launch: ready"] && [report containsString:@"last run:"] && [report containsString:@"crash:"]);
        CHECK([report hasSuffix:@"t call: over\n"] && report.length <= 55000);
        NSMutableString *panel = [NSMutableString stringWithString:@"-- Chat · 09:00:00\n"];
        for (int i = 0; i < 60; i++) [panel appendFormat:@"  nút UIButton %d,569 45x45 nền=không gọi=Emoji.tapItem: kính=không trong Emoji\n", i];
        [panel appendString:@"  nút UIButton 8,52 42x44 nền=không gọi=Chat.back kính=không trong Bar\n"];
        NSString *one = PVShortShots(@[ panel ], 38000);
        CHECK([one componentsSeparatedByString:@"Emoji.tapItem"].count == 4 && [one containsString:@"Chat.back"] && [one containsString:@"thêm 57 nút"]);
        NSMutableArray *shots = [NSMutableArray array];
        for (int i = 0; i < 90; i++) { NSMutableString *m = [NSMutableString stringWithFormat:@"-- Màn%d · 09:00:00\n", i]; for (int k = 0; k < 40; k++) [m appendFormat:@"  nút Lớp%d %d,1 45x45 nền=không gọi=A.b%d kính=không trong UIView\n", k, k, k]; [shots addObject:m]; }
        NSString *many = PVShortShots(shots, 38000);
        CHECK(many.length < 38100 && [many hasPrefix:@"-- Màn0 "] && [many containsString:@"(bỏ bớt "]);
        printf("PushCheck: %d checks, %d failed\n", all, bad);
    }
    return bad != 0;
}
