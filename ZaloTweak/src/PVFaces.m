// Zalo PV — iOSVN (iosvn.com.vn)
// Copyright (C) 2026 iOSVN
// SPDX-License-Identifier: GPL-3.0-or-later
//
// The faces drawn for Facebook VN, over Zalo's own wherever a reaction is shown: the row under
// a held message, the chip on a bubble, the list of who reacted. Zalo's picture stays
// underneath, unseen, and what is sent is Zalo's own reaction.
#import "PVArt.h"
#import "PVBookUI.h"
#import "PVLog.h"
#import <ImageIO/ImageIO.h>
#import <objc/message.h>
#import <objc/runtime.h>

static NSString *const kSet = @"pvx.faces";                            // "1" to "13", "off"; nothing chosen: only the season's
static const int kSets = 13;
static NSString *const kNames[] = { @"Kẹo bóng", @"Mochi", @"Kiểu Facebook", @"Mèo con", @"Thỏ con", @"Gấu con", @"Ngôi sao", @"Ma nhỏ", @"Nhãn dán", @"Đèn neon", @"Kim cương", @"Tết", @"Noel" };
static NSUserDefaults *prefs(void) { return NSUserDefaults.standardUserDefaults; }
static BOOL still(void) { return UIAccessibilityIsReduceMotionEnabled() || NSProcessInfo.processInfo.lowPowerModeEnabled; }
static NSString *chosen(void) {
    NSString *season = PVSeason();
    if (season) return season;
    NSString *set = [prefs() stringForKey:kSet];
    return set.integerValue >= 1 && set.integerValue <= kSets ? set : nil;
}
// Zalo names a reaction by the letters once typed for it. The six in the row under a message have a
// face made of moving parts; the others one picture each, by Zalo's own number for them.
static NSString *faceOf(NSString *icon) {
    static NSDictionary *all; static dispatch_once_t once;
    dispatch_once(&once,^{
        NSMutableDictionary *names = [@{ @"/-heart": @"love", @"/-strong": @"like", @":>": @"haha", @":o": @"wow", @":-((": @"sad", @":-h": @"angry" } mutableCopy];
        NSArray *letters = @[ @":d", @"b-)", @":')", @"", @":))", @":-bye", @"$-)", @":)", @":$", @";p", @"/-showlove", @";-d", @":b", @":-*", @":*", @":3", @":p", @";g", @"8-)", @":;", @";-)", @"x-)", @":v", @";f", @";d",
            @":-l", @":-<", @":|", @":l", @":-r", @";-x", @":handclap", @":-dig", @">-|", @":(", @";o", @"p-(", @":--|", @":((", @"8*", @";!", @":!", @"", @"", @";-s", @":q", @";xx", @";-/", @";?", @"",
            @";-a", @"8*)", @":x", @"--b", @":wipe", @"&-(", @":~", @":-f", @":t", @"|-)", @":-o", @":z", @";-!", @"/-beer", @"/-coffee", @"/-rose", @"/-fade", @"/-bd", @"/-bome", @"/-cake", @"", @"/-break", @"/-shit", @"/-li", @"",
            @"/-weak", @"/-ok", @"/-v", @"/-thanks", @"/-punch", @"/-share", @"_()_", @"/-no", @"/-bad", @"/-loveu", @"/-flag", @":-|", @":+", @";8" ];
        [letters enumerateObjectsUsingBlock:^(NSString *one, NSUInteger i, __unused BOOL *stop) { if (one.length) names[one] = [NSString stringWithFormat:@"%lu",(unsigned long)i + 1]; }];
        all = names;
    });
    return [icon isKindOfClass:NSString.class] ? all[icon.lowercaseString] : nil;
}
static BOOL numbered(NSString *face) { return face.integerValue > 0; }
static NSString *baseOf(NSString *set, NSString *face) { return numbered(face) ? [NSString stringWithFormat:@"z_%@_%@",set,face] : [NSString stringWithFormat:@"%@_%@_base",set,face]; }
static UIImage *art(NSString *name) { return PVArt(name); }
static void logOnce(NSString *line) {
    static NSMutableSet *said;
    if (!said) said = [NSMutableSet set];
    if (said.count > 60 || [said containsObject:line]) return;
    [said addObject:line];
    PVLog(@"%@", line);
}
// A cut stone rocks in place, and the light runs from face to face: sixteen pictures of it, traced
// one by one, in a sheet of four by four. Nil where a face has none and stands still.
static NSArray *turning(NSString *name) {
    static NSCache<NSString *,NSArray *> *kept; static dispatch_once_t once;
    dispatch_once(&once,^{ kept = [NSCache new]; kept.countLimit = 9; });
    NSArray *frames = [kept objectForKey:name];
    if (frames) return frames.count ? frames : nil;
    NSMutableArray *all = [NSMutableArray array];
    NSData *film = PVArtData([@"turn_" stringByAppendingString:name]);
    CGImageSourceRef source = film ? CGImageSourceCreateWithData((__bridge CFDataRef)film,NULL) : NULL;
    CGImageRef sheet = source ? CGImageSourceCreateImageAtIndex(source,0,NULL) : NULL;
    size_t cell = sheet ? CGImageGetWidth(sheet) / 4 : 0;
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    // Drawn out one by one: a crop would keep the sheet, and unpack it again on the main thread.
    for (int i = 0; cell > 8 && i < 16; i++) {
        CGContextRef c = CGBitmapContextCreate(NULL,cell,cell,8,0,space,kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little);
        if (!c) break;
        CGContextDrawImage(c,CGRectMake(-(CGFloat)(i % 4) * cell,-(CGFloat)(3 - i / 4) * cell,4 * cell,4 * cell),sheet);
        CGImageRef one = CGBitmapContextCreateImage(c);
        CGContextRelease(c);
        if (one) [all addObject:CFBridgingRelease(one)];
    }
    CGColorSpaceRelease(space);
    if (sheet) CGImageRelease(sheet);
    if (source) CFRelease(source);
    if (all.count != 16) [all removeAllObjects];
    [kept setObject:all forKey:name];
    return all.count ? all : nil;
}
static BOOL festive(NSString *set) { return set.integerValue == 12 || set.integerValue == 13; }   // each face one picture
static BOOL glittering(NSString *set) { return [set isEqual:@"11"]; }
static NSString *const kGlasses = @"11_haha_top";                      // of the laughing stone, a picture of their own

