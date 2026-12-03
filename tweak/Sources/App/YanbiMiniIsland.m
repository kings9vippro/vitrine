// A touch-through Now Playing overlay for iPhones with a notch.
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <sys/utsname.h>
#import "Core/SGCore.h"
#import "Core/SGGlass.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/SGLastTrack.h"
#import "YanbiMiniIsland.h"

// UIKit exposes safe area insets but no cutout rectangle. Use the visual profile of
// known notch models and let ActivityKit handle the hardware Dynamic Island.
static CGFloat SGYanbiNotchWidthRatio(void) {
    static CGFloat ratio;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        struct utsname device;
        if (uname(&device) != 0) return;
        NSString *model = [NSString stringWithUTF8String:device.machine];
        if (!model) return;
        NSArray<NSString *> *wide = @[@"iPhone10,3", @"iPhone10,6", @"iPhone11,2", @"iPhone11,4", @"iPhone11,6",
                                    @"iPhone11,8", @"iPhone12,1", @"iPhone12,3", @"iPhone12,5", @"iPhone13,1",
                                    @"iPhone13,2", @"iPhone13,3", @"iPhone13,4"];
        NSArray<NSString *> *narrow = @[@"iPhone14,2", @"iPhone14,3", @"iPhone14,4", @"iPhone14,5",
                                      @"iPhone14,7", @"iPhone14,8", @"iPhone17,5"];
        if ([wide containsObject:model]) ratio = 0.55;
        else if ([narrow containsObject:model]) ratio = 0.46;
    });
    return ratio;
}

@interface SGYanbiIslandCoordinator : NSObject <SGPlayerStateObserver>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) UIView *capsule;
@property (nonatomic, strong) UIVisualEffectView *glass;
@property (nonatomic, strong) CAGradientLayer *sheen;
@property (nonatomic, strong) UIImageView *cover;
@property (nonatomic, strong) NSURL *coverURL;
@property (nonatomic, strong) UILabel *title;
@property (nonatomic, strong) UILabel *subtitle;
@property (nonatomic, strong) UIImageView *stateIcon;
@property (nonatomic, copy) NSString *stateSymbol;
@property (nonatomic) BOOL hasTrack;
+ (instancetype)shared;
- (void)start;
- (void)refresh;
- (void)layoutIn:(UIView *)root;
- (void)updateMusic:(SPTPlayerState *)state;
@end

@interface SGYanbiPassThroughWindow : UIWindow
@end
@implementation SGYanbiPassThroughWindow
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    return nil;
}
@end

@interface SGYanbiOverlayController : UIViewController
@end
@implementation SGYanbiOverlayController
- (void)loadView {
    UIView *view = [UIView new];
    view.backgroundColor = UIColor.clearColor;
    view.userInteractionEnabled = NO;
    self.view = view;
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [[SGYanbiIslandCoordinator shared] layoutIn:self.view];
}
- (void)viewSafeAreaInsetsDidChange {
    [super viewSafeAreaInsetsDidChange];
    [self.view setNeedsLayout];
}
@end

@implementation SGYanbiIslandCoordinator

+ (instancetype)shared {
    static SGYanbiIslandCoordinator *manager;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ manager = [SGYanbiIslandCoordinator new]; });
    return manager;
}

- (void)start {
    SGAddPlayerStateObserver(self);
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserver:self selector:@selector(refreshForNotification:) name:UIApplicationDidBecomeActiveNotification object:nil];
    [center addObserver:self selector:@selector(applicationWillResignActive:) name:UIApplicationWillResignActiveNotification object:nil];
    [center addObserver:self selector:@selector(refreshForNotification:) name:UISceneDidActivateNotification object:nil];
    [center addObserver:self selector:@selector(sceneWillDeactivate:) name:UISceneWillDeactivateNotification object:nil];
    [center addObserver:self selector:@selector(refreshForNotification:) name:UIWindowDidBecomeKeyNotification object:nil];
    [self refresh];
}

- (UIWindowScene *)foregroundScene {
    UIApplication *application = UIApplication.sharedApplication;
    if (application.applicationState != UIApplicationStateActive) return nil;
    for (UIScene *scene in application.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class] || scene.activationState != UISceneActivationStateForegroundActive)
            continue;
        UIWindowScene *candidate = (UIWindowScene *)scene;
        if (candidate.screen != UIScreen.mainScreen) continue;
        for (UIWindow *window in candidate.windows) {
            if (window.isKeyWindow) return candidate;
        }
    }
    return nil;
}

- (void)hide {
    self.window.hidden = YES;
}

- (void)applicationWillResignActive:(NSNotification *)notification {
    [self hide];
}

