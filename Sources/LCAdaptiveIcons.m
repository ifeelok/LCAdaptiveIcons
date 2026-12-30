// LCAdaptiveIcons — a LiveContainer UIAddOn
// Version: 0.1.0
//
// LiveContainer can already generate light/dark variants of guest app icons,
// but which one is shown is controlled by a manual toggle: the
// `darkModeIcon` boolean in LiveContainer's app-group UserDefaults
// (Settings -> dark mode icon). This add-on takes over that toggle and keeps
// it in sync with the system appearance, so icons switch automatically when
// iOS switches between light and dark mode.
//
// It does not replace any UI, so it can be used together with desktop/grid
// add-ons (as long as they read the same `darkModeIcon` preference).

#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <objc/runtime.h>

static NSString *const kLCDarkModeIconKey = @"darkModeIcon";

#pragma mark - Locating LiveContainer's shared defaults

static NSUserDefaults *LCSharedDefaults(void) {
    static NSUserDefaults *defaults = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        // 1. The exact instance LiveContainer's SwiftUI views observe via
        //    @AppStorage(store: LCUtils.appGroupUserDefault), if exposed.
        Class utilsClass = NSClassFromString(@"LCUtils");
        SEL appGroupSelector = NSSelectorFromString(@"appGroupUserDefault");
        if (utilsClass && [utilsClass respondsToSelector:appGroupSelector]) {
            id value = ((id (*)(id, SEL))objc_msgSend)(utilsClass, appGroupSelector);
            if ([value isKindOfClass:[NSUserDefaults class]]) {
                defaults = value;
            }
        }

        // 2. LiveContainer's own category accessor.
        if (!defaults) {
            SEL sharedSelector = NSSelectorFromString(@"lcSharedDefaults");
            if ([NSUserDefaults respondsToSelector:sharedSelector]) {
                id value = ((id (*)(id, SEL))objc_msgSend)([NSUserDefaults class], sharedSelector);
                if ([value isKindOfClass:[NSUserDefaults class]]) {
                    defaults = value;
                }
            }
        }

        // 3. Rebuild the suite from the app group ID.
        if (!defaults) {
            NSString *appGroupID = nil;
            Class sharedUtilsClass = NSClassFromString(@"LCSharedUtils");
            SEL appGroupIDSelector = NSSelectorFromString(@"appGroupID");
            if (sharedUtilsClass && [sharedUtilsClass respondsToSelector:appGroupIDSelector]) {
                id value = ((id (*)(id, SEL))objc_msgSend)(sharedUtilsClass, appGroupIDSelector);
                if ([value isKindOfClass:[NSString class]] && [(NSString *)value length] > 0) {
                    appGroupID = value;
                }
            }
            if (!appGroupID) {
                appGroupID = [NSUserDefaults.standardUserDefaults stringForKey:@"LCAppGroupID"];
            }
            if (appGroupID.length > 0) {
                defaults = [[NSUserDefaults alloc] initWithSuiteName:appGroupID];
            }
        }

        if (!defaults) {
            defaults = NSUserDefaults.standardUserDefaults;
        }
    });
    return defaults;
}

#pragma mark - Syncing

static void LCSyncDarkModeIcon(UIUserInterfaceStyle style) {
    if (style == UIUserInterfaceStyleUnspecified) {
        style = UIScreen.mainScreen.traitCollection.userInterfaceStyle;
    }
    if (style == UIUserInterfaceStyleUnspecified) {
        return;
    }

    BOOL dark = (style == UIUserInterfaceStyleDark);
    NSUserDefaults *defaults = LCSharedDefaults();
    if ([defaults boolForKey:kLCDarkModeIconKey] == dark &&
        [defaults objectForKey:kLCDarkModeIconKey] != nil) {
        return;
    }

    // Notify KVO observers (SwiftUI's @AppStorage) on this instance.
    [defaults willChangeValueForKey:kLCDarkModeIconKey];
    [defaults setBool:dark forKey:kLCDarkModeIconKey];
    [defaults didChangeValueForKey:kLCDarkModeIconKey];
}

