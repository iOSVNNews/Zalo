// SPDX-License-Identifier: GPL-3.0-or-later
#import "PVOriginal.h"
#import "PVBook.h"
#import "PVBookUI.h"
#if !TARGET_OS_SIMULATOR
#import "PVLog.h"
#endif
#import <Photos/Photos.h>

NSString *const PVOriginalKeyForce = @"pv.photo.forceoriginal";
#import <PhotosUI/PhotosUI.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <ImageIO/ImageIO.h>
#import <objc/runtime.h>

@protocol PVAlbumConfig <NSObject>
+ (BOOL)canSendOriginal;
@end

@protocol PVDocumentTarget <NSObject>
- (void)didPickDocumentAtURLs:(NSArray<NSURL *> *)urls;
@end

// One private temporary directory per selection. PVPruneImports already
// removes old batches after uploads have had time to finish.
static NSURL *PVOriginalFolder(void) {
    NSFileManager *fm = NSFileManager.defaultManager;
    NSURL *base = [fm URLsForDirectory:NSCachesDirectory inDomains:NSUserDomainMask].firstObject;
    NSURL *dir = [[base URLByAppendingPathComponent:@"PVImport" isDirectory:YES]
                  URLByAppendingPathComponent:NSUUID.UUID.UUIDString isDirectory:YES];
    return [fm createDirectoryAtURL:dir withIntermediateDirectories:YES attributes:nil error:nil] ? dir : nil;
}

static void PVDiscardOriginals(NSURL *dir) {
    if (!dir || ![dir.URLByDeletingLastPathComponent.lastPathComponent isEqual:@"PVImport"] ||
        ![[NSUUID alloc] initWithUUIDString:dir.lastPathComponent]) return;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0), ^{
        [NSFileManager.defaultManager removeItemAtURL:dir error:nil];
    });
}