- (void)sceneWillDeactivate:(NSNotification *)notification {
    if (notification.object == self.window.windowScene) [self hide];
}

- (void)refreshForNotification:(NSNotification *)notification {
    [self refresh];
}

- (void)refresh {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self refresh]; });
        return;
    }
    UIWindowScene *scene = SGFlag(SGKeyYanbiMiniIsland, YES) ? [self foregroundScene] : nil;
    if (!scene) {
        [self hide];
        return;
    }
    if (self.window.windowScene != scene) {
        [self hide];
        [self createWindowInScene:scene];
    }
    [self updateMusic:SGPlayerState()];
    self.window.hidden = NO;
    [self layoutIn:self.window.rootViewController.view];
}

- (void)createWindowInScene:(UIWindowScene *)scene {
    SGYanbiPassThroughWindow *window = [[SGYanbiPassThroughWindow alloc] initWithWindowScene:scene];
    window.frame = scene.coordinateSpace.bounds;
    window.windowLevel = UIWindowLevelNormal + 5;
    window.backgroundColor = UIColor.clearColor;
    window.userInteractionEnabled = NO;
    SGYanbiOverlayController *controller = [SGYanbiOverlayController new];
    window.rootViewController = controller;

    UIView *pill = [UIView new];
    pill.hidden = YES;
    pill.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.94];
    pill.layer.cornerRadius = 16;
    pill.layer.cornerCurve = kCACornerCurveContinuous;
    pill.layer.borderWidth = 0.5;
    pill.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.23].CGColor;
    pill.clipsToBounds = YES;
    [controller.view addSubview:pill];
    self.capsule = pill;

    if (!SGYanbiFastGlass() && !UIAccessibilityIsReduceTransparencyEnabled()) {
        UIVisualEffectView *glass = [[UIVisualEffectView alloc] initWithEffect:SGGlassEffect()];
        glass.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        SGShapeGlass(glass, 16, NO);
        [pill addSubview:glass];
        self.glass = glass;
        pill.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.62];
    } else {
        self.glass = nil;
    }
    CAGradientLayer *sheen = [CAGradientLayer layer];
    sheen.colors = @[(id)[UIColor colorWithWhite:1 alpha:0.18].CGColor,
                     (id)[UIColor colorWithWhite:1 alpha:0.02].CGColor];
    sheen.endPoint = CGPointMake(0.75, 1);
    [pill.layer addSublayer:sheen];
    self.sheen = sheen;

    UIImageView *cover = [UIImageView new];
    cover.layer.cornerRadius = 7;
    cover.layer.cornerCurve = kCACornerCurveContinuous;
    cover.clipsToBounds = YES;
    cover.backgroundColor = [UIColor colorWithWhite:0.2 alpha:1];
    cover.tintColor = [UIColor colorWithWhite:0.9 alpha:1];
    [pill addSubview:cover];
    self.cover = cover;
    self.coverURL = nil;
    [self showCover:nil animated:NO];

    UILabel *title = [UILabel new];
    title.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
    title.textColor = UIColor.whiteColor;
    title.lineBreakMode = NSLineBreakByTruncatingTail;
    [pill addSubview:title];
    self.title = title;

    UILabel *subtitle = [UILabel new];
    subtitle.font = [UIFont systemFontOfSize:9 weight:UIFontWeightMedium];
    subtitle.textColor = [UIColor colorWithWhite:0.76 alpha:1];
    subtitle.lineBreakMode = NSLineBreakByTruncatingTail;
    [pill addSubview:subtitle];
    self.subtitle = subtitle;

    UIImageView *symbol = [UIImageView new];
    symbol.tintColor = [UIColor colorWithWhite:0.92 alpha:1];
    symbol.contentMode = UIViewContentModeCenter;
    [pill addSubview:symbol];
    self.stateIcon = symbol;
    self.stateSymbol = nil;
    self.window = window;
}

