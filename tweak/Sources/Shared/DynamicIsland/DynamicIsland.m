#import "DynamicIsland.h"
#import "Core/SGCore.h"
#import "Shared/DeviceProfile/DeviceProfile.h"
#import "Shared/Player/PlayerState.h"
#import "Headers/SPTPlayer.h"
#import <QuartzCore/QuartzCore.h>

static char kDynamicIslandViewKey;
static __weak UIView *sg_dynamicIslandPlane;
static __weak UIWindow *sg_dynamicIslandWindow;

@interface SGDynamicIslandView : UIView
@property(nonatomic, strong) UIImageView *artworkView;
@property(nonatomic, strong) UILabel *titleLabel;
@property(nonatomic, strong) UILabel *artistLabel;
@property(nonatomic, strong) UIView *waveView;
@property(nonatomic, strong) NSArray<CALayer *> *waveBars;
@property(nonatomic, copy) NSString *trackURI;
@property(nonatomic, copy) NSString *artworkURL;
@property(nonatomic, strong) NSURLSessionDataTask *artworkTask;
- (void)applyState:(SPTPlayerState *)state;
- (void)setWavePlaying:(BOOL)playing;
- (void)prepareForRemoval;
@end

@implementation SGDynamicIslandView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;

    self.backgroundColor = UIColor.blackColor;
    self.layer.cornerRadius = 19;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.borderWidth = 0.6;
    self.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.13].CGColor;
    self.layer.shadowColor = UIColor.blackColor.CGColor;
    self.layer.shadowOpacity = 0.28;
    self.layer.shadowRadius = 9;
    self.layer.shadowOffset = CGSizeMake(0, 3);
    self.clipsToBounds = NO;
    self.userInteractionEnabled = NO;
    self.accessibilityElementsHidden = YES;
    self.isAccessibilityElement = NO;

    _artworkView = [[UIImageView alloc] initWithFrame:CGRectZero];
    _artworkView.contentMode = UIViewContentModeScaleAspectFill;
    _artworkView.clipsToBounds = YES;
    _artworkView.layer.cornerRadius = 6;
    _artworkView.backgroundColor = [UIColor colorWithWhite:0.18 alpha:1];
    [self addSubview:_artworkView];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightSemibold];
    _titleLabel.textColor = UIColor.whiteColor;
    _titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    _titleLabel.numberOfLines = 1;
    [self addSubview:_titleLabel];

    _artistLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _artistLabel.font = [UIFont systemFontOfSize:8.5 weight:UIFontWeightMedium];
    _artistLabel.textColor = [UIColor colorWithWhite:1 alpha:0.62];
    _artistLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    _artistLabel.numberOfLines = 1;
    [self addSubview:_artistLabel];

    _waveView = [[UIView alloc] initWithFrame:CGRectZero];
    _waveView.userInteractionEnabled = NO;
    [self addSubview:_waveView];

    NSMutableArray<CALayer *> *bars = [NSMutableArray array];
    for (NSUInteger index = 0; index < 3; index++) {
        CALayer *bar = [CALayer layer];
        bar.backgroundColor = [UIColor colorWithRed:0.28 green:0.88 blue:0.52 alpha:1].CGColor;
        bar.cornerRadius = 1;
        [_waveView.layer addSublayer:bar];
        [bars addObject:bar];
    }
    _waveBars = bars;
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat h = self.bounds.size.height;
    CGFloat art = MIN(24, h - 10);
    BOOL rtl = self.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
    self.artworkView.frame = CGRectMake(rtl ? self.bounds.size.width - 7 - art : 7, (h - art) / 2, art, art);
    CGFloat waveWidth = 13;
    self.waveView.frame = CGRectMake(rtl ? 9 : self.bounds.size.width - waveWidth - 9, 0, waveWidth, h);
    CGFloat textX = rtl ? CGRectGetMaxX(self.waveView.frame) + 5 : CGRectGetMaxX(self.artworkView.frame) + 7;
    CGFloat textWidth = rtl ? CGRectGetMinX(self.artworkView.frame) - textX - 5
                            : CGRectGetMinX(self.waveView.frame) - textX - 5;
    self.titleLabel.frame = CGRectMake(textX, 7, MAX(12, textWidth), 12);
    self.artistLabel.frame = CGRectMake(textX, 20, MAX(12, textWidth), 10);
    self.titleLabel.textAlignment = rtl ? NSTextAlignmentRight : NSTextAlignmentLeft;
    self.artistLabel.textAlignment = rtl ? NSTextAlignmentRight : NSTextAlignmentLeft;
    CGFloat heights[] = {7, 13, 9};
    for (NSUInteger i = 0; i < self.waveBars.count; i++) {
        CGFloat barHeight = heights[i];
        self.waveBars[i].frame = CGRectMake(1 + i * 4, (h - barHeight) / 2, 2.2, barHeight);
    }
}

