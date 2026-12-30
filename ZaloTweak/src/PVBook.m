// Zalo PV — iOSVN (iosvn.com.vn)
// Copyright (C) 2026 iOSVN
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This program is free software: you can redistribute it and/or modify it under
// the terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version. See the LICENSE file at the root of this repository.

#import "PVBook.h"
#include <math.h>
#import "PVLog.h"
#import "PVDebtCore.h"
#import <UserNotifications/UserNotifications.h>
#import <objc/runtime.h>
#import <objc/message.h>

NSString *const PVBookDidChange = @"PVBookDidChange";
NSString *const PVBizKeyFloatButton = @"pvbiz.floatbutton";
NSString *const PVBizKeyQuickButton = @"pvbiz.quickbutton";
NSString *const PVBizQuickButtonChanged = @"PVBizQuickButtonChanged";

NSString *PVBookFold(NSString *s) {
    NSString *f = [s ?: @"" stringByFoldingWithOptions:NSDiacriticInsensitiveSearch | NSCaseInsensitiveSearch | NSWidthInsensitiveSearch
                                                locale:[NSLocale localeWithLocaleIdentifier:@"vi_VN"]];
    return [[f stringByReplacingOccurrencesOfString:@"đ" withString:@"d"] stringByReplacingOccurrencesOfString:@"Đ" withString:@"d"].lowercaseString;
}

NSString *PVMoney(double v) {
    static NSNumberFormatter *f;
    if (!f) {
        f = [NSNumberFormatter new];
        f.numberStyle = NSNumberFormatterDecimalStyle;
        f.groupingSeparator = @".";
        f.maximumFractionDigits = 0;
    }
    return [[f stringFromNumber:@(v)] stringByAppendingString:@" đ"];
}

static NSString *PVNewId(void) { return [NSUUID UUID].UUIDString; }
static NSNumber *PVNow(void) { return @((long long)NSDate.date.timeIntervalSince1970); }

@implementation PVBook {
    NSMutableArray *_customers, *_templates;
    BOOL _loadFailed;
}

+ (instancetype)shared {
    static PVBook *b; static dispatch_once_t once;
    dispatch_once(&once, ^{ b = [PVBook new]; [b load]; });
    return b;
}

