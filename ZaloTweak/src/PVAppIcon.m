// Zalo PV — iOSVN (iosvn.com.vn)
// Copyright (C) 2026 iOSVN
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Other icons for the Home Screen. They lie in the IPA itself (Packaging/icons), where iOS
// wants them: an IPA made with only the dylib has none, and the page says so.
#import "PVArt.h"
#import "PVMenu.h"
#import "PVBookUI.h"
#import "PVLog.h"

static NSArray<NSArray<NSString *> *> *icons(void) {
    static NSArray *all; static dispatch_once_t once;
    dispatch_once(&once,^{
        NSDictionary *there = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleIcons"][@"CFBundleAlternateIcons"];
        NSMutableArray *found = [NSMutableArray array];
        for (NSArray *one in @[ @[ @"PV_Cam", @"Cam iOSVN" ], @[ @"PV_Bien_Xanh", @"Biển xanh" ], @[ @"PV_Liquid_Glass", @"Liquid Glass" ], @[ @"PV_Kim_Cuong", @"Kim cương" ], @[ @"PV_Vang_Den", @"Vàng đen" ], @[ @"PV_Neon", @"Neon" ],
                                @[ @"PV_Cuc_Quang", @"Cực quang" ], @[ @"PV_Hoang_Hon", @"Hoàng hôn" ], @[ @"PV_Tet", @"Tết" ], @[ @"PV_Noel", @"Noel" ] ])
            if ([there isKindOfClass:NSDictionary.class] && there[one[0]]) [found addObject:one];
        all = found;
    });
    return all;
}
static NSString *now(void) { return UIApplication.sharedApplication.alternateIconName; }
NSString *PVAppIconName(void) {
    for (NSArray<NSString *> *one in icons()) if ([one[0] isEqual:now()]) return one[1];
    return @"Mặc định";
}
static UIImage *picture(NSString *name) {
    if (!name) {
        NSArray *files = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleIcons"][@"CFBundlePrimaryIcon"][@"CFBundleIconFiles"];
        name = [files isKindOfClass:NSArray.class] ? files.lastObject : nil;
    }
    return name ? [UIImage imageNamed:name] : nil;
}
@interface PVAppIconCtl : PVMenuController
@end
@implementation PVAppIconCtl
- (void)viewDidLoad { [super viewDidLoad]; self.title = @"Biểu tượng ứng dụng"; }
- (void)use:(NSString *)name { [self use:name tries:3]; }
- (void)use:(NSString *)name tries:(int)tries {
    if (name == now() || [name isEqual:now()]) return;
    __weak typeof(self) weak = self;
    [UIApplication.sharedApplication setAlternateIconName:name completionHandler:^(NSError *error) {
        dispatch_async(dispatch_get_main_queue(),^{
            PVLog(@"app icon: %@ %@",name ?: @"default",error ? [NSString stringWithFormat:@"failed %@ %ld",error.domain,(long)error.code] : @"set");
            // iOS turns a change down while it is busy with the one before it.
            if (error && tries > 1) { dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(.7*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ [weak use:name tries:tries-1]; }); return; }
            if (error) [PVBookUI toast:@"iOS không cho đổi biểu tượng"];
            [weak refresh];
        });
    }];
}
- (PVMenuItem *)row:(NSString *)name title:(NSString *)title {
    BOOL used = name == now() || [name isEqual:now()];
    __weak typeof(self) weak = self;
    PVMenuItem *row = [PVMenuItem row:title symbol:@"app.fill" tone:PVToneOrange value:used ? @"Đang dùng" : nil tap:^(__unused UIView *from) { [weak use:name]; }];
    row.picture = picture(name);
    row.leaves = NO;
    return row;
}
- (NSArray<PVMenuSection *> *)sections {
    NSMutableArray *rows = [NSMutableArray arrayWithObject:[self row:nil title:@"Mặc định"]];
    for (NSArray<NSString *> *one in icons()) [rows addObject:[self row:one[0] title:one[1]]];
    return @[ [PVMenuSection title:nil style:PVMenuRows items:rows footer:rows.count > 1 && UIApplication.sharedApplication.supportsAlternateIcons ? @"Hình do iOSVN vẽ. iOS sẽ báo một lần mỗi khi đổi." : @"Bản đang cài không kèm biểu tượng khác. Hãy cài IPA Zalỏ của iOSVN."] ];
}
@end
UIViewController *PVAppIconController(void) { return [PVAppIconCtl new]; }