- (void)setWavePlaying:(BOOL)playing {
    BOOL animate = playing && !UIAccessibilityIsReduceMotionEnabled()
        && !NSProcessInfo.processInfo.isLowPowerModeEnabled;
    for (NSUInteger i = 0; i < self.waveBars.count; i++) {
        CALayer *bar = self.waveBars[i];
        [bar removeAnimationForKey:@"sg.wave"];
        if (!animate) {
            bar.transform = CATransform3DIdentity;
            bar.opacity = playing ? 0.9 : 0.42;
            continue;
        }
        CAKeyframeAnimation *animation = [CAKeyframeAnimation animationWithKeyPath:@"transform.scale.y"];
        animation.values = @[@0.38, @1.0, @0.52, @0.88, @0.38];
        animation.duration = 0.72 + i * 0.11;
        animation.beginTime = CACurrentMediaTime() + i * 0.13;
        animation.repeatCount = HUGE_VALF;
        animation.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        [bar addAnimation:animation forKey:@"sg.wave"];
        bar.opacity = 1;
    }
}

- (void)prepareForRemoval {
    [self.artworkTask cancel];
    self.artworkTask = nil;
    self.artworkURL = nil;
    [self setWavePlaying:NO];
    for (CALayer *bar in self.waveBars) [bar removeAllAnimations];
    self.artworkView.image = nil;
}

- (void)applyState:(SPTPlayerState *)state {
    SPTPlayerTrack *track = state.track;
    NSString *uri = SGURIString(track.URI);
    self.trackURI = uri;
    self.titleLabel.text = track.trackTitle.length ? track.trackTitle : SGL(@"Now Playing");
    self.artistLabel.text = track.artistName.length ? track.artistName : SGL(@"Spotify");
    NSDictionary<NSString *, NSString *> *metadata = [track respondsToSelector:@selector(metadata)] ? track.metadata : nil;
    NSString *imageValue = nil;
    for (NSString *key in @[@"image_xlarge_url", @"image_large_url", @"image_url", @"image_small_url"]) {
        id candidate = metadata[key];
        if (![candidate isKindOfClass:NSString.class] || ![candidate length]) continue;
        imageValue = candidate;
        break;
    }
    NSString *imageURL = nil;
    if ([imageValue hasPrefix:@"https://"]) imageURL = imageValue;
    else if ([imageValue hasPrefix:@"spotify:image:"]) {
        imageURL = [@"https://i.scdn.co/image/" stringByAppendingString:[imageValue substringFromIndex:@"spotify:image:".length]];
    }
    if (![imageURL isEqualToString:self.artworkURL]) {
        [self.artworkTask cancel];
        self.artworkTask = nil;
        self.artworkURL = imageURL;
        self.artworkView.image = nil;
        if (imageURL.length) {
            __weak typeof(self) weakSelf = self;
            NSURL *url = [NSURL URLWithString:imageURL];
            if (url) {
                NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url
                    cachePolicy:NSURLRequestReturnCacheDataElseLoad timeoutInterval:12.0];
                self.artworkTask = [NSURLSession.sharedSession dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
                    // Spotify artwork is optional UI. Reject failed, non-image, or unexpectedly large
                    // responses before decoding so a bad CDN response cannot spike player memory.
                    NSHTTPURLResponse *http = [response isKindOfClass:NSHTTPURLResponse.class] ? (NSHTTPURLResponse *)response : nil;
                    NSString *mime = response.MIMEType.lowercaseString;
                    const NSUInteger maximumArtworkBytes = 12 * 1024 * 1024;
                    if (error || http.statusCode < 200 || http.statusCode >= 300
                        || ![mime hasPrefix:@"image/"] || !data.length || data.length > maximumArtworkBytes
                        || (response.expectedContentLength > 0 && (NSUInteger)response.expectedContentLength > maximumArtworkBytes)) return;
                    UIImage *image = [UIImage imageWithData:data];
                    image = image.imageByPreparingForDisplay ?: image;
                    if (!image) return;
                    dispatch_async(dispatch_get_main_queue(), ^{
                        __strong typeof(weakSelf) self = weakSelf;
                        // Artwork can be shared by consecutive tracks; URL identity, not track URI,
                        // determines whether this in-flight image is still the requested one.
                        if (!self || ![self.artworkURL isEqualToString:imageURL]) return;
                        self.artworkView.image = image;
                    });
                }];
                [self.artworkTask resume];
            }
        }
    }
    if (!self.artworkView.image) {
        if (@available(iOS 13.0, *)) self.artworkView.image = [UIImage systemImageNamed:@"music.note"];
    }
    [self setWavePlaying:state.isPlaying && !state.isPaused];
}

