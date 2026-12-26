// SPDX-License-Identifier: GPL-3.0-or-later
// What customers owe, without a phone. AlbumTests/remote.sh runs it.
#import "PVDebtCore.h"
static int bad, all;
#define CHECK(x) do { all++; if (!(x)) { bad++; printf("FAIL line %d: %s\n", __LINE__, #x); } } while (0)
int main(void) {
    @autoreleasepool {
        double now = 1800000000, day = 86400;
        NSMutableDictionary *a = [@{ @"id": @"a", @"amount": @500000, @"paid": @0, @"note": @"2 áo", @"date": @(now - 9 * day), @"due": @(now - 2 * day), @"every": @3 } mutableCopy];
        NSDictionary *b = @{ @"id": @"b", @"amount": @100000, @"paid": @100000, @"due": @(now + day) }, *c = @{ @"id": @"c", @"amount": @70000 }, *e = @{ @"id": @"e", @"amount": @30000, @"due": @(now + 4 * day), @"every": @0 };
        CHECK(PVDebtLeft(a) == 500000 && PVDebtLeft(b) == 0 && PVDebtLeft(nil) == 0 && PVDebtLeft((id)@"x") == 0 && PVDebtLeft(@{ @"amount": @"9" }) == 0);
        CHECK(PVDebtLate(a, now) && !PVDebtLate(b, now) && !PVDebtLate(c, now) && !PVDebtLate(e, now));
        NSArray *people = @[ @{ @"name": @"Lan", @"debts": @[ c, e, b ] }, @{ @"name": @"An", @"debts": @[ a ] }, @{ @"name": @"Ba" }, @{ @"name": @"Tư", @"debts": @"?" } ];
        CHECK(PVDebtOf(people[0]) == 100000 && PVDebtOf(people[2]) == 0 && PVDebtOf(people[3]) == 0);
        NSArray *open = PVDebtsOpen(people);
        CHECK(open.count == 3 && [open[0][@"debt"][@"id"] isEqual:@"a"] && [open[1][@"debt"][@"id"] isEqual:@"e"] && [open[2][@"debt"][@"id"] isEqual:@"c"]);
        CHECK([PVDebtTimes(a, now, 3) isEqual:(@[ @(now + day), @(now + 4 * day), @(now + 7 * day) ])]);       // late: goes on in its own rhythm
        CHECK([PVDebtTimes(e, now, 3) isEqual:@[ @(now + 4 * day) ]] && !PVDebtTimes(e, now + 5 * day, 3).count && !PVDebtTimes(b, now, 3).count && !PVDebtTimes(c, now, 3).count);
        CHECK([PVDebtTimes(a, now + day, 1).firstObject doubleValue] == now + 4 * day);                         // the very moment is over
        CHECK(PVDebtPay(a, 200000) == 300000 && PVDebtPay(a, -5) == 300000 && PVDebtPay(a, NAN) == 300000 && PVDebtPay(a, 9e9) == 0 && [a[@"paid"] doubleValue] == 500000 && !PVDebtTimes(a, now, 3).count);
        NSDictionary *k = PVDebtClean(@{ @"amount": @1000.4, @"paid": @5000, @"note": @" x ", @"date": @(now), @"due": @5, @"every": @2, @"more": @1 }, @"new");
        CHECK([k[@"id"] isEqual:@"new"] && [k[@"amount"] doubleValue] == 1000 && [k[@"paid"] doubleValue] == 1000 && [k[@"note"] isEqual:@"x"] && !k[@"due"] && [k[@"every"] intValue] == 0 && !k[@"more"]);
        for (id r in @[ @1, @{}, @{ @"amount": @-1, @"date": @(now) }, @{ @"amount": @1, @"date": @1 }, @{ @"amount": @1e13, @"date": @(now) }, @{ @"amount": @(NAN), @"date": @(now) } ]) CHECK(!PVDebtClean(r, @"n"));
        CHECK([PVDebtWords(@"Lan", @"300.000 đ", @"2 áo") containsString:@"Lan ơi, em nhắc nhẹ khoản 300.000 đ (2 áo)"] && [PVDebtWords(nil, @"1 đ", nil) containsString:@"anh/chị ơi"]);
        printf("DebtCheck: %d checks, %d failed\n", all, bad);
    }
    return bad != 0;
}
