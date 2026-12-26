// Zalo PV — iOSVN (iosvn.com.vn)
// Copyright (C) 2026 iOSVN
// SPDX-License-Identifier: GPL-3.0-or-later
#import <UIKit/UIKit.h>

/// Sends the sound of a video or audio file as a Zalo voice message.
@interface PVVoice : NSObject
/// NO when this screen cannot send a voice message.
+ (BOOL)canSendFrom:(UIViewController *)chat;
+ (void)offerFrom:(UIViewController *)chat;
+ (void)pick:(BOOL)video from:(UIViewController *)chat;   // straight to Photos, or to Files
/// Sends a sound its owner has heard already, without asking again. done on the main thread: YES when
/// it is on its way and the file is no longer needed.
+ (void)sendSound:(NSURL *)sound to:(UIViewController *)chat done:(void (^)(BOOL sent))done;
/// One more way to a voice message, from another library loaded beside this one. Main thread.
+ (void)addWay:(NSString *)title detail:(NSString *)detail symbol:(NSString *)symbol run:(void (^)(UIViewController *chat))run;
@end

/// Puts the "Video, nhạc" button on Zalo's recording board, when that is what the keyboard shows.
FOUNDATION_EXPORT void PVXVoiceBoard(UIView *keyboard);

/// The file behind a voice message made here, for Zalo's uploader; else nil.
FOUNDATION_EXPORT NSString *PVXVoiceFile(id chat);
/// Remembers which message a voice file belongs to while it is uploaded.
FOUNDATION_EXPORT void PVXVoiceOnItsWay(id chat, NSString *path);
/// Zalo gave up on an upload: logs why and tries once more with a lighter copy.
FOUNDATION_EXPORT void PVXVoiceRefused(NSString *path, id info);
/// The server's answer to a message made here.
FOUNDATION_EXPORT void PVXVoiceAnswered(id chat, BOOL success, id error);
/// YES for the path of a voice message made here.
FOUNDATION_EXPORT BOOL PVXVoiceOurs(NSString *path);
