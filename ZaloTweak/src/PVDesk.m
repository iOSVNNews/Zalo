// SPDX-License-Identifier: GPL-3.0-or-later
#import "PVDesk.h"
#import "PVDeskCore.h"
#import "PVBook.h"
#import "PVBookUI.h"
#import "PVAutoReply.h"
#import "PVBizPlus.h"
#import "PVAntiRecall.h"
#import "PVComposer.h"
#import "PVExtras.h"
#import "PVRemote.h"
#import "PVLock.h"
#import "PVMenu.h"
#import <UserNotifications/UserNotifications.h>
#import <LocalAuthentication/LocalAuthentication.h>
#import <PhotosUI/PhotosUI.h>
#import <ImageIO/ImageIO.h>
#import <objc/runtime.h>
#import <objc/message.h>

static NSUserDefaults *db(void) { return NSUserDefaults.standardUserDefaults; }
static NSString *pref(NSString *s) { return [@"pvdesk." stringByAppendingString:s]; }
static BOOL flag(NSString *s) { return [db() boolForKey:pref(s)]; }
static void setFlag(NSString *s, BOOL on) { [db() setBool:on forKey:pref(s)]; }
BOOL PVDeskOn(NSString *key) { return !PVLaunchRecovering() && !flag(@"pause") && flag(key); }
static id field(id thing, NSString *key) {
    @try { return [thing valueForKey:key]; } @catch (NSException *e) { return nil; }
}
NSString *PVDeskOwner(void) {
    Class c=NSClassFromString(@"ChatDataManager");
    SEL sel=NSSelectorFromString(@"shared");
    id mgr=[c respondsToSelector:sel] ? ((id(*)(id,SEL))objc_msgSend)(c,sel) : nil;
    id uid=field(mgr,@"userId");
    return [uid isKindOfClass:NSString.class] && [uid length] ? uid : nil;
}
static PVMenuItem *row(NSString *title, NSString *symbol, NSString *detail, void (^tap)(UIView *)) {
    PVMenuItem *item = [PVMenuItem row:title symbol:symbol tone:PVToneBlue value:nil tap:tap];
    item.detail = detail; item.leaves = tap != nil; return item;
}
static PVMenuSection *section(NSString *title, NSArray *items, NSString *note) {
    return [PVMenuSection title:title style:PVMenuRows items:items footer:note];
}

@interface PVDPush : PVMenuController
@property(nonatomic,strong) UNNotificationSettings *rights;
@end
@implementation PVDPush
- (void)viewDidLoad {
    [super viewDidLoad]; self.title = @"Kiểm tra thông báo";
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemRefresh target:self action:@selector(loadRights)];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(awakeAgain:) name:UIApplicationDidBecomeActiveNotification object:nil];
    [self loadRights];
}
- (void)awakeAgain:(NSNotification *)note { [self loadRights]; }
- (void)loadRights {
    __weak typeof(self) weak = self;
    [UNUserNotificationCenter.currentNotificationCenter getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *s){
        dispatch_async(dispatch_get_main_queue(), ^{ weak.rights = s; [weak refresh]; });
    }];
}
- (NSArray *)sections {
    UNNotificationSettings *s = self.rights;
    NSString *access = !s ? @"Đang đọc…" : s.authorizationStatus == UNAuthorizationStatusDenied ? @"Đã tắt trong Cài đặt" :
        s.authorizationStatus == UNAuthorizationStatusNotDetermined ? @"Chưa cấp quyền" :
        [NSString stringWithFormat:@"Biểu ngữ %@ · Âm thanh %@ · Màn hình khóa %@",
        s.alertSetting == UNNotificationSettingEnabled ? @"bật" : @"tắt", s.soundSetting == UNNotificationSettingEnabled ? @"bật" : @"tắt",
        s.lockScreenSetting == UNNotificationSettingEnabled ? @"bật" : @"tắt"];
    NSArray *steps = [PVAutoReply pvPushSteps];
    NSArray *labels = @[@"1. Quyền trên iPhone", @"2. Quyền Push khi ký", @"3. Đăng ký với Apple", @"4. Mã gói ứng dụng", @"5. Tiện ích thông báo"];
    NSArray *details = [@[access] arrayByAddingObjectsFromArray:steps];
    NSMutableArray *items = [NSMutableArray array];
    for (NSUInteger i = 0; i < labels.count; i++) [items addObject:row(labels[i],@"checklist",details[i],nil)];
    NSString *advice = PVAutoReply.pushFaultWords ?: @"Thử nhận một tin thật khi app đang ở nền.";
    if ([steps.lastObject containsString:@"thiếu"]) advice = [advice stringByAppendingString:@" Kiểm tra tiện ích và App Group của bản cài."];
    return @[section(@"Năm bước kiểm tra",items,advice),
        section(@"Thử trên máy",@[
            row(@"Mở Cài đặt iPhone",@"gearshape",nil,^(__unused UIView *v){ [UIApplication.sharedApplication openURL:[NSURL URLWithString:UIApplicationOpenSettingsURLString] options:@{} completionHandler:nil]; }),
            row(@"Thử sau 3 giây",@"bell",nil,^(__unused UIView *v){ [PVAutoReply sendTestNotification:^(NSString *msg, BOOL ok){ [PVBookUI toast:msg]; }]; }),
            row(@"Sao chép kết quả",@"doc.on.doc",@"Chỉ gồm năm trạng thái phía trên",^(__unused UIView *v){
                NSMutableArray *lines = [NSMutableArray array];
                for (NSUInteger i=0;i<labels.count;i++) [lines addObject:[NSString stringWithFormat:@"%@ — %@",labels[i],details[i]]];
                UIPasteboard.generalPasteboard.string = [lines componentsJoinedByString:@"\n"]; [PVBookUI toast:@"Đã sao chép"];
            })],@"Thông báo thử do iPhone tạo. Muốn kiểm tra đường truyền từ máy chủ, hãy dùng tin nhắn thật.")];
}
@end
UIViewController *PVPushPage(void) { return [PVDPush new]; }