- (NSURL *)dir {
    NSURL *docs = [NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
    NSURL *d = [docs URLByAppendingPathComponent:@"PVBusiness" isDirectory:YES];
    [NSFileManager.defaultManager createDirectoryAtURL:d withIntermediateDirectories:YES attributes:nil error:nil];
    return d;
}
- (NSURL *)file { return [self.dir URLByAppendingPathComponent:@"book.json"]; }

static NSMutableArray *PVDeepMutable(id a) {
    if (![a isKindOfClass:NSArray.class]) return [NSMutableArray array];
    NSData *d = [NSJSONSerialization dataWithJSONObject:a options:0 error:nil];
    id m = d ? [NSJSONSerialization JSONObjectWithData:d options:NSJSONReadingMutableContainers | NSJSONReadingMutableLeaves error:nil] : nil;
    return [m isKindOfClass:NSMutableArray.class] ? m : [NSMutableArray array];
}

- (NSArray *)defaultTemplates {
    return @[
        @{ @"title": @"Chào khách", @"text": @"Dạ em chào {tên} ạ! Anh/chị cần em tư vấn sản phẩm nào ạ?" },
        @{ @"title": @"Báo giá", @"text": @"Dạ {tên} ơi, giá sản phẩm là ... Hiện bên em đang có ưu đãi ... Anh/chị lấy mấy cái để em lên đơn ạ?" },
        @{ @"title": @"Xin địa chỉ", @"text": @"Dạ {tên} cho em xin họ tên, số điện thoại và địa chỉ nhận hàng để em lên đơn nhé ạ." },
        @{ @"title": @"Chốt đơn", @"text": @"Dạ em đã lên đơn cho {tên} rồi ạ. Hàng sẽ giao trong 2–3 ngày, anh/chị để ý điện thoại giúp em nhé." },
        @{ @"title": @"Chuyển khoản", @"text": @"Dạ {tên} chuyển khoản giúp em vào số tài khoản: ... (chủ TK: ...), nội dung ghi số điện thoại nhé ạ." },
        @{ @"title": @"Cảm ơn", @"text": @"Cảm ơn {tên} đã ủng hộ shop ạ! Có gì cần anh/chị cứ nhắn em nhé." },
    ];
}

- (void)load {
    NSData *d = [NSData dataWithContentsOfURL:self.file];
    NSDictionary *root = d ? [NSJSONSerialization JSONObjectWithData:d options:0 error:nil] : nil;
    _loadFailed = [NSFileManager.defaultManager fileExistsAtPath:self.file.path] &&
        (![root isKindOfClass:NSDictionary.class] || ![root[@"customers"] isKindOfClass:NSArray.class] ||
        ![root[@"templates"] isKindOfClass:NSArray.class]);
    if (_loadFailed) PVLog(@"book: cannot load, refusing to overwrite");
    if (![root isKindOfClass:NSDictionary.class]) root = @{};
    _customers = PVDeepMutable(root[@"customers"]);
    _templates = PVDeepMutable(root[@"templates"] ?: [self defaultTemplates]);
    [NSUserDefaults.standardUserDefaults registerDefaults:@{ PVBizKeyFloatButton: @YES, PVBizKeyQuickButton: @YES }];
}

- (NSMutableArray *)customers { return _customers; }
- (NSMutableArray *)templates { return _templates; }

- (void)save { [self persistBook]; }
- (BOOL)persistBook {
    if (_loadFailed) return NO;
    NSDictionary *root = @{ @"version": @1, @"customers": _customers, @"templates": _templates };
    NSError *e = nil;
    NSData *d = [NSJSONSerialization dataWithJSONObject:root options:NSJSONWritingPrettyPrinted error:&e];
    if (!d || ![d writeToURL:self.file options:NSDataWritingAtomic | NSDataWritingFileProtectionCompleteUntilFirstUserAuthentication error:&e])
        { PVLog(@"book: save failed %ld", (long)e.code); return NO; }
    [NSNotificationCenter.defaultCenter postNotificationName:PVBookDidChange object:self];
    return YES;
}

- (NSArray *)allTags {
    NSMutableOrderedSet *s = [NSMutableOrderedSet orderedSetWithArray:@[ @"Khách mới", @"Khách quen", @"VIP", @"Chờ thanh toán", @"Đã chốt đơn", @"Cần gọi lại" ]];
    for (NSDictionary *c in _customers) for (NSString *t in c[@"tags"]) if ([t isKindOfClass:NSString.class] && t.length) [s addObject:t];
    return s.array;
}

- (NSArray *)orderStatuses { return @[ @"Mới", @"Đã chốt", @"Đang giao", @"Hoàn tất", @"Huỷ" ]; }

- (NSMutableDictionary *)newCustomerNamed:(NSString *)name zid:(NSString *)zid {
    NSMutableDictionary *c = [@{ @"id": PVNewId(), @"name": name.length ? name : @"Khách mới", @"phone": @"", @"zid": zid ?: @"",
                                 @"tags": [NSMutableArray arrayWithObject:@"Khách mới"], @"note": @"",
                                 @"orders": [NSMutableArray array], @"appts": [NSMutableArray array],
                                 @"created": PVNow(), @"updated": PVNow() } mutableCopy];
    [_customers insertObject:c atIndex:0];
    [self save];
    return c;
}

- (NSMutableDictionary *)customerForZid:(NSString *)zid {
    if (!zid.length) return nil;
    for (NSMutableDictionary *c in _customers) if ([c[@"zid"] isEqual:zid]) return c;
    return nil;
}

- (void)removeCustomer:(NSMutableDictionary *)c {
    for (NSDictionary *a in c[@"appts"]) [self cancelReminderFor:a];
    [_customers removeObject:c];
    [self save];
    if ([c[@"debts"] count]) [self remindOfDebts:NO];
}

- (void)touch:(NSMutableDictionary *)c {
    c[@"updated"] = PVNow();
    NSUInteger i = [_customers indexOfObjectIdenticalTo:c];
    if (i != NSNotFound && i != 0) { [_customers removeObjectAtIndex:i]; [_customers insertObject:c atIndex:0]; }
    [self save];
}

- (NSArray *)upcomingAppointments {
    NSMutableArray *out = [NSMutableArray array];
    double from = NSDate.date.timeIntervalSince1970 - 3600 * 12;
    for (NSDictionary *c in _customers)
        for (NSDictionary *a in c[@"appts"])
            if ([a[@"date"] doubleValue] >= from) [out addObject:@{ @"customer": c, @"appt": a }];
    [out sortUsingComparator:^NSComparisonResult(NSDictionary *x, NSDictionary *y) {
        return [x[@"appt"][@"date"] compare:y[@"appt"][@"date"]];
    }];
    return out;
}

- (void)scheduleReminderFor:(NSDictionary *)appt customer:(NSDictionary *)c {
    NSDate *when = [NSDate dateWithTimeIntervalSince1970:[appt[@"date"] doubleValue]];
    if (when.timeIntervalSinceNow < 5) return;
    UNUserNotificationCenter *center = UNUserNotificationCenter.currentNotificationCenter;
    [center requestAuthorizationWithOptions:UNAuthorizationOptionAlert | UNAuthorizationOptionSound completionHandler:^(BOOL ok, NSError *e) {
        if (!ok) { PVLog(@"book: notifications not allowed"); return; }
        UNMutableNotificationContent *n = [UNMutableNotificationContent new];
        n.title = [NSString stringWithFormat:@"Lịch hẹn: %@", c[@"name"] ?: @"khách"];
        n.body = [appt[@"note"] length] ? appt[@"note"] : @"Đến giờ hẹn với khách";
        n.sound = UNNotificationSound.defaultSound;
        NSDateComponents *dc = [NSCalendar.currentCalendar components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay | NSCalendarUnitHour | NSCalendarUnitMinute fromDate:when];
        UNCalendarNotificationTrigger *t = [UNCalendarNotificationTrigger triggerWithDateMatchingComponents:dc repeats:NO];
        NSString *rid = [@"pvbook." stringByAppendingString:appt[@"id"]];
        [center addNotificationRequest:[UNNotificationRequest requestWithIdentifier:rid content:n trigger:t] withCompletionHandler:^(NSError *err) {
            if (err) PVLog(@"book: reminder failed %@", err);
        }];
    }];
}

- (void)cancelReminderFor:(NSDictionary *)appt {
    if (![appt[@"id"] length]) return;
    [UNUserNotificationCenter.currentNotificationCenter removePendingNotificationRequestsWithIdentifiers:@[ [@"pvbook." stringByAppendingString:appt[@"id"]] ]];
}

// iOS keeps no more than 64 waiting notices for all of Zalo, so only the nearest ones are handed over;
// the others follow when these have come or the app is opened again.
- (void)remindOfDebts:(BOOL)ask {
    double now = NSDate.date.timeIntervalSince1970;
    NSMutableArray<NSDictionary *> *next = [NSMutableArray array];
    for (NSDictionary *one in PVDebtsOpen(_customers))
        for (NSNumber *at in PVDebtTimes(one[@"debt"], now, 3)) [next addObject:@{ @"at": at, @"debt": one[@"debt"], @"name": one[@"customer"][@"name"] ?: @"khách" }];
    [next sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) { return [a[@"at"] compare:b[@"at"]]; }];
    if (next.count > 20) [next removeObjectsInRange:NSMakeRange(20, next.count - 20)];
    NSMutableArray<UNNotificationRequest *> *want = [NSMutableArray array];
    NSDateFormatter *f = [NSDateFormatter new];
    f.dateFormat = @"dd/MM";
    for (NSDictionary *one in next) {
        NSDictionary *d = one[@"debt"];
        NSDate *when = [NSDate dateWithTimeIntervalSince1970:[one[@"at"] doubleValue]], *due = [NSDate dateWithTimeIntervalSince1970:[d[@"due"] doubleValue]];
        UNMutableNotificationContent *n = [UNMutableNotificationContent new];
        n.title = [@"Khách còn nợ: " stringByAppendingString:one[@"name"]];
        n.body = [NSString stringWithFormat:@"%@%@ · %@ %@", PVMoney(PVDebtLeft(d)), [d[@"note"] length] ? [@" · " stringByAppendingString:d[@"note"]] : @"",
            [when timeIntervalSinceDate:due] > 3600 ? @"quá hạn từ" : @"hẹn trả", [f stringFromDate:due]];
        n.sound = UNNotificationSound.defaultSound;
        NSDateComponents *dc = [NSCalendar.currentCalendar components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay | NSCalendarUnitHour | NSCalendarUnitMinute fromDate:when];
        [want addObject:[UNNotificationRequest requestWithIdentifier:[NSString stringWithFormat:@"pvdebt.%@.%lld", d[@"id"], [one[@"at"] longLongValue]] content:n
                                                             trigger:[UNCalendarNotificationTrigger triggerWithDateMatchingComponents:dc repeats:NO]]];
    }
    static NSUInteger round;
    NSUInteger mine = ++round;                       // a later call makes this one pointless
    UNUserNotificationCenter *center = UNUserNotificationCenter.currentNotificationCenter;
    [center getPendingNotificationRequestsWithCompletionHandler:^(NSArray<UNNotificationRequest *> *waiting) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (mine != round) return;
            NSMutableArray *old = [NSMutableArray array];
            for (UNNotificationRequest *r in waiting) if ([r.identifier hasPrefix:@"pvdebt."]) [old addObject:r.identifier];
            if (old.count) [center removePendingNotificationRequestsWithIdentifiers:old];
            void (^add)(void) = ^{
                for (UNNotificationRequest *r in want) [center addNotificationRequest:r withCompletionHandler:^(NSError *e) { if (e) PVLog(@"book: reminder failed %@", e); }];
            };
            if (!want.count) return;
            if (!ask) { add(); return; }
            [center requestAuthorizationWithOptions:UNAuthorizationOptionAlert | UNAuthorizationOptionSound completionHandler:^(BOOL ok, NSError *e) {
                if (!ok) { PVLog(@"book: notifications not allowed"); return; }
                dispatch_async(dispatch_get_main_queue(), ^{ if (mine == round) add(); });
            }];
        });
    }];
}