#pragma mark - One face

@interface PVFaceLayer : CALayer
@property(nonatomic,strong) CALayer *base, *part, *top, *shine;
@property(nonatomic,strong) NSArray<CALayer *> *sparks;
@end
@implementation PVFaceLayer
@end

// Seven faces that never rest, at the full rate of the screen and over a film, held up stories.
static void slowly(CAAnimation *a) { if (@available(iOS 15.0, *)) a.preferredFrameRateRange = CAFrameRateRangeMake(15,30,30); }
static CAKeyframeAnimation *move(NSString *path, NSArray<NSNumber *> *values, double seconds) {
    CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:path];
    a.values = values; a.duration = seconds; a.repeatCount = HUGE_VALF; a.removedOnCompletion = NO;
    a.calculationMode = kCAAnimationCubic;
    slowly(a);
    return a;
}
static void enliven(PVFaceLayer *f, NSString *name, CGFloat side) {
    if (still()) return;
    CALayer *b = f.base, *p = f.part;
    if ([name isEqual:@"like"]) {
        [p addAnimation:move(@"transform.rotation.z",@[@0,@-.30,@.10,@-.05,@0,@0],1.7) forKey:@"a"];
        [p addAnimation:move(@"transform.scale",@[@1,@1.12,@1.02,@1,@1,@1],1.7) forKey:@"b"];
    } else if ([name isEqual:@"love"]) [p addAnimation:move(@"transform.scale",@[@1,@1.2,@.96,@1.12,@1,@1],1.25) forKey:@"a"];
    else if ([name isEqual:@"care"]) {
        [f addAnimation:move(@"transform.rotation.z",@[@-.09,@.09,@-.09],2.2) forKey:@"a"];
        [p addAnimation:move(@"transform.scale",@[@1,@1.09,@1,@1.09,@1],2.2) forKey:@"b"];
    } else if ([name isEqual:@"haha"]) {
        [f addAnimation:move(@"transform.rotation.z",@[@0,@-.12,@.10,@-.08,@.06,@0,@0],1.5) forKey:@"a"];
        [p addAnimation:move(@"transform.scale.y",@[@1,@1.13,@.95,@1.1,@1,@1],1.5) forKey:@"b"];
    } else if ([name isEqual:@"wow"]) {
        [p addAnimation:move(@"transform.scale",@[@.9,@1.1,@1.06,@.9],1.9) forKey:@"a"];
        [f addAnimation:move(@"transform.translation.y",@[@0,@(-side * .05),@0],1.9) forKey:@"b"];
    } else if ([name isEqual:@"sad"]) {
        [b addAnimation:move(@"transform.rotation.z",@[@-.06,@.06,@-.06],2.8) forKey:@"a"];
        [p addAnimation:move(@"transform.translation.y",@[@(-side * .06),@(side * .08),@(side * .16)],1.8) forKey:@"b"];
        [p addAnimation:move(@"opacity",@[@0,@1,@1,@0],1.8) forKey:@"c"];
    } else if ([name isEqual:@"angry"]) {
        [f addAnimation:move(@"transform.translation.x",@[@0,@(-side * .03),@(side * .03),@(-side * .03),@(side * .02),@0,@0,@0],1.1) forKey:@"a"];
        [p addAnimation:move(@"transform.translation.y",@[@0,@(side * .025),@0,@0],1.1) forKey:@"b"];
    }
}

