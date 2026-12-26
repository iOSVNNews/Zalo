// SPDX-License-Identifier: GPL-3.0-or-later
// What a customer still owes: how much is left, when the owner is reminded, what to write to the
// customer. Foundation only, so it can be tried on any computer (AlbumTests/DebtCheck.m).
//
// A debt lies in the customer's "debts": {id, amount, paid, note, date, due, every}. due (seconds
// since 1970) may be missing; every: days between two reminders after that, 0 for one only.
#import <Foundation/Foundation.h>

static inline double PVDebtNumber(id v) { return [v isKindOfClass:NSNumber.class] && isfinite([v doubleValue]) ? [v doubleValue] : 0; }
static inline double PVDebtLeft(NSDictionary *d) { return [d isKindOfClass:NSDictionary.class] ? MAX(0, PVDebtNumber(d[@"amount"]) - PVDebtNumber(d[@"paid"])) : 0; }
static inline BOOL PVDebtLate(NSDictionary *d, double now) { return PVDebtLeft(d) > 0 && PVDebtNumber(d[@"due"]) > 0 && PVDebtNumber(d[@"due"]) < now; }
static inline double PVDebtOf(NSDictionary *customer) {
    double sum = 0;
    if ([customer[@"debts"] isKindOfClass:NSArray.class]) for (id d in customer[@"debts"]) sum += PVDebtLeft(d);
    return sum;
}
/// {customer, debt} of everything unpaid: what is late first, then by day, those without a day last.
static inline NSArray<NSDictionary *> *PVDebtsOpen(NSArray *customers) {
    NSMutableArray *all = [NSMutableArray array];
    for (NSDictionary *c in customers) if ([c[@"debts"] isKindOfClass:NSArray.class])
        for (id d in c[@"debts"]) if (PVDebtLeft(d) > 0) [all addObject:@{ @"customer": c, @"debt": d }];
    [all sortWithOptions:NSSortStable usingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        double x = PVDebtNumber(a[@"debt"][@"due"]) ?: 1e15, y = PVDebtNumber(b[@"debt"][@"due"]) ?: 1e15;
        return x < y ? NSOrderedAscending : x > y ? NSOrderedDescending : NSOrderedSame;
    }];
    return all;
}
/// The next times to remind of it, soonest first, none once it is paid.
static inline NSArray<NSNumber *> *PVDebtTimes(NSDictionary *d, double now, NSUInteger most) {
    double at = PVDebtNumber(d[@"due"]), step = PVDebtNumber(d[@"every"]) * 86400;
    NSMutableArray *all = [NSMutableArray array];
    if (PVDebtLeft(d) <= 0 || at <= 0) return all;
    if (at < now + 5) {
        if (step <= 0) return all;
        at += ceil((now + 5 - at) / step) * step;
    }
    while (all.count < most) { [all addObject:@(at)]; if (step <= 0) break; at += step; }
    return all;
}
/// A payment: never more than is left. Returns what is left after it.
static inline double PVDebtPay(NSMutableDictionary *d, double paid) {
    if (paid > 0 && isfinite(paid)) d[@"paid"] = @(MIN(PVDebtNumber(d[@"amount"]), PVDebtNumber(d[@"paid"]) + paid));
    return PVDebtLeft(d);
}
/// One record out of a backup, which may hold anything. nil: no debt.
static inline NSMutableDictionary *PVDebtClean(id raw, NSString *spare) {
    if (![raw isKindOfClass:NSDictionary.class]) return nil;
    double amount = round(PVDebtNumber(raw[@"amount"])), due = PVDebtNumber(raw[@"due"]), date = PVDebtNumber(raw[@"date"]), every = PVDebtNumber(raw[@"every"]);
    BOOL (^day)(double) = ^BOOL(double t) { return t >= 946684800 && t <= 4102444800; };       // 2000 to 2100
    if (amount <= 0 || amount > 1e12 || !day(date)) return nil;
    NSString *(^words)(id, NSUInteger) = ^NSString *(id v, NSUInteger most) {
        NSString *s = [v isKindOfClass:NSString.class] ? [v stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet] : @"";
        return s.length > most ? [s substringToIndex:[s rangeOfComposedCharacterSequenceAtIndex:most].location] : s;
    };
    NSString *ident = words(raw[@"id"], 64);
    NSMutableDictionary *d = [@{ @"id": ident.length ? ident : spare, @"amount": @(amount), @"paid": @(MIN(amount, MAX(0, round(PVDebtNumber(raw[@"paid"]))))),
                                 @"note": words(raw[@"note"], 200), @"date": @((long long)date), @"every": @(every == 1 || every == 3 || every == 7 ? every : 0) } mutableCopy];
    if (day(due)) d[@"due"] = @((long long)due);
    return d;
}
/// A friendly line to the customer. Nothing sends it: the owner does, or does not.
static inline NSString *PVDebtWords(NSString *name, NSString *left, NSString *note) {
    return [NSString stringWithFormat:@"Dạ %@ ơi, em nhắc nhẹ khoản %@%@ mình còn để lại ạ. Khi nào tiện anh/chị chuyển giúp em nhé. Em cảm ơn ạ!",
        name.length ? name : @"anh/chị", left, note.length ? [NSString stringWithFormat:@" (%@)", note] : @""];
}