- (NSString *)fill:(NSString *)t name:(NSString *)name {
    NSString *n = name.length ? name : @"anh/chị";
    t = [t stringByReplacingOccurrencesOfString:@"{tên}" withString:n];
    return [t stringByReplacingOccurrencesOfString:@"{ten}" withString:n];
}

- (NSURL *)exportFile {
    NSDateFormatter *f = [NSDateFormatter new];
    f.dateFormat = @"yyyy-MM-dd";
    NSURL *u = [[NSURL fileURLWithPath:NSTemporaryDirectory()] URLByAppendingPathComponent:
                [NSString stringWithFormat:@"SoKhach-ZaloPV-%@-%@.json", [f stringFromDate:NSDate.date],NSUUID.UUID.UUIDString]];
    NSDictionary *root = @{ @"version": @1, @"customers": _customers, @"templates": _templates };
    if (_loadFailed) return nil;
    NSData *data = [NSJSONSerialization dataWithJSONObject:root options:0 error:nil];
    if (![data writeToURL:u options:NSDataWritingAtomic|NSDataWritingFileProtectionCompleteUntilFirstUserAuthentication error:nil]) return nil;
    return u;
}


#pragma mark - Import validation

// A backup is untrusted input: every field is type-checked and bounded, and
// unknown keys are dropped. A record that fails a required check is skipped.
static NSString *PVCleanStr(id v, NSUInteger max) {
    if (![v isKindOfClass:NSString.class]) return @"";
    NSString *s = [(NSString *)v stringByTrimmingCharactersInSet:NSCharacterSet.controlCharacterSet];
    return s.length > max ? [s substringToIndex:max] : s;
}
static NSNumber *PVCleanTime(id v) {
    if (![v isKindOfClass:NSNumber.class]) return nil;
    double t = [v doubleValue];
    if (!isfinite(t) || t < 946684800 || t > 4102444800) return nil;   // 2000 … 2100
    return @((long long)t);
}
static NSNumber *PVCleanAmount(id v) {
    if (![v isKindOfClass:NSNumber.class]) return nil;
    double a = [v doubleValue];
    if (!isfinite(a) || a < 0 || a > 1e12) return nil;
    return @(round(a));
}
static NSMutableDictionary *PVCleanCustomer(id raw) {
    if (![raw isKindOfClass:NSDictionary.class]) return nil;
    NSDictionary *c = raw;
    NSString *cid = PVCleanStr(c[@"id"], 64);
    if (!cid.length) return nil;
    NSMutableArray *tags = [NSMutableArray array];
    if ([c[@"tags"] isKindOfClass:NSArray.class])
        for (id t in c[@"tags"]) { NSString *x = PVCleanStr(t, 40); if (x.length && ![tags containsObject:x] && tags.count < 20) [tags addObject:x]; }
    NSMutableArray *orders = [NSMutableArray array];
    if ([c[@"orders"] isKindOfClass:NSArray.class])
        for (id o in c[@"orders"]) {
            if (![o isKindOfClass:NSDictionary.class] || orders.count >= 500) continue;
            NSNumber *amount = PVCleanAmount(o[@"amount"]), *date = PVCleanTime(o[@"date"]);
            NSString *title = PVCleanStr(o[@"title"], 200);
            if (!amount || !date || !title.length) continue;
            NSString *status = PVCleanStr(o[@"status"], 30);
            [orders addObject:[@{ @"id": PVCleanStr(o[@"id"], 64).length ? PVCleanStr(o[@"id"], 64) : NSUUID.UUID.UUIDString,
                                  @"title": title, @"amount": amount, @"status": status.length ? status : @"Mới", @"date": date } mutableCopy]];
        }
    NSMutableArray *appts = [NSMutableArray array];
    if ([c[@"appts"] isKindOfClass:NSArray.class])
        for (id a in c[@"appts"]) {
            if (![a isKindOfClass:NSDictionary.class] || appts.count >= 200) continue;
            NSNumber *date = PVCleanTime(a[@"date"]);
            if (!date) continue;
            [appts addObject:[@{ @"id": PVCleanStr(a[@"id"], 64).length ? PVCleanStr(a[@"id"], 64) : NSUUID.UUID.UUIDString,
                                 @"date": date, @"note": PVCleanStr(a[@"note"], 500) } mutableCopy]];
        }
    NSMutableArray *debts = [NSMutableArray array];
    if ([c[@"debts"] isKindOfClass:NSArray.class])
        for (id one in c[@"debts"]) { NSMutableDictionary *d = debts.count < 200 ? PVDebtClean(one, NSUUID.UUID.UUIDString) : nil; if (d) [debts addObject:d]; }
    NSString *name = PVCleanStr(c[@"name"], 120);
    NSNumber *created = PVCleanTime(c[@"created"]) ?: @((long long)NSDate.date.timeIntervalSince1970);
    return [@{ @"id": cid, @"name": name.length ? name : @"Khách mới", @"phone": PVCleanStr(c[@"phone"], 30),
               @"zid": PVCleanStr(c[@"zid"], 64), @"note": PVCleanStr(c[@"note"], 2000), @"tags": tags,
               @"orders": orders, @"appts": appts, @"debts": debts, @"created": created,
               @"updated": PVCleanTime(c[@"updated"]) ?: created } mutableCopy];
}