@end

@interface SGDynamicIslandObserver : NSObject <SGPlayerStateObserver>
@end

@implementation SGDynamicIslandObserver
- (void)playerStateDidChange:(SPTPlayerState *)state {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIView *plane = sg_dynamicIslandPlane;
        if (plane) SGDynamicIslandUpdate(plane);
    });
}
@end

static SGDynamicIslandObserver *sg_dynamicIslandObserver;

static SGDynamicIslandView *islandInWindow(UIWindow *window) {
    return objc_getAssociatedObject(window, &kDynamicIslandViewKey);
}

static void hideIsland(UIView *playerPlane) {
    UIWindow *window = playerPlane.window ?: sg_dynamicIslandWindow;
    SGDynamicIslandView *island = window ? islandInWindow(window) : nil;
    [island prepareForRemoval];
    [island removeFromSuperview];
    if (window) objc_setAssociatedObject(window, &kDynamicIslandViewKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (sg_dynamicIslandWindow == window) sg_dynamicIslandWindow = nil;
}

void SGDynamicIslandRemove(UIView *playerPlane) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ SGDynamicIslandRemove(playerPlane); });
        return;
    }
    hideIsland(playerPlane);
    if (sg_dynamicIslandPlane == playerPlane) sg_dynamicIslandPlane = nil;
}

void SGDynamicIslandUpdate(UIView *playerPlane) {
    if (!playerPlane) return;
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ SGDynamicIslandUpdate(playerPlane); });
        return;
    }

    static dispatch_once_t once;
    dispatch_once(&once, ^{
        sg_dynamicIslandObserver = [SGDynamicIslandObserver new];
        SGAddPlayerStateObserver(sg_dynamicIslandObserver);
        SGObservePrefs(^{
            UIView *plane = sg_dynamicIslandPlane;
            if (plane) SGDynamicIslandUpdate(plane);
        });
    });

    sg_dynamicIslandPlane = playerPlane;
    UIWindow *window = playerPlane.window;
    if (sg_dynamicIslandWindow && sg_dynamicIslandWindow != window) {
        UIWindow *oldWindow = sg_dynamicIslandWindow;
        SGDynamicIslandView *oldIsland = islandInWindow(oldWindow);
        [oldIsland prepareForRemoval];
        [oldIsland removeFromSuperview];
        objc_setAssociatedObject(oldWindow, &kDynamicIslandViewKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    sg_dynamicIslandWindow = window;
    SPTPlayerState *state = SGPlayerState();

    // Native Dynamic Island devices already have the real system feature. This app-only visual is
    // for iPhones without the native feature; never spoof SpringBoard or replace system aperture components.
    if (!window || UIDevice.currentDevice.userInterfaceIdiom != UIUserInterfaceIdiomPhone
        || !SGFlag(SGKeyDynamicIsland, NO) || SGDeviceHasDynamicIsland()
        || !state.track || !SGURIString(state.track.URI)
        || window.bounds.size.width > window.bounds.size.height) {
        hideIsland(playerPlane);
        return;
    }

    SGDynamicIslandView *island = islandInWindow(window);
    if (!island) {
        island = [[SGDynamicIslandView alloc] initWithFrame:CGRectZero];
        objc_setAssociatedObject(window, &kDynamicIslandViewKey, island, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [window addSubview:island];
    }

    // Center the capsule inside the physical notch/status cutout. The safe-area value varies by
    // model and orientation; no hard-coded XR-only offsets or SpringBoard frame replacements.
    BOOL hasNotch = SGDeviceHasNotch();
    CGFloat width = MIN(hasNotch ? 184 : 152, window.bounds.size.width - 40);
    CGFloat height = hasNotch ? 38 : 28;
    CGFloat safeTop = window.safeAreaInsets.top;
    CGFloat top = hasNotch ? MAX(5, (safeTop - height) / 2) : 4;
    island.frame = CGRectMake((window.bounds.size.width - width) / 2, top, width, height);
    [island applyState:state];
    if (island.superview != window) [window addSubview:island];
}

NSArray<SGModRow *> *SGDynamicIslandSettingsRows(void) {
    SGModRow *row = SGOptionRow(SGL(@"Fake Dynamic Island"),
        SGL(@"Show a compact now-playing capsule on iPhones without native Dynamic Island"), SGKeyDynamicIsland);
    row.searchTerms = @[@"Dynamic Island", @"Notch", @"Now Playing capsule"];
    return @[SGWithSymbol(row, @"capsule")];
}
