#import "Snow.h"
#import "Shared/DeviceProfile/DeviceProfile.h"
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import <QuartzCore/QuartzCore.h>

static char kSnowOverlayKey, kSnowIntensityKey;
static __weak UIView *sg_snowPlane;

static void refreshSnow(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIView *plane = sg_snowPlane;
        if (plane) SGSnowUpdate(plane);
    });
}

@interface SGSnowView : UIView
@end

@implementation SGSnowView
+ (Class)layerClass { return CAEmitterLayer.class; }
@end

// A compact six-arm crystal. Small source artwork keeps flakes crisp without expensive
// per-particle drawing or oversized stars on compact displays.
static UIImage *crystalImage(void) {
    static UIImage *image;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        UIGraphicsBeginImageContextWithOptions(CGSizeMake(20, 20), NO, 0);
        CGContextRef context = UIGraphicsGetCurrentContext();
        if (context) {
            CGContextSetStrokeColorWithColor(context, UIColor.whiteColor.CGColor);
            CGContextSetLineWidth(context, 1.0);
            CGContextSetLineCap(context, kCGLineCapRound);
            for (NSUInteger arm = 0; arm < 6; arm++) {
                CGFloat angle = (CGFloat)arm * (CGFloat)M_PI / 3.0;
                CGFloat dx = cos(angle), dy = sin(angle);
                CGContextMoveToPoint(context, 10, 10);
                CGContextAddLineToPoint(context, 10 + dx * 8, 10 + dy * 8);
                CGFloat bx = 10 + dx * 5.2, by = 10 + dy * 5.2;
                for (NSInteger side = -1; side <= 1; side += 2) {
                    CGFloat branch = angle + (CGFloat)side * (CGFloat)M_PI / 3.0;
                    CGContextMoveToPoint(context, bx, by);
                    CGContextAddLineToPoint(context, bx + cos(branch) * 2.6, by + sin(branch) * 2.6);
                }
            }
            CGContextStrokePath(context);
        }
        image = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
    });
    return image;
}

// A soft, low-contrast particle creates atmospheric depth behind the sharper crystals.
static UIImage *softFlakeImage(void) {
    static UIImage *image;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        UIGraphicsBeginImageContextWithOptions(CGSizeMake(14, 14), NO, 0);
        CGContextRef context = UIGraphicsGetCurrentContext();
        if (context) {
            CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
            CGFloat components[] = {
                1, 1, 1, 0.78,
                1, 1, 1, 0.28,
                1, 1, 1, 0
            };
            CGFloat locations[] = {0, 0.48, 1};
            CGGradientRef gradient = CGGradientCreateWithColorComponents(space, components, locations, 3);
            if (gradient) {
                CGContextDrawRadialGradient(context, gradient, CGPointMake(7, 7), 0,
                                            CGPointMake(7, 7), 6.5, 0);
                CGGradientRelease(gradient);
            }
            CGColorSpaceRelease(space);
        }
        image = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
    });
    return image;
}

// Hardware-aware quality scaling. The effect remains enabled on older supported devices,
// but emits fewer particles on low-memory phones instead of forcing the same workload
// onto every screen. This is a runtime capability check, not a model-name allowlist.
static CGFloat snowPerformanceScale(void) {
    uint64_t memory = NSProcessInfo.processInfo.physicalMemory;
    CGFloat scale = 1.0;
    if (memory > 0 && memory <= (uint64_t)2 * 1024 * 1024 * 1024) {
        scale = 0.48;
    } else if (memory > 0 && memory <= (uint64_t)3 * 1024 * 1024 * 1024) {
        scale = 0.66;
    } else if (memory > 0 && memory <= (uint64_t)4 * 1024 * 1024 * 1024) {
        scale = 0.82;
    }

    CGSize points = UIScreen.mainScreen.bounds.size;
    CGFloat pixels = MAX(points.width, points.height) * UIScreen.mainScreen.scale;
    // A small display needs less particle work; cap the adjustment so it never disappears.
    if (pixels > 0 && pixels < 1600) scale *= 0.88;
    return MIN(1.0, MAX(0.40, scale));
}