- (NSString *)importFromURL:(NSURL *)url {
    BOOL scoped = [url startAccessingSecurityScopedResource];
    NSData *d = [NSData dataWithContentsOfURL:url];
    if (scoped) [url stopAccessingSecurityScopedResource];
    NSDictionary *root = d ? [NSJSONSerialization JSONObjectWithData:d options:0 error:nil] : nil;
    if (![root isKindOfClass:NSDictionary.class] || ![root[@"customers"] isKindOfClass:NSArray.class])
        return @"Tệp này không phải bản sao lưu Sổ khách của Zalỏ Business.";
    if (_loadFailed) return @"Sổ cũ không đọc được. Dừng nhập để bảo vệ dữ liệu.";
    NSMutableArray *oldCustomers = _customers, *oldTemplates = _templates;
    _customers = [oldCustomers mutableCopy]; _templates = [oldTemplates mutableCopy];
    NSMutableSet *have = [NSMutableSet set];
    for (NSDictionary *c in _customers) if (c[@"id"]) [have addObject:c[@"id"]];
    NSUInteger added = 0, skipped = 0;
    for (id raw in root[@"customers"]) {
        NSMutableDictionary *c = PVCleanCustomer(raw);
        if (!c) { skipped++; continue; }
        if ([have containsObject:c[@"id"]] || _customers.count >= 20000) continue;
        [have addObject:c[@"id"]];
        [_customers addObject:c]; added++;
    }
    if ([root[@"templates"] isKindOfClass:NSArray.class]) {
        NSMutableSet *texts = [NSMutableSet set];
        for (NSDictionary *t in _templates) if (t[@"text"]) [texts addObject:t[@"text"]];
        for (id t in root[@"templates"]) {
            if (![t isKindOfClass:NSDictionary.class] || _templates.count >= 500) continue;
            NSString *text = PVCleanStr(t[@"text"], 4000), *title = PVCleanStr(t[@"title"], 80);
            if (!text.length || [texts containsObject:text]) continue;
            [texts addObject:text];
            NSMutableDictionary *entry=[@{ @"title": title.length ? title : @"Mẫu", @"text": text } mutableCopy];
            NSString *encoded=t[@"qrJPEG"];
            if ([encoded isKindOfClass:NSString.class] && encoded.length<=700000) {
                NSData *jpeg=[[NSData alloc] initWithBase64EncodedString:encoded options:0];
                if (jpeg.length>=4 && jpeg.length<=524288 && ((const unsigned char *)jpeg.bytes)[0]==0xff &&
                    ((const unsigned char *)jpeg.bytes)[1]==0xd8) entry[@"qrJPEG"]=encoded;
            }
            [_templates addObject:entry];
        }
    }
    if (![self persistBook]) {
        _customers = oldCustomers; _templates = oldTemplates;
        return @"Không ghi được sổ. Dữ liệu cũ vẫn được giữ.";
    }
    for (NSUInteger i = oldCustomers.count; i < _customers.count; i++) {
        NSDictionary *c = _customers[i];
        if ([c[@"appts"] isKindOfClass:NSArray.class])
            for (id a in c[@"appts"]) if ([a isKindOfClass:NSDictionary.class]) [self scheduleReminderFor:a customer:c];
    }
    [self remindOfDebts:YES];
    PVLog(@"book: imported %lu customers, skipped %lu", (unsigned long)added, (unsigned long)skipped);
    return nil;
}
@end