// Check the file signature without decoding or recompressing pixels. Retain
// the original extension where it matches, even for a provider's .tmp file.
static NSURL *PVStoreOriginal(NSURL *source, NSString *suggested, NSURL *folder, BOOL move) {
    if (!source.isFileURL || !folder) return nil;
    NSNumber *regular = nil, *size = nil;
    [source getResourceValue:&regular forKey:NSURLIsRegularFileKey error:nil];
    [source getResourceValue:&size forKey:NSURLFileSizeKey error:nil];
    if (!regular.boolValue || !size.unsignedLongLongValue) return nil;
    CGImageSourceRef ref = CGImageSourceCreateWithURL((__bridge CFURLRef)source,NULL);
    if (!ref) return nil;
    NSString *uti = [(__bridge NSString *)CGImageSourceGetType(ref) copy];
    BOOL valid = CGImageSourceGetCount(ref) > 0 && CGImageSourceGetStatus(ref) == kCGImageStatusComplete;
    CFRelease(ref);
    UTType *type = uti ? [UTType typeWithIdentifier:uti] : nil;
    if (!valid || ![type conformsToType:UTTypeImage]) return nil;
    NSString *name = (suggested.length ? suggested : source.lastPathComponent).lastPathComponent;
    NSString *ext = name.pathExtension;
    if (!ext.length || ![[UTType typeWithFilenameExtension:ext] isEqual:type]) ext = type.preferredFilenameExtension;
    if (!ext.length) return nil;
    NSString *stem = name.stringByDeletingPathExtension.precomposedStringWithCanonicalMapping;
    if (!stem.length || [stem hasPrefix:@"."] || [stem containsString:@":"] ||
        [stem rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].location != NSNotFound ||
        [stem lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > 190) stem = @"Photo";
    NSFileManager *fm = NSFileManager.defaultManager;
    NSURL *target = nil;
    for (NSUInteger n=1; n<=100; n++) {
        NSString *base = n == 1 ? stem : [NSString stringWithFormat:@"%@-%lu",stem,(unsigned long)n];
        target = [folder URLByAppendingPathComponent:[base stringByAppendingPathExtension:ext]];
        if (![fm fileExistsAtPath:target.path]) break;
    }
    BOOL ok = move ? [fm moveItemAtURL:source toURL:target error:nil] :
                     [fm copyItemAtURL:source toURL:target error:nil];
    if (!ok) return nil;
    NSNumber *written = nil;
    [target getResourceValue:&written forKey:NSURLFileSizeKey error:nil];
    return [size isEqual:written] ? target : nil;
}

@interface PVOriginal () <PHPickerViewControllerDelegate>
@property(nonatomic,weak) UIViewController *chat;
@property(nonatomic,copy) NSString *thread;
@property(nonatomic,strong) NSURL *folder;
@property(nonatomic,strong) NSMutableArray<NSURL *> *files;
@property(nonatomic,copy) NSArray<PHPickerResult *> *results;
@property(nonatomic,weak) UIAlertController *progress;
@property(nonatomic) BOOL cancelled, handedOff;
@property(nonatomic,strong) NSProgress *load;
@end

static BOOL PVHookClsBool(Class cls, NSString *selName, BOOL val) {
    if (!cls) return NO;
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getClassMethod(cls, sel);
    if (!m || method_getNumberOfArguments(m) != 2) return NO;
    char *rt = method_copyReturnType(m);
    BOOL ok = rt && (rt[0] == 'B' || rt[0] == 'c');
    if (rt) free(rt);
    if (!ok) return NO;
    IMP orig = method_getImplementation(m);
    Class meta = object_getClass(cls);
    IMP rep = imp_implementationWithBlock(^BOOL(id self_) {
        if ([PVOriginal forceOriginal]) return val;
        return ((BOOL (*)(id, SEL))orig)(self_, sel);
    });
    if (!class_addMethod(meta, sel, rep, method_getTypeEncoding(m))) method_setImplementation(m, rep);
    return YES;
}
static BOOL PVHookClsInt(Class cls, NSString *selName, int val) {
    if (!cls) return NO;
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getClassMethod(cls, sel);
    if (!m || method_getNumberOfArguments(m) != 2) return NO;
    char *rt = method_copyReturnType(m);
    BOOL ok = rt && rt[0] == 'i';
    if (rt) free(rt);
    if (!ok) return NO;
    IMP orig = method_getImplementation(m);
    Class meta = object_getClass(cls);
    IMP rep = imp_implementationWithBlock(^int(id self_) {
        if ([PVOriginal forceOriginal]) return val;
        return ((int (*)(id, SEL))orig)(self_, sel);
    });
    if (!class_addMethod(meta, sel, rep, method_getTypeEncoding(m))) method_setImplementation(m, rep);
    return YES;
}
static BOOL PVHookClsFloat(Class cls, NSString *selName, float val) {
    if (!cls) return NO;
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getClassMethod(cls, sel);
    if (!m || method_getNumberOfArguments(m) != 2) return NO;
    char *rt = method_copyReturnType(m);
    BOOL ok = rt && rt[0] == 'f';
    if (rt) free(rt);
    if (!ok) return NO;
    IMP orig = method_getImplementation(m);
    Class meta = object_getClass(cls);
    IMP rep = imp_implementationWithBlock(^float(id self_) {
        if ([PVOriginal forceOriginal]) return val;
        return ((float (*)(id, SEL))orig)(self_, sel);
    });
    if (!class_addMethod(meta, sel, rep, method_getTypeEncoding(m))) method_setImplementation(m, rep);
    return YES;
}
static BOOL PVHookClsDoubleMin(Class cls, NSString *selName, double minVal) {
    if (!cls) return NO;
    SEL sel = NSSelectorFromString(selName);
    Method m = class_getClassMethod(cls, sel);
    if (!m || method_getNumberOfArguments(m) != 2) return NO;
    char *rt = method_copyReturnType(m);
    BOOL ok = rt && rt[0] == 'd';
    if (rt) free(rt);
    if (!ok) return NO;
    IMP orig = method_getImplementation(m);
    Class meta = object_getClass(cls);
    IMP rep = imp_implementationWithBlock(^double(id self_) {
        double cur = ((double (*)(id, SEL))orig)(self_, sel);
        if ([PVOriginal forceOriginal] && cur < minVal) return minVal;
        return cur;
    });
    if (!class_addMethod(meta, sel, rep, method_getTypeEncoding(m))) method_setImplementation(m, rep);
    return YES;
}

static char ownerKey;
@implementation PVOriginal
+ (BOOL)forceOriginal {
    return [NSUserDefaults.standardUserDefaults boolForKey:PVOriginalKeyForce];
}
+ (BOOL)cloudAvailable {
    Class<PVAlbumConfig> config = NSClassFromString(@"ZCFPickerConfig");
    return [config respondsToSelector:@selector(canSendOriginal)] && [config canSendOriginal];
}
+ (NSInteger)albumQuality {
    // When experimental force-original (ZepLaoModMilanVu style) is ON, always ask for 2.
    if ([self forceOriginal]) return 2;
    // Never cache an entitlement across a change of account or plan.
    return [self cloudAvailable] ? 2 : 1;
}
+ (void)installForceHooks {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        [NSUserDefaults.standardUserDefaults registerDefaults:@{ PVOriginalKeyForce: @NO }];
        NSUInteger ok = 0, total = 0;
        Class qCfg = NSClassFromString(@"CommFeatureBase.ZCFQualityPickerConfig") ?:
                     NSClassFromString(@"_TtC15CommFeatureBase22ZCFQualityPickerConfig") ?:
                     NSClassFromString(@"ZCFQualityPickerConfig");
        total += 3;
        ok += PVHookClsBool(qCfg, @"enableSendOriginal", YES);
        ok += PVHookClsInt(qCfg, @"allowRememberQuality", 1);
        ok += PVHookClsFloat(qCfg, @"originalCompressQuality", 1.0f);

        Class pCfg = NSClassFromString(@"ZCFPickerConfig");
        total += 6;
        ok += PVHookClsBool(pCfg, @"enableOriginalPicker", YES);
        ok += PVHookClsBool(pCfg, @"canSendOriginal", YES);
        ok += PVHookClsBool(pCfg, @"canUploadOriginalQuality", YES);
        ok += PVHookClsDoubleMin(pCfg, @"originalQuality", 1.0);
        ok += PVHookClsDoubleMin(pCfg, @"limitOriginalPhotoSize", 104857600.0);
        ok += PVHookClsDoubleMin(pCfg, @"limitOriginalPhotoDimension", 8192.0);

        // Selectors NOT already hooked in Tweak.xm:
        Class unities = NSClassFromString(@"UXMediaPickerUnities");
        total += 1;
        ok += PVHookClsBool(unities, @"hasClickOptionOriginal", YES);
        if (unities) {
            Class meta = object_getClass(unities);
            SEL sShow = NSSelectorFromString(@"showQualityPickerWithCurrentQuality:entryPoint:animatingPromote:changeBlock:");
            Method mShow = class_getClassMethod(unities, sShow);
            total++;
            if (mShow && method_getNumberOfArguments(mShow) == 6) {
                IMP orig = method_getImplementation(mShow);
                IMP rep = imp_implementationWithBlock(^(id self_, NSInteger q, id entry, BOOL anim, id blk) {
                    if ([PVOriginal forceOriginal]) q = 2;
                    ((void (*)(id, SEL, NSInteger, id, BOOL, id))orig)(self_, sShow, q, entry, anim, blk);
                });
                if (!class_addMethod(meta, sShow, rep, method_getTypeEncoding(mShow))) method_setImplementation(mShow, rep);
                ok++;
            }
            SEL sPrep1 = NSSelectorFromString(@"prepareSendingDataForMediaItems:pickerType:pickerQuality:ownerId:toUserId:isSendToGroup:completion:");
            Method mPrep1 = class_getClassMethod(unities, sPrep1);
            total++;
            if (mPrep1 && method_getNumberOfArguments(mPrep1) == 9) {
                IMP orig = method_getImplementation(mPrep1);
                IMP rep = imp_implementationWithBlock(^(id self_, id items, NSUInteger pType, NSInteger q, id owner, id toUser, BOOL isGroup, id comp) {
                    if ([PVOriginal forceOriginal]) q = 2;
                    ((void (*)(id, SEL, id, NSUInteger, NSInteger, id, id, BOOL, id))orig)(self_, sPrep1, items, pType, q, owner, toUser, isGroup, comp);
                });
                if (!class_addMethod(meta, sPrep1, rep, method_getTypeEncoding(mPrep1))) method_setImplementation(mPrep1, rep);
                ok++;
            }
            SEL sPrep2 = NSSelectorFromString(@"prepareSendingDataForMediaItems:pickerType:pickerQuality:ownerId:toListDestId:listDestType:completion:");
            Method mPrep2 = class_getClassMethod(unities, sPrep2);
            total++;
            if (mPrep2 && method_getNumberOfArguments(mPrep2) == 9) {
                IMP orig = method_getImplementation(mPrep2);
                IMP rep = imp_implementationWithBlock(^(id self_, id items, NSUInteger pType, NSInteger q, id owner, id listId, id listType, id comp) {
                    if ([PVOriginal forceOriginal]) q = 2;
                    ((void (*)(id, SEL, id, NSUInteger, NSInteger, id, id, id, id))orig)(self_, sPrep2, items, pType, q, owner, listId, listType, comp);
                });
                if (!class_addMethod(meta, sPrep2, rep, method_getTypeEncoding(mPrep2))) method_setImplementation(mPrep2, rep);
                ok++;
            }
            SEL sInfo = NSSelectorFromString(@"getSendingInfoForItem:pickerType:pickerQuality:ownerId:toUserId:isSendToGroup:shouldRemoveEditPhoto:");
            Method mInfo = class_getClassMethod(unities, sInfo);
            total++;
            if (mInfo && method_getNumberOfArguments(mInfo) == 9) {
                IMP orig = method_getImplementation(mInfo);
                IMP rep = imp_implementationWithBlock(^id(id self_, id item, NSUInteger pType, NSInteger q, id owner, id toUser, BOOL isGroup, BOOL rmEdit) {
                    if ([PVOriginal forceOriginal]) q = 2;
                    return ((id (*)(id, SEL, id, NSUInteger, NSInteger, id, id, BOOL, BOOL))orig)(self_, sInfo, item, pType, q, owner, toUser, isGroup, rmEdit);
                });
                if (!class_addMethod(meta, sInfo, rep, method_getTypeEncoding(mInfo))) method_setImplementation(mInfo, rep);
                ok++;
            }
        }
        Class chatMgr = NSClassFromString(@"ChatDataManager");
        SEL sMax = NSSelectorFromString(@"getMaxFileSizeWithPickerQuality:");
        Method mMax = class_getClassMethod(chatMgr, sMax);
        total++;
        if (mMax && method_getNumberOfArguments(mMax) == 3) {
            char *rt = method_copyReturnType(mMax);
            BOOL intRet = rt && (rt[0] == 'q' || rt[0] == 'Q' || rt[0] == 'l' || rt[0] == 'L');
            if (rt) free(rt);
            if (intRet) {
                IMP orig = method_getImplementation(mMax);
                Class meta = object_getClass(chatMgr);
                IMP rep = imp_implementationWithBlock(^long long(id self_, NSInteger q) {
                    long long cur = ((long long (*)(id, SEL, NSInteger))orig)(self_, sMax, q);
                    if ([PVOriginal forceOriginal] && q == 2 && cur < 104857600LL) return 104857600LL;
                    return cur;
                });
                if (!class_addMethod(meta, sMax, rep, method_getTypeEncoding(mMax))) method_setImplementation(mMax, rep);
                ok++;
            }
        }
#if !TARGET_OS_SIMULATOR
        PVLog(@"photo: forceOriginal hooks=%lu/%lu on=%d qCfg=%d pCfg=%d",
              (unsigned long)ok, (unsigned long)total, [self forceOriginal], qCfg != Nil, pCfg != Nil);
#endif
    });
}
+ (PHPickerConfiguration *)pickerConfiguration {
    PHPickerConfiguration *config = [[PHPickerConfiguration alloc] initWithPhotoLibrary:PHPhotoLibrary.sharedPhotoLibrary];
    config.filter = PHPickerFilter.imagesFilter;
    config.selectionLimit = 10;
    config.selection = PHPickerConfigurationSelectionOrdered;
    config.preferredAssetRepresentationMode = PHPickerConfigurationAssetRepresentationModeCurrent;
    return config;
}