static CAEmitterCell *snowCell(UIImage *image, CGFloat scale, CGFloat speed,
                              CGFloat birthRate, CGFloat lifetime, CGFloat wind,
                              CGFloat screenScale) {
    if (!image.CGImage) return nil;
    CAEmitterCell *cell = [CAEmitterCell emitterCell];
    cell.contents = (__bridge id)image.CGImage;
    cell.birthRate = (float)birthRate;
    cell.lifetime = (float)lifetime;
    cell.lifetimeRange = (float)(lifetime * 0.16);
    cell.velocity = (float)speed;
    cell.velocityRange = (float)(speed * 0.32);
    cell.yAcceleration = 3.0;
    cell.xAcceleration = (float)wind;
    cell.emissionLongitude = (CGFloat)M_PI_2;
    cell.emissionRange = 0.16;
    cell.scale = (float)(scale * SGDeviceLayoutScale() * screenScale);
    cell.scaleRange = (float)(scale * 0.24);
    cell.color = [UIColor colorWithWhite:1.0 alpha:0.82].CGColor;
    cell.alphaRange = 0.18;
    cell.alphaSpeed = -0.012;
    cell.spin = 0.12;
    cell.spinRange = 0.42;
    return cell;
}

static void removeSnow(UIView *plane, UIView *overlay) {
    [overlay removeFromSuperview];
    objc_setAssociatedObject(plane, &kSnowOverlayKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(plane, &kSnowIntensityKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

void SGSnowUpdate(UIView *plane) {
    if (!plane || !NSThread.isMainThread) return;

    static dispatch_once_t observers;
    dispatch_once(&observers, ^{
        SGObservePrefs(^{ refreshSnow(); });
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        [center addObserverForName:UIAccessibilityReduceMotionStatusDidChangeNotification
                            object:nil queue:nil
                        usingBlock:^(__unused NSNotification *note) { refreshSnow(); }];
        [center addObserverForName:NSProcessInfoPowerStateDidChangeNotification
                            object:nil queue:nil
                        usingBlock:^(__unused NSNotification *note) { refreshSnow(); }];
        [center addObserverForName:UIApplicationDidBecomeActiveNotification
                            object:nil queue:NSOperationQueue.mainQueue
                        usingBlock:^(__unused NSNotification *note) { refreshSnow(); }];
        [center addObserverForName:UIApplicationDidEnterBackgroundNotification
                            object:nil queue:NSOperationQueue.mainQueue
                        usingBlock:^(__unused NSNotification *note) { refreshSnow(); }];
        // This notification may be posted off-main; refreshSnow marshals UI work to main.
        [center addObserverForName:UIScreenModeDidChangeNotification
                            object:nil queue:nil
                        usingBlock:^(__unused NSNotification *note) { refreshSnow(); }];
    });

    sg_snowPlane = plane;
    UIView *overlay = objc_getAssociatedObject(plane, &kSnowOverlayKey);
    NSInteger intensity = SGInt(SGKeySnowIntensity, 1);
    intensity = MAX(0, MIN(2, intensity));

    // Accessibility and power settings take priority over visual effects.
    if (!SGFlag(SGKeySnow, NO) || intensity == 0 || UIAccessibilityIsReduceMotionEnabled()
        || NSProcessInfo.processInfo.isLowPowerModeEnabled
        || UIApplication.sharedApplication.applicationState != UIApplicationStateActive) {
        removeSnow(plane, overlay);
        return;
    }

    if (!overlay) {
        overlay = [[SGSnowView alloc] initWithFrame:plane.bounds];
        overlay.userInteractionEnabled = NO;
        overlay.accessibilityElementsHidden = YES;
        overlay.isAccessibilityElement = NO;
        overlay.backgroundColor = UIColor.clearColor;
        overlay.opaque = NO;
        CAEmitterLayer *newEmitter = (CAEmitterLayer *)overlay.layer;
        newEmitter.masksToBounds = YES;
        newEmitter.emitterShape = kCAEmitterLayerLine;
        newEmitter.emitterMode = kCAEmitterLayerSurface;
        newEmitter.renderMode = kCAEmitterLayerUnordered;
        newEmitter.beginTime = CACurrentMediaTime();
        objc_setAssociatedObject(plane, &kSnowOverlayKey, overlay, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    CAEmitterLayer *emitter = (CAEmitterLayer *)overlay.layer;
    NSNumber *previousIntensity = objc_getAssociatedObject(plane, &kSnowIntensityKey);
    if (!previousIntensity || previousIntensity.integerValue != intensity) {
        CGFloat quality = snowPerformanceScale();
        CGFloat screenScale = MIN(1.12, MAX(0.90, UIScreen.mainScreen.scale / 3.0));
        CGFloat density = (intensity == 2 ? 1.65 : 1.0) * quality;
        // Four restrained depth planes: distant glow, tiny flakes, mid-depth crystals,
        // and a few larger foreground flakes. Rich changes density, not particle size.
        NSMutableArray<CAEmitterCell *> *cells = [NSMutableArray arrayWithCapacity:4];
        CAEmitterCell *farGlow = snowCell(softFlakeImage(), 0.24, 19, 0.78 * density, 19, -0.8, screenScale);
        CAEmitterCell *distant = snowCell(crystalImage(), 0.15, 25, 0.56 * density, 17, 0.7, screenScale);
        CAEmitterCell *middle = snowCell(crystalImage(), 0.21, 32, 0.34 * density, 15, -0.5, screenScale);
        CAEmitterCell *foreground = snowCell(crystalImage(), 0.29, 39, 0.16 * density, 13, 0.9, screenScale);
        if (farGlow) [cells addObject:farGlow];
        if (distant) [cells addObject:distant];
        if (middle) [cells addObject:middle];
        if (foreground) [cells addObject:foreground];
        emitter.emitterCells = cells;
        objc_setAssociatedObject(plane, &kSnowIntensityKey, @(intensity), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    overlay.frame = plane.bounds;
    emitter.frame = overlay.bounds;
    emitter.emitterPosition = CGPointMake(CGRectGetMidX(overlay.bounds), -1);
    emitter.emitterSize = CGSizeMake(MAX(1, overlay.bounds.size.width), 1);
    emitter.birthRate = 1.0;

    if (overlay.superview != plane) [plane addSubview:overlay];
    else if (plane.subviews.lastObject != overlay) [plane bringSubviewToFront:overlay];
}

NSArray<SGModRow *> *SGSnowSettingsRows(void) {
    SGModRow *enabled = SGOptionRow(SGL(@"Snowfall on player"),
                                    SGL(@"Subtle animated snow over the full-screen music player"), SGKeySnow);
    enabled.searchTerms = @[@"Snow", @"Winter", @"Player animation"];
    SGModRow *intensity = SGMenuRow(SGL(@"Snowfall intensity"),
        @[SGL(@"Off"), SGL(@"Gentle"), SGL(@"Rich")],
        ^NSString *{
            NSInteger value = SGInt(SGKeySnowIntensity, 1);
            NSArray *names = @[SGL(@"Off"), SGL(@"Gentle"), SGL(@"Rich")];
            return names[(NSUInteger)MAX(0, MIN(2, value))];
        }, ^(NSInteger index) {
            SGSetInt(SGKeySnowIntensity, MAX(0, MIN(2, index)));
        });
    intensity.waitsOn = SGKeySnow;
    intensity.searchTerms = @[@"Snow density", @"Snow speed"];
    return @[SGWithSymbol(enabled, @"snowflake"), SGWithSymbol(intensity, @"wind")];
}