// A picture that cannot be taken apart moves as a whole, and petals or snow come down over it.
static void sway(PVFaceLayer *f, NSString *name, CGFloat side, NSString *set) {
    if (still()) return;
    if ([name isEqual:@"love"]) [f addAnimation:move(@"transform.scale",@[@1,@1.10,@.98,@1.07,@1,@1],1.4) forKey:@"a"];
    else if ([name isEqual:@"like"]) [f addAnimation:move(@"transform.rotation.z",@[@0,@-.16,@.07,@-.04,@0,@0],1.9) forKey:@"a"];
    else if ([name isEqual:@"haha"]) [f addAnimation:move(@"transform.rotation.z",@[@0,@-.12,@.10,@-.08,@.06,@0,@0],1.5) forKey:@"a"];
    else if ([name isEqual:@"care"]) [f addAnimation:move(@"transform.rotation.z",@[@-.08,@.08,@-.08],2.2) forKey:@"a"];
    else if ([name isEqual:@"wow"]) { [f addAnimation:move(@"transform.scale",@[@.95,@1.07,@1.04,@.95],1.9) forKey:@"a"]; [f addAnimation:move(@"transform.translation.y",@[@0,@(-side * .05),@0],1.9) forKey:@"b"]; }
    else if ([name isEqual:@"sad"]) [f addAnimation:move(@"transform.rotation.z",@[@-.05,@.05,@-.05],2.8) forKey:@"a"];
    else [f addAnimation:move(@"transform.translation.x",@[@0,@(-side * .03),@(side * .03),@(-side * .03),@(side * .02),@0,@0,@0],1.1) forKey:@"a"];
    UIImage *flake = art([set stringByAppendingString:@"_prop"]);
    if (flake) for (int i = 0; i < 2; i++) {
        CALayer *one = [CALayer layer];
        CGFloat wide = side * (i ? .17 : .22);
        one.contents = (id)flake.CGImage; one.minificationFilter = kCAFilterTrilinear; one.opacity = 0;
        one.bounds = CGRectMake(0,0,wide,wide); one.position = CGPointMake(side * (i ? .74 : .28),0);
        double beat = 2.4 + .7 * i;
        CAKeyframeAnimation *fall = move(@"position.y",@[@0,@(side * .95)],beat), *see = move(@"opacity",@[@0,@1,@1,@0],beat), *turn = move(@"transform.rotation.z",@[@0,@(i ? 2.4 : -2.4)],beat);
        for (CAKeyframeAnimation *a in @[fall,see,turn]) { a.calculationMode = kCAAnimationLinear; a.timeOffset = 1.1 * i; }
        [one addAnimation:fall forKey:@"a"]; [one addAnimation:see forKey:@"b"]; [one addAnimation:turn forKey:@"c"];
        [f addSublayer:one];
    }
}
// The other pictures move as a whole, each after its mood.
static void stir(PVFaceLayer *f, NSInteger n, CGFloat side) {
    if (still()) return;
    static const char mood[] = "-hrhhhrpbbhrrpppbrrrrrhbsrrdrssbrrsdrddspssssssssrpprrddsrrpdrdsrrrrspbppbsrrbrbpbbbbrrdss";     // by number, from 1
    char m = n < (NSInteger)sizeof mood - 1 ? mood[n] : 'b';
    if (m == 'h') [f addAnimation:move(@"transform.rotation.z",@[@0,@-.12,@.10,@-.08,@.06,@0,@0],1.6) forKey:@"a"];             // laughs
    else if (m == 'p') [f addAnimation:move(@"transform.scale",@[@1,@1.12,@.97,@1.07,@1,@1],1.5) forKey:@"a"];                  // beats
    else if (m == 's') [f addAnimation:move(@"transform.translation.x",@[@0,@(-side * .03),@(side * .03),@(-side * .03),@(side * .02),@0,@0,@0],1.2) forKey:@"a"];      // shakes
    else if (m == 'd') [f addAnimation:move(@"transform.translation.y",@[@0,@(side * .035),@0],2.6) forKey:@"a"];                // sinks
    else if (m == 'r') [f addAnimation:move(@"transform.rotation.z",@[@-.07,@.07,@-.07],2.4) forKey:@"a"];                      // sways
    else [f addAnimation:move(@"transform.translation.y",@[@0,@(-side * .05),@0,@(-side * .03),@0,@0],1.8) forKey:@"a"];        // hops
}
// The laughing stone wears dark glasses. It throws them up on its forehead, laughs with its eyes shut,
// and lets them drop on its nose again.
static void flick(PVFaceLayer *f, CGFloat side) {
    if (still()) return;
    double turn = 3.4;
    NSArray *when = @[@0,@.34,@.42,@.48,@.80,@.88,@.92,@.96,@1];
    CAMediaTimingFunction *ease = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut], *fall = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseIn], *rise = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    CAKeyframeAnimation *up = move(@"transform.translation.y",@[@0,@0,@(-side * .255),@(-side * .205),@(-side * .205),@0,@(-side * .03),@0,@0],turn);
    CAKeyframeAnimation *tilt = move(@"transform.rotation.z",@[@0,@0,@-.20,@-.07,@-.07,@.03,@-.02,@0,@0],turn);
    for (CAKeyframeAnimation *a in @[up,tilt]) { a.calculationMode = kCAAnimationLinear; a.keyTimes = when; a.timingFunctions = @[ease,rise,ease,ease,fall,rise,fall,ease]; }
    [f.top addAnimation:up forKey:@"a"]; [f.top addAnimation:tilt forKey:@"b"];
    // It shakes with laughter only while they are up.
    CAKeyframeAnimation *shake = move(@"transform.rotation.z",@[@0,@0,@.05,@-.09,@.08,@-.08,@.07,@-.04,@0,@0],turn), *mouth = move(@"transform.scale.y",@[@1,@1,@1.06,@1.15,@.97,@1.15,@.97,@1.1,@1,@1],turn);
    for (CAKeyframeAnimation *a in @[shake,mouth]) a.keyTimes = @[@0,@.34,@.42,@.50,@.57,@.64,@.71,@.78,@.88,@1];
    [f addAnimation:shake forKey:@"a"]; [f.part addAnimation:mouth forKey:@"b"];
}