+ (void)offerFrom:(UIViewController *)chat {
    if (!chat || PVChat.current != chat || !chat.viewIfLoaded.window || chat.presentedViewController) {
        [PVBookUI toast:@"Hãy mở lại cuộc trò chuyện rồi chọn ảnh."]; return;
    }
    PVOriginal *job = [PVOriginal new];
    job.chat = chat;
    job.thread = PVChat.threadId;
    PHPickerConfiguration *config = [self pickerConfiguration];
    PHPickerViewController *picker = [[PHPickerViewController alloc] initWithConfiguration:config];
    picker.delegate = job;
    objc_setAssociatedObject(picker,&ownerKey,job,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [chat presentViewController:picker animated:YES completion:nil];
}

- (BOOL)sameChat {
    return self.chat && self.chat == PVChat.current && self.chat.viewIfLoaded.window &&
           (!self.thread.length || [self.thread isEqual:PVChat.threadId]);
}

- (void)dealloc {
    if (!_handedOff) PVDiscardOriginals(_folder);
}

- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:^{
        if (!results.count) return;
        if (![self sameChat]) { [PVBookUI toast:@"Cuộc trò chuyện đã đổi. Chưa gửi ảnh."]; return; }
        self.folder = PVOriginalFolder();
        if (!self.folder) { [PVBookUI toast:@"Không đủ chỗ lưu tệp ảnh."]; return; }
        self.results = results;
        self.files = [NSMutableArray array];
        UIAlertController *progress = [UIAlertController alertControllerWithTitle:@"Chuẩn bị ảnh gốc"
            message:@"Đang đọc ảnh…" preferredStyle:UIAlertControllerStyleAlert];
        self.progress = progress;
        [progress addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:^(UIAlertAction *a) {
            self.cancelled = YES;
            [self.load cancel];
        }]];
        [self.chat presentViewController:progress animated:YES completion:^{ [self next]; }];
    }];
}

