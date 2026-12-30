// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once
#import <Foundation/Foundation.h>

// Local wall clock, start included and end excluded. Equal times mean all day.
static inline BOOL PVRestAt(NSInteger minute, NSInteger start, NSInteger end) {
    if (minute < 0 || minute >= 1440 || start < 0 || start >= 1440 || end < 0 || end >= 1440) return NO;
    return start < end ? (minute >= start && minute < end) : (minute >= start || minute < end);
}

// Preserve the automatic default until the user makes an explicit choice.
static inline BOOL PVWantsBackground(NSNumber *choice, BOOL reply) {
    return choice ? choice.boolValue : reply;
}