// Stars that catch the light one after another, and a band of it going over the stone.
static const CGFloat kSparks[4][3] = {{.24,.24,.34},{.76,.36,.24},{.44,.70,.20},{.66,.58,.17}};      // where, and how large
static void glitter(PVFaceLayer *f, CGFloat side) {
    if (still()) return;
    if (!f.sparks) {
        UIImage *star = PVArt(@"spark");
        CALayer *shine = [CALayer layer], *outline = [CALayer layer];
        outline.contents = f.base.contents; outline.contentsGravity = kCAGravityResizeAspect;
        shine.mask = outline;
        CAGradientLayer *band = [CAGradientLayer layer];
        band.colors = @[(id)[UIColor colorWithWhite:1 alpha:0].CGColor,(id)[UIColor colorWithWhite:1 alpha:.72].CGColor,(id)[UIColor colorWithWhite:1 alpha:0].CGColor];
        band.startPoint = CGPointMake(0,.5); band.endPoint = CGPointMake(1,.5);
        [shine addSublayer:band];
        [f insertSublayer:shine above:f.base];
        f.shine = shine;
        NSMutableArray *all = [NSMutableArray array];
        for (int i = 0; i < 4; i++) {
            CALayer *one = [CALayer layer];
            one.contents = (id)star.CGImage; one.contentsGravity = kCAGravityResizeAspect; one.minificationFilter = kCAFilterTrilinear; one.opacity = 0;
            [f addSublayer:one];
            [all addObject:one];
        }
        f.sparks = all;
    }
    CGRect box = CGRectMake(0,0,side,side);
    CGPoint middle = CGPointMake(side / 2,side / 2);
    f.shine.bounds = f.shine.mask.bounds = box; f.shine.position = f.shine.mask.position = middle;
    CALayer *band = f.shine.sublayers.firstObject;
    band.bounds = CGRectMake(0,0,side * .34,side * 1.7);
    band.position = CGPointMake(-side * .6,side / 2);
    band.transform = CATransform3DMakeRotation(.42,0,0,1);
    CAKeyframeAnimation *sweep = move(@"position.x",@[@(-side * .6),@(side * 1.6),@(side * 1.6)],3.1);
    sweep.keyTimes = @[@0,@.30,@1]; sweep.calculationMode = kCAAnimationLinear;
    [band addAnimation:sweep forKey:@"s"];
    for (int i = 0; i < (int)f.sparks.count; i++) {
        CALayer *one = f.sparks[i];
        CGFloat wide = side * kSparks[i][2];
        one.bounds = CGRectMake(0,0,wide,wide);
        one.position = CGPointMake(side * kSparks[i][0],side * kSparks[i][1]);
        double beat = 1.5 + .37 * i;
        NSArray *times = @[@0,@.16,@.34,@1];
        CAKeyframeAnimation *see = move(@"opacity",@[@0,@1,@0,@0],beat), *size = move(@"transform.scale",@[@.2,@1.15,@.2,@.2],beat), *turn = move(@"transform.rotation.z",@[@0,@.5,@1.0,@1.0],beat);
        for (CAKeyframeAnimation *a in @[see,size,turn]) { a.keyTimes = times; a.calculationMode = kCAAnimationLinear; a.timeOffset = beat * .31 * i; }
        [one addAnimation:see forKey:@"a"]; [one addAnimation:size forKey:@"b"]; [one addAnimation:turn forKey:@"c"];
    }
}
static void rock(CALayer *layer, NSString *name) {
    NSArray *frames = still() ? nil : turning(name);
    if (!frames) return;
    CAKeyframeAnimation *film = [CAKeyframeAnimation animationWithKeyPath:@"contents"];
    film.values = [frames arrayByAddingObject:frames.firstObject];
    film.calculationMode = kCAAnimationLinear;                         // one melts into the next
    film.duration = 2.4; film.repeatCount = HUGE_VALF; film.removedOnCompletion = NO;
    slowly(film);
    [layer addAnimation:film forKey:@"turn"];
}