- (void)received:(NSURL *)url {
    dispatch_async(dispatch_get_main_queue(), ^{
        self.load = nil;
        if (self.cancelled) return;
        if (!url || ![self sameChat]) {
            [self.progress dismissViewControllerAnimated:YES completion:^{
                [PVBookUI toast:url ? @"Cuộc trò chuyện đã đổi. Chưa gửi ảnh." :
                    @"Không đọc được ảnh. Kiểm tra iCloud hoặc dung lượng máy. Chưa gửi tệp nào."];
            }];
            return;
        }
        [self.files addObject:url];
        [self next];
    });
}

- (void)next {
    if (self.cancelled) return;
    NSUInteger i = self.files.count;
    if (i == self.results.count) {
        [self.progress dismissViewControllerAnimated:YES completion:^{ [self confirm]; }];
        return;
    }
    self.progress.message = [NSString stringWithFormat:@"Đang lấy ảnh %lu/%lu…",(unsigned long)i+1,(unsigned long)self.results.count];
    PHPickerResult *result = self.results[i];
    // Never request broader Photos permission. When the selected asset is
    // visible to PhotoKit, copy the original still resource directly.
    PHAuthorizationStatus status = [PHPhotoLibrary authorizationStatusForAccessLevel:PHAccessLevelReadWrite];
    if (result.assetIdentifier.length && (status == PHAuthorizationStatusAuthorized || status == PHAuthorizationStatusLimited)) {
        PHAsset *asset = [PHAsset fetchAssetsWithLocalIdentifiers:@[result.assetIdentifier] options:nil].firstObject;
        for (PHAssetResource *resource in (asset ? [PHAssetResource assetResourcesForAsset:asset] : @[])) {
            if (resource.type != PHAssetResourceTypePhoto) continue;
            NSURL *tmp = [self.folder URLByAppendingPathComponent:NSUUID.UUID.UUIDString];
            PHAssetResourceRequestOptions *options = [PHAssetResourceRequestOptions new];
            options.networkAccessAllowed = YES;
            [PHAssetResourceManager.defaultManager writeDataForAssetResource:resource toFile:tmp options:options completionHandler:^(NSError *error) {
                [self received:error ? nil : PVStoreOriginal(tmp,resource.originalFilename,self.folder,YES)];
            }];
            return;
        }
    }
    // Never substitute a rendered copy or a preview for the camera master.
    [self.progress dismissViewControllerAnimated:YES completion:^{
        if (self.cancelled || ![self sameChat]) return;
        UIAlertController *warning = [UIAlertController alertControllerWithTitle:@"Chưa gửi ảnh nào"
            message:@"Không đọc được bản gốc của một ảnh. Kiểm tra quyền truy cập ảnh đã chọn trong Cài đặt hoặc chọn lại ảnh khác."
            preferredStyle:UIAlertControllerStyleAlert];
        [warning addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];
        [warning addAction:[UIAlertAction actionWithTitle:@"Cài đặt" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            [UIApplication.sharedApplication openURL:[NSURL URLWithString:UIApplicationOpenSettingsURLString] options:@{} completionHandler:nil];
        }]];
        [self.chat presentViewController:warning animated:YES completion:nil];
    }];
}