static NSArray *actions(void) { return @[@"template",@"translate",@"paste",@"expand",@"clear",@"undo",@"pin"]; }
static NSDictionary *captions(void) { return @{@"template":@"Mẫu và QR",@"translate":@"Duyệt bản dịch",@"paste":@"Dán chữ",@"expand":@"Soạn rộng",@"clear":@"Xóa nháp",@"undo":@"Hoàn tác xóa",@"pin":@"Ghim hoặc bỏ ghim"}; }
static NSArray *ordered(void) { return PVDeskOrder([db() arrayForKey:pref(@"order")],actions()); }
static void auth(NSString *why, void (^finish)(BOOL)) {
    LAContext *ctx = [LAContext new];
    if (![ctx canEvaluatePolicy:LAPolicyDeviceOwnerAuthentication error:nil]) { [PVBookUI toast:@"Cần đặt mật mã iPhone"]; finish(NO); return; }
    [ctx evaluatePolicy:LAPolicyDeviceOwnerAuthentication localizedReason:why reply:^(BOOL ok,NSError *error){
        dispatch_async(dispatch_get_main_queue(),^{ finish(ok); });
    }];
}
static NSArray *pins(void);
static void savePins(NSArray *pins);
static NSArray *shownPins(void);
@interface PVDOrder : UITableViewController
@property(nonatomic) BOOL chats;
@property(nonatomic,strong) NSMutableArray *list;
@property(nonatomic,copy) NSString *owner;
@end
@implementation PVDOrder
- (void)viewDidLoad {
    [super viewDidLoad]; self.title = self.chats ? @"Chat đã ghim" : @"Kéo để sắp xếp";
    self.owner = PVDeskOwner();
    self.list = [(self.chats ? shownPins() : ordered()) mutableCopy];
    self.tableView.allowsSelectionDuringEditing = YES; [self setEditing:YES animated:NO];
    if (!self.list.count) { UILabel *l=[UILabel new]; l.numberOfLines=0; l.textAlignment=NSTextAlignmentCenter;
        l.text=@"Mở chat và chọn Ghim chat nhanh\ntrong menu Zalỏ."; self.tableView.backgroundView=l; }
}
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return self.list.count; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *c=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    id item=self.list[ip.row];
    c.textLabel.text=self.chats ? (flag(@"name") || [db() boolForKey:@"pvu.hidelist"] ? @"Trò chuyện" : item[@"name"]) : captions()[item];
    if (!self.chats) c.imageView.image=[UIImage systemImageNamed:flag([@"hide." stringByAppendingString:item])?@"circle":@"checkmark.circle.fill"];
    c.showsReorderControl=YES; return c;
}
- (UITableViewCellEditingStyle)tableView:(UITableView *)t editingStyleForRowAtIndexPath:(NSIndexPath *)ip {
    return self.chats ? UITableViewCellEditingStyleDelete : UITableViewCellEditingStyleNone;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:NO]; if (self.chats) return;
    NSString *key=[@"hide." stringByAppendingString:self.list[ip.row]]; setFlag(key,!flag(key)); [t reloadData];
}
- (void)storeList {
    if (!self.chats) [db() setObject:self.list forKey:pref(@"order")];
    else if ([self.owner isEqual:PVDeskOwner()]) {
        NSMutableArray *all=[self.list mutableCopy];
        for (NSDictionary *p in pins()) if (![shownPins() containsObject:p]) [all addObject:p];
        savePins(all);
    }
}
- (void)tableView:(UITableView *)t moveRowAtIndexPath:(NSIndexPath *)a toIndexPath:(NSIndexPath *)b {
    id object=self.list[a.row]; [self.list removeObjectAtIndex:a.row]; [self.list insertObject:object atIndex:b.row]; [self storeList];
}
- (void)tableView:(UITableView *)t commitEditingStyle:(UITableViewCellEditingStyle)style forRowAtIndexPath:(NSIndexPath *)ip {
    if (style==UITableViewCellEditingStyleDelete) { [self.list removeObjectAtIndex:ip.row]; [self storeList]; [t reloadData]; }
}
@end
@interface PVDSettings : PVMenuController
@property(nonatomic,copy) NSArray *existing;
@property(nonatomic) NSInteger filter;
@end
@implementation PVDSettings
- (void)viewDidLoad {
    [super viewDidLoad]; self.title=@"Công cụ và riêng tư";
    UISegmentedControl *bar=[[UISegmentedControl alloc] initWithItems:@[@"Tất cả",@"Đang bật",@"Đang tắt"]];
    bar.selectedSegmentIndex=0; [bar addTarget:self action:@selector(filterChanged:) forControlEvents:UIControlEventValueChanged];
    bar.frame=CGRectMake(0,0,self.tableView.bounds.size.width,40); self.tableView.tableHeaderView=bar;
}
- (void)viewDidAppear:(BOOL)animated { [super viewDidAppear:animated]; [self refresh]; }
- (void)filterChanged:(UISegmentedControl *)bar { self.filter=bar.selectedSegmentIndex; [self refresh]; }
- (PVMenuItem *)toggle:(NSString *)key title:(NSString *)title {
    __weak typeof(self) weak=self;
    return [PVMenuItem toggle:title symbol:@"switch.2" tone:PVToneTeal detail:nil isOn:^BOOL{ return flag(key); } flip:^(BOOL on){
        void (^save)(BOOL)=^(BOOL allowed){
            if (allowed) { setFlag(key,on); [NSNotificationCenter.defaultCenter postNotificationName:@"PVDeskChanged" object:nil]; }
            dispatch_async(dispatch_get_main_queue(),^{ [weak refresh]; });
        };
        if ([key hasPrefix:@"lock"]) auth(@"Xác nhận thay đổi khóa riêng tư",save); else save(YES);
    }];
}
- (NSArray *)sections {
    __weak typeof(self) weak=self;
    NSMutableArray *groups=[NSMutableArray array];
    if (!self.filter) {
        [groups addObject:section(@"Điều khiển",@[
            [self toggle:@"pause" title:@"Tạm dừng công cụ giao diện mới"],
            row(@"Sắp xếp thanh soạn tin",@"arrow.up.arrow.down",@"Chạm để ẩn nút. Kéo để đổi chỗ.",^(__unused UIView *v){ [weak open:[PVDOrder new]]; }),
            row(@"Quản lý chat đã ghim",@"pin",nil,^(__unused UIView *v){ PVDOrder *p=[PVDOrder new]; p.chats=YES; [weak open:p]; })],
            @"Mở lại màn hình chat để áp dụng. Tạm dừng vẫn giữ các khóa, che thông tin và cài đặt đã lưu.")];
    }
    NSArray *specs=@[
        @[@"Trò chuyện",@[@"pins",@"Thanh chat đã ghim"],@[@"bar",@"Thanh công cụ soạn tin"],@[@"review",@"Duyệt bản dịch trước khi chèn"],@[@"voice",@"Trình nghe tin thoại có chỉnh tốc độ"]],
        @[@"Riêng tư",@[@"avatar",@"Che ảnh đại diện"],@[@"name",@"Che tên trong danh sách"],@[@"preview",@"Che tin nhắn gần nhất"],@[@"lockAudio",@"Khóa kho ghi âm bằng Face ID hoặc mật mã"],@[@"lockBook",@"Khóa sổ khách bằng Face ID hoặc mật mã"]],
        @[@"Hiển thị",@[@"zoom",@"Phóng chữ riêng trong tin nhắn"],@[@"compact",@"Thu gọn nền bong bóng kính"],@[@"tabs",@"Thu thanh tab sau 5 giây"]]];
    for (NSArray *spec in specs) {
        NSMutableArray *items=[NSMutableArray array];
        for (NSUInteger i=1;i<spec.count;i++) {
            NSArray *entry=spec[i];
            if (!self.filter || flag(entry[0])==(self.filter==1)) [items addObject:[self toggle:entry[0] title:entry[1]]];
        }
        if (items.count) [groups addObject:section(spec[0],items,[spec[0] isEqual:@"Riêng tư"] ? @"Tùy chọn che toàn bộ danh sách trong Riêng tư được ưu tiên. Khóa giới hạn truy cập trên màn hình, không mã hóa tệp." : nil)];
    }
    NSMutableArray *tiles=[NSMutableArray array];
    for (PVMenuItem *item in self.existing) if (item.isOn && (!self.filter || item.isOn()==(self.filter==1))) {
        [tiles addObject:[PVMenuItem toggle:item.title symbol:item.symbol tone:item.tone detail:item.detail isOn:item.isOn flip:^(BOOL on) {
            if (item.flip) item.flip(on);
            dispatch_async(dispatch_get_main_queue(), ^{ [weak refresh]; });
        }]];
    }
    if (tiles.count) [groups addObject:section(@"Công tắc ở menu chính",tiles,nil)];
    return groups;
}
@end
UIViewController *PVDeskPage(NSArray *tiles) { PVDSettings *p=[PVDSettings new]; p.existing=tiles; return p; }