static char mineKey, maskKey;
static NSHashTable<UIView *> *seen;                                    // every view that shows a reaction, to dress again when the set changes
static void blank(CALayer *layer) {
    if (objc_getAssociatedObject(layer,&maskKey)) return;
    CALayer *empty = [CALayer layer];
    objc_setAssociatedObject(layer,&maskKey,@[layer.mask ?: (id)NSNull.null,empty],OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    layer.mask = empty;
}
static void unblank(CALayer *layer) {
    NSArray *was = objc_getAssociatedObject(layer,&maskKey);
    if (!was) return;
    if (layer.mask == was[1]) layer.mask = was[0] == NSNull.null ? nil : was[0];
    objc_setAssociatedObject(layer,&maskKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static void undress(CALayer *host) {
    PVFaceLayer *mine = objc_getAssociatedObject(host,&mineKey);
    if (!mine) return;
    [mine removeFromSuperlayer];
    objc_setAssociatedObject(host,&mineKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    for (CALayer *sub in host.sublayers.copy) unblank(sub);
}
static CALayer *plate(UIImage *image, PVFaceLayer *mine) {
    CALayer *l = [CALayer layer];
    l.contents = (id)image.CGImage; l.contentsGravity = kCAGravityResizeAspect; l.minificationFilter = kCAFilterTrilinear;
    [mine addSublayer:l];
    return l;
}
static BOOL dress(CALayer *host, NSString *set, NSString *face) {
    CGSize size = host.bounds.size;
    CGFloat side = MIN(size.width,size.height) * 1.1;                  // the drawing leaves room round the disc
    if (side < 6) return NO;
    BOOL lively = side >= 25;                                          // the chip on a bubble holds still
    NSString *name = [NSString stringWithFormat:@"%@_%@",set,face], *kind = lively ? name : [name stringByAppendingString:@"_still"];
    PVFaceLayer *mine = objc_getAssociatedObject(host,&mineKey);
    if (mine && ![mine.name isEqual:kind]) { undress(host); mine = nil; }
    if (!mine) {
        UIImage *base = art(baseOf(set,face)), *part = numbered(face) ? nil : art([name stringByAppendingString:@"_part"]);
        if (!base || (!part && !numbered(face) && !festive(set))) return NO;
        mine = [PVFaceLayer layer];
        mine.name = kind; mine.zPosition = 1000;
        mine.base = plate(base,mine); mine.part = plate(part,mine);
        if ([name isEqual:@"11_haha"] && art(kGlasses)) mine.top = plate(art(kGlasses),mine);
        objc_setAssociatedObject(host,&mineKey,mine,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!lively) ;
        else if ([name isEqual:@"11_love"] || [name isEqual:@"11_like"]) {          // a stone all of one piece
            if (!still()) [mine addAnimation:move(@"transform.scale",@[@1,@1.09,@1,@1.06,@1,@1],1.5) forKey:@"a"];
        }
        else if (numbered(face)) stir(mine,face.integerValue,side);
        else if (festive(set)) sway(mine,face,side,set);
        else if (mine.top) flick(mine,side);
        else enliven(mine,face,side);
        if (lively && glittering(set) && !numbered(face)) { rock(mine.base,name); if (mine.top) rock(mine.top,kGlasses); }
    }
    if (mine.superlayer != host) [host addSublayer:mine];
    CGRect box = CGRectMake(0,0,side,side);
    CGPoint middle = CGPointMake(CGRectGetMidX(host.bounds),CGRectGetMidY(host.bounds));
    if (!CGRectEqualToRect(mine.bounds,box) || !CGPointEqualToPoint(mine.position,middle)) {
        mine.bounds = box; mine.position = middle;
        for (CALayer *l in @[mine.base,mine.part]) { l.bounds = box; l.position = CGPointMake(side / 2,side / 2); }
        mine.top.bounds = box; mine.top.position = CGPointMake(side / 2,side / 2);
        if (lively && glittering(set)) glitter(mine,side);
    }
    for (CALayer *sub in host.sublayers.copy) if (sub != mine) blank(sub);
    return YES;
}
// The view keeps the letters itself, also when Zalo's own Swift changes them past the hooks.
static NSString *iconOf(UIView *view) {
    SEL sel = NSSelectorFromString(@"rIcon");
    return [view respondsToSelector:sel] ? ((id (*)(id,SEL))objc_msgSend)(view,sel) : nil;
}
void PVFacesFit(UIView *view) {
    NSString *set = nil, *face = faceOf(iconOf(view));
    if (!NSThread.isMainThread) return;
    if (face) set = chosen();
    if (!set && !objc_getAssociatedObject(view.layer,&mineKey)) return;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (!set || !dress(view.layer,set,face)) undress(view.layer);
    [CATransaction commit];
    if (set && objc_getAssociatedObject(view.layer,&mineKey)) logOnce([NSString stringWithFormat:@"faces: %@_%@ in %@ %.0fpt",set,face,NSStringFromClass(view.superview.class),view.bounds.size.width]);
}
void PVFacesDress(UIView *view) {
    if (NSThread.isMainThread) {
        if (!seen) seen = NSHashTable.weakObjectsHashTable;
        [seen addObject:view];
    }
    PVFacesFit(view);
}
void PVFacesChanged(void) { for (UIView *view in seen.allObjects) PVFacesFit(view); }

static void drawFace(NSString *set, NSString *face, CGRect box) {
    [[art(baseOf(set,face)) imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal] drawInRect:box];
    if (!numbered(face)) [[art([NSString stringWithFormat:@"%@_%@_part",set,face]) imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal] drawInRect:box];
    if (glittering(set) && [face isEqual:@"haha"]) [art(kGlasses) drawInRect:box];
}
// For the pictures Zalo asks for one by one: those that fly up when somebody reacts, and stories.
UIImage *PVFacesImage(NSString *icon, UIImage *theirs) {
    NSString *face = faceOf(icon), *set = face ? chosen() : nil;
    if (!set) return theirs;
    static NSCache<NSString *,UIImage *> *kept; static dispatch_once_t once;
    dispatch_once(&once,^{ kept = [NSCache new]; kept.countLimit = 24; });
    CGSize size = theirs ? theirs.size : CGSizeMake(40,40);
    if (size.width < 4 || size.height < 4 || size.width > 400 || size.height > 400) return theirs;
    NSString *key = [NSString stringWithFormat:@"%@_%@_%.1f_%.1f",set,face,size.width,size.height];
    UIImage *image = [kept objectForKey:key];
    if (image) return image;
    if (!art(baseOf(set,face))) return theirs;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = MAX(3,theirs.scale); format.opaque = NO;
    CGFloat side = MIN(size.width,size.height) * 1.08;
    image = [[[UIGraphicsImageRenderer alloc] initWithSize:size format:format] imageWithActions:^(UIGraphicsImageRendererContext *c) {
        drawFace(set,face,CGRectMake((size.width - side) / 2,(size.height - side) / 2,side,side));
    }];
    if (image) [kept setObject:image forKey:key];
    return image ?: theirs;
}

#pragma mark - Choosing

NSString *PVFacesName(void) {
    NSString *set = chosen();
    return set ? kNames[set.integerValue - 1] : @"Của Zalo";
}
static NSArray<NSString *> *order(void) { return @[@"love",@"like",@"haha",@"wow",@"sad",@"angry",@"2"]; }
static UIImage *strip(NSString *set, CGFloat width) {
    CGFloat step = floor(width / 7), side = step * .96;
    return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(step * 7,step)] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        for (int i = 0; set && i < 7; i++) drawFace(set,order()[i],CGRectMake(i * step + (step - side) / 2,(step - side) / 2,side,side));
    }];
}
@interface PVFacesCell : UITableViewCell
@property(nonatomic,strong) UIImageView *strip;
@property(nonatomic,strong) UILabel *name;
@end
@implementation PVFacesCell
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)identifier {
    if (!(self = [super initWithStyle:style reuseIdentifier:identifier])) return nil;
    _name = [UILabel new]; _name.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    _strip = [UIImageView new]; _strip.contentMode = UIViewContentModeLeft;
    [self.contentView addSubview:_name]; [self.contentView addSubview:_strip];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGSize size = self.contentView.bounds.size;
    CGFloat width = size.width - 32;
    _strip.hidden = !_strip.image;
    if (!_strip.image) { _name.frame = CGRectMake(16,0,width,size.height); return; }
    _name.frame = CGRectMake(16,12,width,24);
    _strip.frame = CGRectMake(16,42,width,MAX(0,size.height - 52));
}
@end

