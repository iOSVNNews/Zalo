// SPDX-License-Identifier: GPL-3.0-or-later
// Why Apple's notifications do not get to this copy of Zalo. Foundation only: AlbumTests/PushCheck.m.
// Written for Zalỏ Business by iOSVN.
#import <Foundation/Foundation.h>

static NSString *const PVPushName = @"vn.com.vng.zingalo";   // what Zalo's server addresses its pushes to

typedef struct {
    BOOL knowsRights;        // iOS answered what the signature grants
    BOOL allowed;            // notifications are on in Settings (or not asked for yet)
    BOOL tokenFailed;        // iOS said it could not register
    BOOL counts;             // the notification extension is ours and has run: its count can be relied on
    unsigned long received;  // pushes that extension has had
    unsigned long missed;    // messages fetched on opening that nobody had been told of
} PVPushState;

/// nil when nothing is known to be wrong, else one word for it. What has arrived counts more than
/// what a signature looks like.
static inline NSString *PVPushFault(NSString *aps, NSString *name, PVPushState s) {
    if (!s.allowed) return @"off";
    if (s.counts && s.received > 0) return nil;
    if (s.knowsRights && !aps.length) return @"none";
    if ([aps isEqualToString:@"development"]) return @"development";
    if (name.length && ![name isEqualToString:PVPushName]) return @"name";
    if (s.tokenFailed) return @"token";
    if (s.counts && s.missed >= 8) return @"silent";
    return nil;
}
static inline NSString *PVPushWords(NSString *fault) {
    return @{
        @"off": @"Thông báo của Zalo đang tắt trong Cài đặt iPhone.",
        @"none": @"Chứng chỉ ký không có quyền nhận thông báo đẩy.",
        @"development": @"Chứng chỉ ký thuộc loại phát triển, máy chủ Zalo không gửi thông báo tới được.",
        @"name": @"Tên gói của Zalo đã bị đổi lúc ký, máy chủ Zalo không gửi thông báo tới được.",
        @"token": @"iPhone không đăng ký được với máy chủ thông báo của Apple.",
        @"silent": @"Máy này chưa nhận được thông báo nào từ Apple, dù đã có tin mới.",
    }[fault ?: @""];
}