// Pins are local to the current account. Images and badges come only from rows
// Zalo has already rendered. Never save photos, previews or unread counts.
static NSString *pinKey(void) {
    NSString *who=PVDeskOwner(); return who.length ? [@"pvdesk.pins." stringByAppendingString:who] : nil;
}
static NSArray *pins(void) {
    NSString *key=pinKey(); if (!key) return @[];
    NSMutableArray *out=[NSMutableArray array];
    for (id p in [db() arrayForKey:key]) {
        if (![p isKindOfClass:NSDictionary.class] || ![p[@"name"] isKindOfClass:NSString.class] || ![p[@"id"] isKindOfClass:NSString.class]) continue;
        NSString *sid=p[@"id"]; if (sid.length<2) continue;
        if ([sid isEqual:PVDeskID([sid substringFromIndex:1],[sid hasPrefix:@"g"])]) [out addObject:p];
        if (out.count>=20) break;
    }
    return out;
}
static void savePins(NSArray *list) {
    NSString *key=pinKey(); if (!key) return;
    [db() setObject:list forKey:key];
    [NSNotificationCenter.defaultCenter postNotificationName:@"PVDeskChanged" object:nil];
}
static BOOL allowedPin(NSString *sid) {
    if (sid.length<2) return NO;
    NSString *raw=[sid substringFromIndex:1]; BOOL group=[sid hasPrefix:@"g"];
    Class type=NSClassFromString(@"SearchGlobalFlowManager");
    SEL shared=NSSelectorFromString(@"sharedSearchGlobalFlowManager");
    id mgr=[type respondsToSelector:shared]?((id(*)(id,SEL))objc_msgSend)(type,shared):nil;
    if (![mgr respondsToSelector:NSSelectorFromString(group?@"checkIsHiddenChatWithGroupId:":@"checkIsHiddenChatWithUid:")]) return NO;
    return !PVLockHas(raw) && !PVXHiddenThread(raw.longLongValue,group);
}
static NSArray *shownPins(void) {
    NSMutableArray *result=[NSMutableArray array];
    for (NSDictionary *p in pins()) if (allowedPin(p[@"id"])) [result addObject:p];
    return result;
}
PVMenuItem *PVDeskPin(NSString *thread, BOOL group, NSString *name) {
    NSString *sid=PVDeskID(thread,group), *owner=PVDeskOwner();
    if (!owner.length || !allowedPin(sid)) return nil;
    BOOL exists=[[pins() valueForKey:@"id"] containsObject:sid];
    return row(exists?@"Bỏ ghim chat nhanh":@"Ghim chat nhanh",@"pin",nil,^(__unused UIView *v){
        if (![owner isEqual:PVDeskOwner()] || !allowedPin(sid)) return;
        NSMutableArray *list=[pins() mutableCopy];
        NSUInteger idx=[[list valueForKey:@"id"] indexOfObject:sid];
        if (idx!=NSNotFound) [list removeObjectAtIndex:idx];
        else {
            if (list.count>=20) { [PVBookUI toast:@"Đã ghim 20 chat"]; return; }
            [list addObject:@{@"id":sid,@"name":name.length?name:@"Chat"}]; setFlag(@"pins",YES);
        }
        savePins(list); [PVBookUI toast:idx==NSNotFound ? @"Đã ghim vào danh sách chat" : @"Đã bỏ ghim"];
    });
}
static char shelfKey, barKey;
@interface PVDShelf : UIScrollView
@property(nonatomic,weak) UIViewController *vc;
@property(nonatomic,copy) NSString *owner;
@property(nonatomic,strong) NSMutableDictionary *buttons;
@property(nonatomic) BOOL inset;
@end
static NSHashTable<PVDShelf *> *shelves;
@implementation PVDShelf
- (void)removeFromSuperview {
    if (self.inset && self.vc) {
        self.inset=NO; UIEdgeInsets pad=self.vc.additionalSafeAreaInsets;
        pad.top=MAX(0,pad.top-66); self.vc.additionalSafeAreaInsets=pad;
    }
    [super removeFromSuperview];
}
- (void)refreshPins:(NSNotification *)note {
    if (!self.superview) return;
    for (UIView *child in self.buttons.allValues) [child removeFromSuperview];
    self.buttons=[NSMutableDictionary dictionary]; self.owner=PVDeskOwner();
    if (!PVDeskOn(@"pins") || [db() boolForKey:@"pvu.hidelist"]) { [self removeFromSuperview]; return; }
    CGFloat x=8;
    for (NSDictionary *pin in shownPins()) {
        NSString *sid=pin[@"id"];
        UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem]; b.frame=CGRectMake(x,2,70,62);
        UIImageView *photo=[[UIImageView alloc] initWithFrame:CGRectMake(16,1,38,38)];
        photo.tag=101; photo.contentMode=UIViewContentModeScaleAspectFill; photo.layer.cornerRadius=19; photo.clipsToBounds=YES;
        photo.backgroundColor=UIColor.tertiarySystemFillColor;
        photo.image=[UIImage systemImageNamed:[sid hasPrefix:@"g"]?@"person.2.circle.fill":@"person.circle.fill"];
        [b addSubview:photo];
        UILabel *badge=[[UILabel alloc] initWithFrame:CGRectMake(44,0,26,17)]; badge.tag=102; badge.hidden=YES;
        badge.layer.cornerRadius=8; badge.clipsToBounds=YES; badge.textAlignment=NSTextAlignmentCenter;
        badge.backgroundColor=UIColor.systemRedColor; badge.textColor=UIColor.whiteColor; badge.font=[UIFont boldSystemFontOfSize:11]; [b addSubview:badge];
        UILabel *label=[[UILabel alloc] initWithFrame:CGRectMake(0,40,70,19)]; label.font=[UIFont systemFontOfSize:12];
        label.textAlignment=NSTextAlignmentCenter; label.text=flag(@"name")?@"Chat":pin[@"name"];
        [b addSubview:label]; b.accessibilityLabel=label.text;
        __weak typeof(self) weak=self;
        [b addAction:[UIAction actionWithHandler:^(__unused UIAction *a){
            if (![weak.owner isEqual:PVDeskOwner()] || !allowedPin(sid)) { [weak refreshPins:nil]; return; }
            Class c=NSClassFromString(@"ChatUIManager");
            SEL go=NSSelectorFromString([sid hasPrefix:@"g"] ? @"navigateToChatGroupViewWithGroupId:" : @"navigateToChatSingleViewWithUserId:");
            if ([c respondsToSelector:go]) ((BOOL(*)(id,SEL,id))objc_msgSend)(c,go,[sid substringFromIndex:1]);
            else [PVBookUI toast:@"Không mở được chat"];
        }] forControlEvents:UIControlEventTouchUpInside];
        self.buttons[sid]=b; [self addSubview:b]; x+=74;
    }
    self.contentSize=CGSizeMake(x,64);
    if (!self.buttons.count) [self removeFromSuperview];
}
@end
static UIImage *avatar(UIView *view, int depth) {
    if (depth>6 || view.hidden || view.alpha<.05) return nil;
    if ([view isKindOfClass:UIImageView.class] && view.bounds.size.width>=30 && view.bounds.size.width<=78 &&
        fabs(view.bounds.size.width-view.bounds.size.height)<3 && !((UIImageView *)view).image.isSymbolImage) return ((UIImageView *)view).image;
    for (UIView *child in view.subviews) { UIImage *pic=avatar(child,depth+1); if (pic) return pic; }
    return nil;
}
static void refreshBadge(UIView *cell) {
    if (!shelves.count || !PVDeskOn(@"pins")) return;
    id item=field(cell,@"messageItem");
    id code=field(item,@"threadid"); NSString *sid=PVDeskID([code description],[field(item,@"isGroup") boolValue]);
    if (!sid) return;
    for (PVDShelf *s in shelves) {
        UIButton *b=s.buttons[sid];
        if (!b || !s.window || s.window!=cell.window || ![s.owner isEqual:PVDeskOwner()]) continue;
        b.hidden=!allowedPin(sid); if (b.hidden) continue;
        UIImage *pic=flag(@"avatar")?nil:avatar(cell,0);
        if (pic) ((UIImageView *)[b viewWithTag:101]).image=pic;
        id value=field(item,@"unreadCount") ?: field(item,@"unreadMessageCount") ?: field(item,@"unread");
        UILabel *badge=(id)[b viewWithTag:102];
        NSInteger count=[value respondsToSelector:@selector(integerValue)] ? [value integerValue] : 0;
        badge.hidden=count<=0; badge.text=count>99?@"99+":[@(count) stringValue];
    }
}