@interface PVFacesCtl : UITableViewController
@end
@implementation PVFacesCtl {
    NSMutableDictionary<NSString *,UIImage *> *_strips;
}
- (instancetype)init { return [super initWithStyle:UITableViewStyleInsetGrouped]; }
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Bộ biểu tượng cảm xúc";
    self.view.tintColor = UIColor.systemOrangeColor;
    _strips = [NSMutableDictionary dictionary];
    [self.tableView registerClass:PVFacesCell.class forCellReuseIdentifier:@"set"];
}
- (NSString *)setAt:(NSIndexPath *)path { return path.section ? [NSString stringWithFormat:@"%ld",(long)path.row + 1] : @"off"; }
- (NSInteger)numberOfSectionsInTableView:(UITableView *)table { return 2; }
- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section { return section ? kSets : 1; }
- (NSString *)tableView:(UITableView *)table titleForFooterInSection:(NSInteger)section {
    return section ? @"Chỉ máy bạn thấy các hình này. Khi bấm, bạn vẫn gửi cảm xúc thường của Zalo. Đủ cả 89 biểu tượng trong danh sách mở bằng dấu +." : nil;
}
- (CGFloat)rowWidth { return self.tableView.bounds.size.width - 40 - 32 - 44; }   // card margins, its own, the tick
- (CGFloat)tableView:(UITableView *)table heightForRowAtIndexPath:(NSIndexPath *)path { return path.section ? 54 + MAX(20,floor(self.rowWidth / 7)) : 52; }
- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    PVFacesCell *cell = [table dequeueReusableCellWithIdentifier:@"set" forIndexPath:path];
    NSString *set = [self setAt:path];
    CGFloat width = self.rowWidth;
    if (path.section && !_strips[set] && width > 110) {
        // Fourteen pictures a row: unpacked off the main thread, or the page is slow to open.
        _strips[set] = strip(nil,width);
        static dispatch_queue_t queue; static dispatch_once_t once;
        dispatch_once(&once,^{ queue = dispatch_queue_create("com.iosvn.pv.faces",dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL,QOS_CLASS_USER_INITIATED,0)); });
        NSInteger row = path.row;
        __weak PVFacesCtl *page = self;
        dispatch_async(queue,^{
            UIImage *drawn = strip(set,width);
            dispatch_async(dispatch_get_main_queue(),^{
                PVFacesCtl *here = page;
                if (!here) return;
                here->_strips[set] = drawn;
                PVFacesCell *shown = (PVFacesCell *)[here.tableView cellForRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:1]];
                if ([shown isKindOfClass:PVFacesCell.class]) shown.strip.image = drawn;
            });
        });
    }
    cell.name.text = path.section ? [NSString stringWithFormat:@"%@ · %@",set,kNames[path.row]] : @"Như Zalo gốc";
    cell.strip.image = path.section ? _strips[set] : nil;
    [cell setNeedsLayout];
    cell.accessoryType = [chosen() ?: @"off" isEqual:set] ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    return cell;
}
- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:YES];
    [prefs() setObject:[self setAt:path] forKey:kSet];
    PVSeasonOverruled();
    PVFacesChanged();
    [table reloadData];
}
@end
UIViewController *PVFacesController(void) { return [PVFacesCtl new]; }