- (void)layoutIn:(UIView *)root {
    if (root.window != self.window || !self.capsule) return;
    UIWindowScene *scene = self.window.windowScene;
    CGFloat w = CGRectGetWidth(root.bounds);
    CGFloat top = root.safeAreaInsets.top;
    for (UIWindow *candidate in scene.windows) {
        if (candidate.isKeyWindow) {
            top = MAX(top, candidate.safeAreaInsets.top);
            break;
        }
    }
    BOOL show = self.hasTrack && UIInterfaceOrientationIsPortrait(scene.interfaceOrientation)
        && top >= 38 && top < 54 && w >= 320;
    self.capsule.hidden = !show;
    if (!show) return;

    CGFloat scale = MAX(1.0, scene.screen.scale);
    CGFloat width = floor(MIN(w * SGYanbiNotchWidthRatio(), w - 164) * scale) / scale;
    CGFloat x = round((w - width) * scale / 2) / scale;
    CGFloat textWidth = width - 70;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    // Draw below the safe area so the track text is visible on the physical screen.
    self.capsule.frame = CGRectMake(x, top + 2, width, 32);
    self.glass.frame = self.capsule.bounds;
    self.sheen.frame = self.capsule.bounds;
    self.cover.frame = CGRectMake(12, 4, 24, 24);
    self.title.frame = CGRectMake(42, 3, textWidth, 14);
    self.subtitle.frame = CGRectMake(42, 17, textWidth, 12);
    self.stateIcon.frame = CGRectMake(width - 24, 6, 16, 20);
    [CATransaction commit];
}

- (void)showCover:(UIImage *)image animated:(BOOL)animated {
    if (animated) {
        CATransition *fade = [CATransition animation];
        fade.type = kCATransitionFade;
        fade.duration = 0.22;
        [self.cover.layer addAnimation:fade forKey:@"yanbi-cover"];
    }
    self.cover.contentMode = image ? UIViewContentModeScaleAspectFill : UIViewContentModeCenter;
    UIImageSymbolConfiguration *style = [UIImageSymbolConfiguration configurationWithPointSize:12 weight:UIImageSymbolWeightMedium];
    self.cover.image = image ?: [UIImage systemImageNamed:@"music.note" withConfiguration:style];
}

- (void)updateCover {
    SGShownTrack *track = self.hasTrack ? SGShownTrackNow() : nil;
    NSURL *url = track.current ? track.artworkURL : nil;
    if (url == self.coverURL || [url isEqual:self.coverURL]) return;
    self.coverURL = url;
    [self showCover:nil animated:NO];
    if (!url) return;

    UIImageView *view = self.cover;
    SGShownTrackArtwork(track, ^(UIImage *image) {
        if (!image || view != self.cover || ![url isEqual:self.coverURL]) return;
        BOOL animate = !self.window.hidden && !self.capsule.hidden && !UIAccessibilityIsReduceMotionEnabled();
        [self showCover:image animated:animate];
    });
}

- (void)updateMusic:(SPTPlayerState *)state {
    NSString *song = state.track.trackTitle;
    BOOL hasTrack = song.length > 0;
    BOOL visibilityChanged = self.hasTrack != hasTrack;
    self.hasTrack = hasTrack;
    [self updateCover];
    if (visibilityChanged) [self layoutIn:self.window.rootViewController.view];
    if (!hasTrack) return;

    NSString *artist = state.track.artistName;
    NSString *subtitle = artist.length ? artist : @"Yanbi · Spotify";
    NSString *symbol = state.isPlaying && !state.isPaused ? @"waveform" : @"pause.fill";
    if ([state respondsToSelector:@selector(isLoading)] && state.isLoading) symbol = @"hourglass";

    BOOL animate = !visibilityChanged && !self.window.hidden && !self.capsule.hidden && !UIAccessibilityIsReduceMotionEnabled();
    if (![self.title.text isEqualToString:song]) {
        if (animate) {
            CATransition *fade = [CATransition animation];
            fade.type = kCATransitionFade;
            fade.duration = 0.2;
            [self.title.layer addAnimation:fade forKey:@"yanbi-track"];
        }
        self.title.text = song;
    }
    if (![self.subtitle.text isEqualToString:subtitle]) self.subtitle.text = subtitle;
    if (![self.stateSymbol isEqualToString:symbol]) {
        if (animate) {
            CATransition *fade = [CATransition animation];
            fade.type = kCATransitionFade;
            fade.duration = 0.18;
            [self.stateIcon.layer addAnimation:fade forKey:@"yanbi-state"];
        }
        UIImageSymbolConfiguration *style = [UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightSemibold];
        self.stateIcon.image = [UIImage systemImageNamed:symbol withConfiguration:style];
        self.stateSymbol = symbol;
    }
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    if (self.window && !self.window.hidden) [self updateMusic:state];
}
@end

BOOL SGYanbiIslandSupported(void) {
    return UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPhone && SGYanbiNotchWidthRatio() > 0;
}

void SGYanbiIslandInstall(void) {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ SGYanbiIslandInstall(); });
        return;
    }
    if (!SGYanbiIslandSupported()) return;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ [[SGYanbiIslandCoordinator shared] start]; });
}

void SGYanbiIslandRefresh(void) {
    if (SGYanbiIslandSupported()) [[SGYanbiIslandCoordinator shared] refresh];
}