// A user moves the ribbon with the keyboard. Undo belongs to this chat view only.
@interface PVDRibbon : UIScrollView
@property(nonatomic,weak) UIViewController *chat;
@property(nonatomic,copy) NSString *signature;
@end
@implementation PVDRibbon
- (void)layoutActions {
    CGFloat top=PVComposerTop(self);
    self.hidden=top==CGFLOAT_MAX || top<110 || PVLockCovers(self.chat) || self.chat!=PVChat.current;
    if (self.hidden) return;
    UIView *host=self.superview; CGFloat left=host.safeAreaInsets.left+9;
    CGFloat y=top-50;
    for (UIView *v in host.subviews) if ([NSStringFromClass(v.class) isEqual:@"PVTranslateBar"] && !v.hidden) y=MIN(y,CGRectGetMinY(v.frame)-48);
    CGRect frame=CGRectMake(left,y,MAX(0,host.bounds.size.width-left-host.safeAreaInsets.right-85),44);
    if (!CGRectEqualToRect(frame,self.frame)) self.frame=frame;
    NSMutableArray *wanted=[NSMutableArray array];
    for (NSString *key in ordered()) if (!flag([@"hide." stringByAppendingString:key])) [wanted addObject:key];
    NSString *signature=[wanted componentsJoinedByString:@","];
    if ([self.signature isEqual:signature]) return;
    self.signature=signature;
    for (UIView *child in self.subviews.copy) if ([child isKindOfClass:UIButton.class]) [child removeFromSuperview];
    NSDictionary *icons=@{@"template":@"text.bubble",@"translate":@"globe",@"paste":@"doc.on.clipboard",@"expand":@"arrow.up.left.and.arrow.down.right",@"clear":@"trash",@"undo":@"arrow.uturn.backward",@"pin":@"pin"};
    CGFloat x=0;
    for (NSString *action in wanted) {
        UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem]; b.frame=CGRectMake(x,0,44,44);
        b.accessibilityLabel=captions()[action]; [b setImage:[UIImage systemImageNamed:icons[action]] forState:UIControlStateNormal];
        __weak typeof(self) weak=self;
        [b addAction:[UIAction actionWithHandler:^(__unused UIAction *sender){
            UIViewController *vc=weak.chat;
            if (!vc || vc!=PVChat.current || PVLockCovers(vc)) return;
            if ([action isEqual:@"template"]) {
                UIViewController *templates=[PVBookUI templatesControllerForThread:PVChat.threadId group:PVChat.isGroup name:PVChat.displayName];
                [vc presentViewController:[[UINavigationController alloc] initWithRootViewController:templates] animated:YES completion:nil];
            } else if ([action isEqual:@"pin"]) {
                PVMenuItem *p=PVDeskPin(PVChat.threadId,PVChat.isGroup,PVChat.displayName);
                if (p.tap) p.tap(nil); else [PVBookUI toast:@"Không thể ghim cuộc trò chuyện này"];
            } else PVDeskCompose(action);
        }] forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:b]; x+=44;
    }
    self.contentSize=CGSizeMake(x,44);
}
@end
void PVDeskChat(UIViewController *vc, BOOL visible) {
    PVDRibbon *r=objc_getAssociatedObject(vc,&barKey);
    if (!visible || !PVDeskOn(@"bar") || PVLockCovers(vc)) {
        if (r) { [r removeFromSuperview]; objc_setAssociatedObject(vc,&barKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
        return;
    }
    if (!r) {
        r=[PVDRibbon new]; r.chat=vc; r.layer.cornerRadius=19; r.backgroundColor=UIColor.secondarySystemBackgroundColor;
        r.showsHorizontalScrollIndicator=NO; r.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;
        objc_setAssociatedObject(vc,&barKey,r,OBJC_ASSOCIATION_RETAIN_NONATOMIC); [vc.view addSubview:r];
    }
    [r layoutActions];
}
void PVDeskScreen(UIViewController *vc) {
    if (![vc isKindOfClass:NSClassFromString(@"InboxViewController")]) return;
    PVDShelf *s=objc_getAssociatedObject(vc,&shelfKey);
    if (!PVDeskOn(@"pins") || !pins().count || [db() boolForKey:@"pvu.hidelist"]) { [s removeFromSuperview]; return; }
    if (!s) {
        s=[PVDShelf new]; s.vc=vc; s.showsHorizontalScrollIndicator=NO;
        s.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;
        if (!shelves) shelves=[NSHashTable weakObjectsHashTable]; [shelves addObject:s];
        objc_setAssociatedObject(vc,&shelfKey,s,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [NSNotificationCenter.defaultCenter addObserver:s selector:@selector(refreshPins:) name:@"PVDeskChanged" object:nil];
        [NSNotificationCenter.defaultCenter addObserver:s selector:@selector(refreshPins:) name:UIApplicationWillEnterForegroundNotification object:nil];
    }
    if (!s.inset) {
        s.inset=YES; UIEdgeInsets pad=vc.additionalSafeAreaInsets; pad.top+=66; vc.additionalSafeAreaInsets=pad;
        [vc.view addSubview:s]; s.translatesAutoresizingMaskIntoConstraints=NO;
        [NSLayoutConstraint activateConstraints:@[[s.leadingAnchor constraintEqualToAnchor:vc.view.safeAreaLayoutGuide.leadingAnchor],
            [s.trailingAnchor constraintEqualToAnchor:vc.view.safeAreaLayoutGuide.trailingAnchor],
            [s.bottomAnchor constraintEqualToAnchor:vc.view.safeAreaLayoutGuide.topAnchor],
            [s.heightAnchor constraintEqualToConstant:66]]];
    }
    [s refreshPins:nil]; [vc.view setNeedsLayout];
    for (UIView *view in vc.view.subviews) if ([view isKindOfClass:UITableView.class]) for (UIView *c in [(UITableView *)view visibleCells]) [c setNeedsLayout];
}

// Per-field privacy masks. The legacy whole-row mask always takes precedence.
static char privacyKey;
static CGRect deskBox(UIView *host, NSString *property) {
    id child=field(host,property);
    if (![child isKindOfClass:UIView.class] || ![child isDescendantOfView:host]) return CGRectZero;
    return [child convertRect:[child bounds] toView:host];
}
void PVDeskRow(UIView *cell) {
    refreshBadge(cell);
    BOOL all=[db() boolForKey:@"pvu.hidelist"];
    BOOL face=flag(@"avatar"), name=flag(@"name"), preview=flag(@"preview");
    UIView *cover=objc_getAssociatedObject(cell,&privacyKey);
    if (all || !(face||name||preview)) {
        if (cover) { [cover removeFromSuperview]; objc_setAssociatedObject(cell,&privacyKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC); if (!all) cell.accessibilityElementsHidden=NO; }
        return;
    }
    if (!cover) {
        cover=[UIView new]; cover.userInteractionEnabled=NO;
        for (int i=0;i<3;i++) {
            UIView *block=[UIView new]; block.backgroundColor=UIColor.systemGray4Color; block.layer.cornerRadius=9; [cover addSubview:block];
        }
        objc_setAssociatedObject(cell,&privacyKey,cover,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (cover.superview!=cell) [cell addSubview:cover]; else if (cell.subviews.lastObject!=cover) [cell bringSubviewToFront:cover];
    cell.accessibilityElementsHidden=YES;
    cover.frame=cell.bounds; CGFloat w=cell.bounds.size.width,h=cell.bounds.size.height;
    CGRect sub=deskBox(cell,@"subtitleView"), pic=deskBox(cell,@"avatarView"), title=deskBox(cell,@"titleLabel");
    CGFloat left=CGRectIsEmpty(sub) ? 70 : CGRectGetMinX(sub);
    CGFloat split=CGRectIsEmpty(sub) ? h*.5 : CGRectGetMinY(sub);
    CGRect boxes[]={CGRectIsEmpty(pic)? CGRectMake(5,3,MAX(0,left-8),MAX(0,h-6)):CGRectInset(pic,-2,-2),
        CGRectIsEmpty(title)? CGRectMake(left-3,2,MAX(0,w-left),MAX(0,split-1)):CGRectInset(title,-3,-2),
        CGRectIsEmpty(sub)? CGRectMake(left-3,split,MAX(0,w-left),MAX(0,h-split-2)):CGRectInset(sub,-4,-2)};
    BOOL show[]={face,name,preview};
    for (int i=0;i<3;i++) { UIView *part=cover.subviews[i]; part.hidden=!show[i]; CGRect clipped=CGRectIntersection(cell.bounds,boxes[i]); part.frame=CGRectIsNull(clipped)?CGRectZero:clipped; }
}

// Collapsing a tab bar must always leave an accessible way to bring it back.
static char tabKey;
@interface PVDTab : NSObject
@property(nonatomic,weak) UITabBar *bar;
@property(nonatomic,strong) UIButton *button;
@property(nonatomic,strong) NSTimer *timer;
@property(nonatomic) BOOL collapsed;
@end
@implementation PVDTab
- (void)expand {
    [self.timer invalidate]; self.timer=nil;
    if (self.collapsed) { self.collapsed=NO; self.bar.alpha=1; }
    [self.button removeFromSuperview];
}
- (void)sync {
    UITabBar *bar=self.bar;
    if (!bar.window || bar.hidden || !PVDeskOn(@"tabs") || UIAccessibilityIsVoiceOverRunning()) { [self expand]; return; }
    if (self.collapsed) {
        if (self.button.superview!=bar.superview || !CGRectIntersectsRect(bar.frame,bar.superview.bounds)) [self expand];
        else self.button.center=CGPointMake(CGRectGetMidX(bar.frame),CGRectGetMinY(bar.frame)+23);
        return;
    }
    if (self.timer || bar.alpha<.99) return;
    __weak typeof(self) weak=self;
    self.timer=[NSTimer scheduledTimerWithTimeInterval:5 repeats:NO block:^(__unused NSTimer *timer){
        PVDTab *me=weak; me.timer=nil; UITabBar *tab=me.bar;
        if (!tab.window || tab.hidden || !PVDeskOn(@"tabs") || tab.alpha<.99 || UIAccessibilityIsVoiceOverRunning() ||
            !CGRectIntersectsRect(tab.frame,tab.superview.bounds)) return;
        UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem]; b.bounds=CGRectMake(0,0,72,44);
        b.backgroundColor=UIColor.secondarySystemBackgroundColor; b.layer.cornerRadius=22;
        [b setImage:[UIImage systemImageNamed:@"chevron.up"] forState:UIControlStateNormal]; b.accessibilityLabel=@"Hiện thanh tab";
        [b addAction:[UIAction actionWithHandler:^(__unused UIAction *a){ [weak expand]; [weak sync]; }] forControlEvents:UIControlEventTouchUpInside];
        me.button=b; [tab.superview addSubview:b]; me.collapsed=YES; tab.alpha=0; [me sync];
    }];
}
- (void)changed:(NSNotification *)note { [self expand]; [self sync]; }
- (void)dealloc { [_timer invalidate]; [_button removeFromSuperview]; }
@end
void PVDeskTabs(UITabBar *bar) {
    PVDTab *state=objc_getAssociatedObject(bar,&tabKey);
    if (!state && PVDeskOn(@"tabs") && [bar.delegate isKindOfClass:NSClassFromString(@"ZaloTabBarViewController")]) {
        state=[PVDTab new]; state.bar=bar; objc_setAssociatedObject(bar,&tabKey,state,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        for (NSString *name in @[@"PVDeskChanged",UIAccessibilityVoiceOverStatusDidChangeNotification,UIApplicationDidBecomeActiveNotification])
            [NSNotificationCenter.defaultCenter addObserver:state selector:@selector(changed:) name:name object:nil];
    }
    [state sync];
}

static char fontsKey;
static void fitWords(UIView *v, UIView *bubble, NSMapTable *seen, int depth) {
    if (depth>7 || v.hidden || v.alpha<.05 || [v isKindOfClass:UIControl.class]) return;
    if ([v isKindOfClass:UILabel.class]) {
        UILabel *l=(id)v;
        if (!l.text.length || l.font.pointSize<14 || l.font.pointSize>23 ||
            !CGRectContainsPoint(bubble.bounds,[l convertPoint:CGPointMake(CGRectGetMidX(l.bounds),CGRectGetMidY(l.bounds)) toView:bubble])) return;
        NSArray *pair=[seen objectForKey:l];
        if ([pair.lastObject isEqual:l.font]) return;
        UIFont *base=l.font, *large=[base fontWithSize:base.pointSize*1.12];
        if (!base || !large) return;
        [seen setObject:@[base,large] forKey:l]; l.font=large; return;
    }
    for (UIView *child in v.subviews) fitWords(child,bubble,seen,depth+1);
}
void PVDeskBubble(UIView *cell, BOOL reuse) {
    NSMapTable *map=objc_getAssociatedObject(cell,&fontsKey);
    if (reuse || !PVDeskOn(@"zoom")) {
        if (map) {
            for (UILabel *label in map.keyEnumerator) {
                NSArray *pair=[map objectForKey:label];
                if ([pair.lastObject isEqual:label.font]) label.font=pair.firstObject;
            }
            objc_setAssociatedObject(cell,&fontsKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return;
    }
    if (![cell isKindOfClass:NSClassFromString(@"ALMessageTableItemCell")]) return;
    UIView *bubble=field(cell,@"menuButton"); if (![bubble isKindOfClass:UIView.class]) return;
    if (!map) { map=[NSMapTable weakToStrongObjectsMapTable]; objc_setAssociatedObject(cell,&fontsKey,map,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    fitWords(cell,bubble,map,0);
}

// Authentication is scoped to a protected navigation stack. The cover is
// attached before display and put back whenever the app goes to background.
static char guardKey;
@interface PVDGuard : NSObject
@property(nonatomic,weak) UIViewController *root;
@property(nonatomic,strong) UIView *shield;
@property(nonatomic,copy) NSString *key;
@property(nonatomic) BOOL unlocked, asking;
@property(nonatomic) NSUInteger epoch;
@end
@implementation PVDGuard
- (void)open {
    if (self.asking || self.unlocked || !self.shield.window ||
        UIApplication.sharedApplication.applicationState!=UIApplicationStateActive) return;
    self.asking=YES; NSUInteger ticket=self.epoch;
    __weak typeof(self) weak=self;
    auth(@"Mở nội dung riêng tư",^(BOOL ok){
        PVDGuard *me=weak; me.asking=NO;
        if (!ok || !me || ticket!=me.epoch || !me.shield.window) return;
        me.unlocked=YES; [me.shield removeFromSuperview];
    });
}
- (void)leave {
    UIViewController *root=self.root;
    UINavigationController *nav=root.navigationController;
    NSUInteger i=[nav.viewControllers indexOfObject:root];
    if (nav && i!=NSNotFound && i>0) [nav popToViewController:nav.viewControllers[i-1] animated:NO];
    else [(nav ?: root) dismissViewControllerAnimated:NO completion:nil];
    [self.shield removeFromSuperview];
}
- (void)cover {
    UIViewController *root=self.root;
    if (!root || self.unlocked) return;
    if (!flag(self.key)) { [self.shield removeFromSuperview]; return; }
    UIView *host=root.navigationController.view ?: root.view;
    if (!self.shield) {
        UIView *v=[UIView new]; v.backgroundColor=UIColor.systemBackgroundColor; v.accessibilityViewIsModal=YES;
        v.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        UIButton *open=[UIButton buttonWithType:UIButtonTypeSystem], *exit=[UIButton buttonWithType:UIButtonTypeSystem];
        [open setTitle:@"Mở bằng Face ID hoặc mật mã" forState:UIControlStateNormal];
        [exit setTitle:@"Quay lại" forState:UIControlStateNormal];
        [open addTarget:self action:@selector(open) forControlEvents:UIControlEventTouchUpInside];
        [exit addTarget:self action:@selector(leave) forControlEvents:UIControlEventTouchUpInside];
        UIStackView *stack=[[UIStackView alloc] initWithArrangedSubviews:@[open,exit]];
        stack.axis=UILayoutConstraintAxisVertical; stack.spacing=24; stack.translatesAutoresizingMaskIntoConstraints=NO;
        [v addSubview:stack];
        [NSLayoutConstraint activateConstraints:@[[stack.centerXAnchor constraintEqualToAnchor:v.centerXAnchor],[stack.centerYAnchor constraintEqualToAnchor:v.centerYAnchor]]];
        self.shield=v;
    }
    self.shield.frame=host.bounds; [host addSubview:self.shield];
}
- (void)background:(NSNotification *)note {
    self.epoch++; self.unlocked=NO;
    UIViewController *root=self.root;
    if (!root.viewIfLoaded.window && !(root.navigationController && [root.navigationController.viewControllers containsObject:root])) return;
    [self cover];
}
- (void)active:(NSNotification *)note {
    if (self.shield.window && !self.asking && !self.unlocked) [self cover];
}
- (void)dealloc { [_shield removeFromSuperview]; }
@end
void PVDeskCover(UIViewController *vc) {
    NSString *name=NSStringFromClass(vc.class);
    NSString *key=[name isEqual:@"PVRecordsController"]?@"lockAudio":
        ([name isEqual:@"PVCustomersController"] || [name isEqual:@"PVCustomerController"] || [name isEqual:@"PVDebtsController"] || [name isEqual:@"PVApptsController"] ? @"lockBook":nil);
    if (!key || !flag(key)) return;
    // A child of the same protected navigation flow inherits its cover.
    for (UIViewController *parent in vc.navigationController.viewControllers) {
        if (parent==vc) break;
        PVDGuard *outer=objc_getAssociatedObject(parent,&guardKey);
        if ([outer.key isEqual:key]) { [outer cover]; return; }
    }
    PVDGuard *g=objc_getAssociatedObject(vc,&guardKey);
    if (!g) {
        g=[PVDGuard new]; g.root=vc; g.key=key;
        objc_setAssociatedObject(vc,&guardKey,g,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [NSNotificationCenter.defaultCenter addObserver:g selector:@selector(background:) name:UIApplicationDidEnterBackgroundNotification object:nil];
        [NSNotificationCenter.defaultCenter addObserver:g selector:@selector(active:) name:UIApplicationDidBecomeActiveNotification object:nil];
    }
    [g cover];
    dispatch_async(dispatch_get_main_queue(),^{ [g open]; });
}

// Use the system picker, scale the selected picture and remove photo metadata.
static char pickerOwner;
@interface PVDPick : NSObject <PHPickerViewControllerDelegate>
@property(nonatomic,strong) NSMutableDictionary *item;
@property(nonatomic,copy) void (^refresh)(void);
@end
@implementation PVDPick
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:nil];
    NSItemProvider *source=results.firstObject.itemProvider;
    if (!source) return;
    [source loadFileRepresentationForTypeIdentifier:@"public.image" completionHandler:^(NSURL *url,NSError *error){
        CGImageSourceRef src=url ? CGImageSourceCreateWithURL((__bridge CFURLRef)url,NULL):NULL;
        CGImageRef image=src ? CGImageSourceCreateThumbnailAtIndex(src,0,(__bridge CFDictionaryRef)@{
            (__bridge id)kCGImageSourceCreateThumbnailFromImageAlways:@YES,(__bridge id)kCGImageSourceCreateThumbnailWithTransform:@YES,
            (__bridge id)kCGImageSourceThumbnailMaxPixelSize:@960}):NULL;
        NSData *photo=image ? UIImageJPEGRepresentation([UIImage imageWithCGImage:image],.91):nil;
        if (image) CGImageRelease(image);
        if (src) CFRelease(src);
        dispatch_async(dispatch_get_main_queue(),^{
            if (!photo.length || photo.length>524288) { [PVBookUI toast:@"Chọn ảnh nhỏ hơn, tối đa 512 KB sau khi nén"]; return; }
            self.item[@"qrJPEG"]=[photo base64EncodedStringWithOptions:0]; [PVBook.shared save]; self.refresh();
        });
    }];
}
@end
void PVDeskQR(UIViewController *from, NSMutableDictionary *item, void (^refresh)(void)) {
    PVDPick *bridge=[PVDPick new]; bridge.item=item; bridge.refresh=refresh;
    PHPickerConfiguration *config=[PHPickerConfiguration new]; config.filter=PHPickerFilter.imagesFilter; config.selectionLimit=1;
    PHPickerViewController *picker=[[PHPickerViewController alloc] initWithConfiguration:config]; picker.delegate=bridge;
    objc_setAssociatedObject(picker,&pickerOwner,bridge,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [from presentViewController:picker animated:YES completion:nil];
}

@interface PVDPreview : UIViewController
@property(nonatomic,strong) NSData *data;
@property(nonatomic,copy) NSString *text,*thread,*owner,*recipient;
@property(nonatomic) BOOL group;
@end
@implementation PVDPreview
- (void)viewDidLoad {
    [super viewDidLoad]; self.view.backgroundColor=UIColor.systemBackgroundColor;
    UIImageView *preview=[[UIImageView alloc] initWithImage:[UIImage imageWithData:self.data]];
    preview.contentMode=UIViewContentModeScaleAspectFit; preview.clipsToBounds=YES;
    UITextView *message=[UITextView new]; message.text=self.text; message.editable=NO;
    message.font=[UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    UIButton *send=[UIButton buttonWithType:UIButtonTypeSystem], *back=[UIButton buttonWithType:UIButtonTypeSystem];
    [send setTitle:@"Gửi ảnh và lời nhắn" forState:UIControlStateNormal]; [send addTarget:self action:@selector(send:) forControlEvents:UIControlEventTouchUpInside];
    [back setTitle:@"Hủy" forState:UIControlStateNormal]; [back addTarget:self action:@selector(back) forControlEvents:UIControlEventTouchUpInside];
    UILabel *title=[UILabel new]; title.text=[@"Gửi tới " stringByAppendingString:self.recipient ?: @"chat hiện tại"]; title.numberOfLines=2;
    UIStackView *box=[[UIStackView alloc] initWithArrangedSubviews:@[title,preview,message,send,back]];
    box.axis=UILayoutConstraintAxisVertical; box.spacing=10; box.translatesAutoresizingMaskIntoConstraints=NO; [self.view addSubview:box];
    UILayoutGuide *g=self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[[box.topAnchor constraintEqualToAnchor:g.topAnchor constant:16],[box.bottomAnchor constraintEqualToAnchor:g.bottomAnchor constant:-12],
        [box.leadingAnchor constraintEqualToAnchor:g.leadingAnchor constant:18],[box.trailingAnchor constraintEqualToAnchor:g.trailingAnchor constant:-18],
        [preview.heightAnchor constraintEqualToAnchor:box.heightAnchor multiplier:.42]]];
}
- (void)back { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)send:(UIButton *)button {
    if (!self.owner.length || ![self.owner isEqual:PVDeskOwner()] || !self.thread.length ||
        (PVChat.threadId.length && (![PVChat.threadId isEqual:self.thread] || self.group!=PVChat.isGroup)) || PVLockCovers(PVChat.current)) {
        [PVBookUI toast:@"Hãy mở lại đúng cuộc trò chuyện"]; return;
    }
    button.enabled=NO;
    UIImage *image=[UIImage imageWithData:self.data];
    if (!image || !PVBizSendImage(self.data,image.size,self.thread,self.group)) {
        button.enabled=YES; [PVBookUI toast:@"Chưa gửi được ảnh. Lời nhắn vẫn chưa gửi."]; return;
    }
    BOOL sent=[PVAutoReply.shared sendText:self.text toThread:self.thread group:self.group];
    [self dismissViewControllerAnimated:YES completion:^{ [PVBookUI toast:sent?@"Đã chuyển ảnh và lời nhắn cho Zalo":@"Đã chuyển ảnh, chưa gửi được lời nhắn"]; }];
}
@end
void PVDeskPreview(UIViewController *from, NSData *data, NSString *text, NSString *thread, BOOL group, NSString *name) {
    if (!data.length || data.length>524288 || !thread.length) return;
    PVDPreview *p=[PVDPreview new]; p.data=data; p.text=text; p.thread=thread; p.owner=PVDeskOwner(); p.group=group; p.recipient=name;
    [from presentViewController:p animated:YES completion:nil];
}