static void LCSyncFromCurrentTraits(void) {
    UIUserInterfaceStyle style = UIUserInterfaceStyleUnspecified;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) {
            continue;
        }
        for (UIWindow *window in [(UIWindowScene *)scene windows]) {
            style = window.traitCollection.userInterfaceStyle;
            if (style != UIUserInterfaceStyleUnspecified) {
                break;
            }
        }
        if (style != UIUserInterfaceStyleUnspecified) {
            break;
        }
    }
    LCSyncDarkModeIcon(style);
}

#pragma mark - Trait observer

// A zero-size, hidden view attached to each window purely so we get trait
// change callbacks when the system appearance flips while LiveContainer is
// in the foreground.
@interface LCAdaptiveIconsObserverView : UIView
@end

@implementation LCAdaptiveIconsObserverView

- (instancetype)init {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        self.hidden = YES;
        self.userInteractionEnabled = NO;
        self.backgroundColor = UIColor.clearColor;
        if (@available(iOS 17.0, *)) {
            __weak typeof(self) weakSelf = self;
            Class styleTraitClass = NSClassFromString(@"UITraitUserInterfaceStyle");
            if (styleTraitClass) {
                [self registerForTraitChanges:@[styleTraitClass]
                                  withHandler:^(id<UITraitEnvironment> traitEnvironment,
                                                UITraitCollection *previousTraitCollection) {
                    (void)traitEnvironment;
                    (void)previousTraitCollection;
                    __strong typeof(weakSelf) strongSelf = weakSelf;
                    if (strongSelf) {
                        LCSyncDarkModeIcon(strongSelf.traitCollection.userInterfaceStyle);
                    }
                }];
            }
        }
    }
    return self;
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (self.window) {
        LCSyncDarkModeIcon(self.traitCollection.userInterfaceStyle);
    }
}

// Fallback for iOS 15/16, where registerForTraitChanges: is unavailable.
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (previousTraitCollection.userInterfaceStyle != self.traitCollection.userInterfaceStyle) {
        LCSyncDarkModeIcon(self.traitCollection.userInterfaceStyle);
    }
}

@end

static void LCAttachObservers(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) {
            continue;
        }
        for (UIWindow *window in [(UIWindowScene *)scene windows]) {
            BOOL alreadyAttached = NO;
            for (UIView *subview in window.subviews) {
                if ([subview isKindOfClass:[LCAdaptiveIconsObserverView class]]) {
                    alreadyAttached = YES;
                    break;
                }
            }
            if (!alreadyAttached) {
                [window insertSubview:[[LCAdaptiveIconsObserverView alloc] init] atIndex:0];
            }
        }
    }
    LCSyncFromCurrentTraits();
}

#pragma mark - Entry point

__attribute__((constructor))
static void LCAdaptiveIconsInit(void) {
    // UIAddOns are dlopen'ed into the LiveContainer host process before its
    // UI exists, so wait for the app/scene lifecycle instead of touching
    // UIKit windows here.
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    void (^activate)(NSNotification *) = ^(NSNotification *notification) {
        (void)notification;
        dispatch_async(dispatch_get_main_queue(), ^{
            LCAttachObservers();
        });
    };
    [center addObserverForName:UIApplicationDidFinishLaunchingNotification
                        object:nil
                         queue:NSOperationQueue.mainQueue
                    usingBlock:activate];
    [center addObserverForName:UIApplicationDidBecomeActiveNotification
                        object:nil
                         queue:NSOperationQueue.mainQueue
                    usingBlock:activate];
    [center addObserverForName:UISceneDidActivateNotification
                        object:nil
                         queue:NSOperationQueue.mainQueue
                    usingBlock:activate];
    [center addObserverForName:UIWindowDidBecomeKeyNotification
                        object:nil
                         queue:NSOperationQueue.mainQueue
                    usingBlock:activate];
}