#pragma mark - Chat screen

static __weak UIViewController *gChat;

static id PVKV(id o, NSString *k) {
    if (!o) return nil;
    @try { return [o valueForKey:k]; } @catch (NSException *e) { return nil; }
}

@implementation PVChat
+ (UIViewController *)current { return gChat.viewIfLoaded.window ? gChat : nil; }
+ (void)setCurrent:(UIViewController *)vc { gChat = vc; }

+ (NSString *)threadId {
    UIViewController *vc = self.current;
    for (NSString *k in @[ @"rt_threadId", @"threadId", @"toUserID" ]) {
        id v = PVKV(vc, k);
        if ([v isKindOfClass:NSString.class] && [v length]) return v;
    }
    return nil;
}

+ (NSString *)displayName {
    id v = PVKV(self.current, @"displayName");
    if ([v isKindOfClass:NSString.class] && [v length]) return v;
    NSString *t = self.current.title ?: self.current.navigationItem.title;
    return t.length ? t : nil;
}

+ (BOOL)isGroup {
    Class g = NSClassFromString(@"ChatGroupViewController");
    return g && [self.current isKindOfClass:g];
}

+ (BOOL)insertText:(NSString *)text {
    UIPasteboard.generalPasteboard.string = text;
    id tv = PVKV(self.current, @"textView");
    if (!tv || ![tv respondsToSelector:@selector(setText:)]) return NO;
    @try {
        NSString *old = [tv respondsToSelector:@selector(text)] ? [tv text] : nil;
        NSString *now = old.length ? [old stringByAppendingFormat:@" %@", text] : text;
        [tv setText:now];
        id inner = PVKV(tv, @"internalTextView");
        if ([inner isKindOfClass:UITextView.class]) {
            UITextView *v = inner;
            if (![v.text isEqualToString:now]) v.text = now;
            [NSNotificationCenter.defaultCenter postNotificationName:UITextViewTextDidChangeNotification object:v];
            if ([v.delegate respondsToSelector:@selector(textViewDidChange:)]) [v.delegate textViewDidChange:v];
            [v becomeFirstResponder];
        }
        return YES;
    } @catch (NSException *e) {
        PVLog(@"book: insert failed %@", e.reason);
        return NO;
    }
}
@end