- (void)send {
    if (self.cancelled || self.handedOff || !self.files.count || ![self sameChat] || !self.thread.length ||
        ![self.chat respondsToSelector:@selector(didPickDocumentAtURLs:)]) {
        [PVBookUI toast:@"Không còn đúng cuộc trò chuyện. Chưa gửi tệp."]; return;
    }
    self.handedOff = YES;
    [(id<PVDocumentTarget>)self.chat didPickDocumentAtURLs:self.files.copy];
}

- (void)confirm {
    if (![self sameChat] || !self.files.count || self.cancelled) return;
    long long bytes = 0;
    for (NSURL *url in self.files) {
        NSNumber *size = nil;
        [url getResourceValue:&size forKey:NSURLFileSizeKey error:nil];
        bytes += size.longLongValue;
    }
    NSString *count = [NSByteCountFormatter stringFromByteCount:bytes countStyle:NSByteCountFormatterCountStyleFile];
    BOOL direct = self.thread.length && [self.chat respondsToSelector:@selector(didPickDocumentAtURLs:)];
    NSString *title = direct ? [NSString stringWithFormat:@"Gửi %lu tệp ảnh đến %@?",(unsigned long)self.files.count,
        PVChat.displayName ?: @"cuộc trò chuyện này"] : @"Lưu ảnh vào Tệp";
    NSString *note = @"Dùng bản gốc trước khi cắt hoặc chỉnh sửa.";
    NSString *message = [NSString stringWithFormat:@"%@ · %@\n%@\nẢnh có thể chứa vị trí chụp. Live Photo chỉ gửi phần ảnh tĩnh.%@",
        count, self.files.count == 1 ? self.files.firstObject.lastPathComponent : @"Không nén lại", note,
        direct ? @"" : @"\nChat này chưa hỗ trợ gửi trực tiếp. Sau khi lưu, chọn Gửi tệp trong Zalo."];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:direct ? @"Gửi tệp" : @"Lưu vào Tệp" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        if (direct) { [self send]; return; }
        if (![self sameChat]) return;
        UIDocumentPickerViewController *export = [[UIDocumentPickerViewController alloc] initForExportingURLs:self.files asCopy:YES];
        objc_setAssociatedObject(export,&ownerKey,self,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self.chat presentViewController:export animated:YES completion:nil];
    }]];
    [self.chat presentViewController:alert animated:YES completion:nil];
}
@end
