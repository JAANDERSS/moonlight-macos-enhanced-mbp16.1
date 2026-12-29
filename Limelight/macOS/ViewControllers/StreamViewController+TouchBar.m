//
//  StreamViewController+TouchBar.m
//  Moonlight for macOS
//
//  Touch Bar controls for a running stream: live statistics, mouse mode, statistics overlay,
//  bitrate, and a "More" popover that keeps reconnecting and leaving one tap away from a slip.
//

#import "StreamViewController_Internal.h"

static NSTouchBarItemIdentifier const MLTouchBarStats = @"std.skyhua.moonlight.touchbar.stats";
static NSTouchBarItemIdentifier const MLTouchBarMouse = @"std.skyhua.moonlight.touchbar.mouse";
static NSTouchBarItemIdentifier const MLTouchBarOverlay = @"std.skyhua.moonlight.touchbar.overlay";
static NSTouchBarItemIdentifier const MLTouchBarBitrate = @"std.skyhua.moonlight.touchbar.bitrate";
static NSTouchBarItemIdentifier const MLTouchBarBitrateSlider = @"std.skyhua.moonlight.touchbar.bitrate.slider";
static NSTouchBarItemIdentifier const MLTouchBarMore = @"std.skyhua.moonlight.touchbar.more";
static NSTouchBarItemIdentifier const MLTouchBarReconnect = @"std.skyhua.moonlight.touchbar.reconnect";
static NSTouchBarItemIdentifier const MLTouchBarExit = @"std.skyhua.moonlight.touchbar.exit";

// A label that refreshes itself once a second, only while it is on the Touch Bar.
@interface MLTouchBarStatsLabel : NSTextField
@property (nonatomic, copy) NSString *(^textProvider)(void);
@property (nonatomic, strong) NSTimer *refreshTimer;
@end

@implementation MLTouchBarStatsLabel

- (void)refresh {
    self.stringValue = (self.textProvider ? self.textProvider() : nil) ?: @"";
}

- (void)viewDidMoveToWindow {
    [super viewDidMoveToWindow];
    [self.refreshTimer invalidate];
    self.refreshTimer = nil;
    if (self.window == nil) {
        return;
    }
    [self refresh];
    __weak typeof(self) weakSelf = self;
    self.refreshTimer = [NSTimer timerWithTimeInterval:1.0 repeats:YES block:^(NSTimer *timer) {
        if (weakSelf == nil) {
            [timer invalidate];
            return;
        }
        [weakSelf refresh];
    }];
    self.refreshTimer.tolerance = 0.2;
    [[NSRunLoop mainRunLoop] addTimer:self.refreshTimer forMode:NSRunLoopCommonModes];
}

@end

@interface StreamViewController (TouchBar) <NSTouchBarDelegate>
@end

@implementation StreamViewController (TouchBar)

- (NSTouchBar *)makeTouchBar {
    return [self touchBarWithItems:@[
        MLTouchBarStats, MLTouchBarMouse, MLTouchBarOverlay, MLTouchBarBitrate, MLTouchBarMore,
    ]];
}

- (NSTouchBar *)touchBarWithItems:(NSArray<NSTouchBarItemIdentifier> *)identifiers {
    NSTouchBar *bar = [[NSTouchBar alloc] init];
    bar.delegate = self;
    bar.defaultItemIdentifiers = identifiers;
    return bar;
}

- (NSString *)touchBarStatsText {
    Connection *connection = self.streamMan.connection;
    VideoDecoderRenderer *renderer = connection.renderer;
    if (renderer == nil) {
        return @"–";
    }
    VideoStats stats = renderer.videoStats;
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    [parts addObject:[NSString stringWithFormat:@"%.0f FPS", stats.renderedFps]];
    uint32_t rtt = 0;
    uint32_t rttVariance = 0;
    if ([connection getEstimatedRtt:&rtt variance:&rttVariance]) {
        [parts addObject:[NSString stringWithFormat:@"%u ms", rtt]];
    }
    return [parts componentsJoinedByString:@" · "];
}

- (NSTouchBarItem *)touchBarButton:(NSTouchBarItemIdentifier)identifier
                            symbol:(NSString *)symbol
                             label:(NSString *)label
                            action:(SEL)action {
    NSImage *image = [NSImage imageWithSystemSymbolName:symbol accessibilityDescription:label];
    NSButton *button = image != nil ? [NSButton buttonWithImage:image target:self action:action]
                                    : [NSButton buttonWithTitle:label target:self action:action];
    NSCustomTouchBarItem *item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
    item.view = button;
    item.customizationLabel = label;
    return item;
}

- (NSTouchBarItem *)touchBarPopover:(NSTouchBarItemIdentifier)identifier
                             symbol:(NSString *)symbol
                              label:(NSString *)label
                              items:(NSArray<NSTouchBarItemIdentifier> *)items {
    NSPopoverTouchBarItem *item = [[NSPopoverTouchBarItem alloc] initWithIdentifier:identifier];
    NSImage *image = [NSImage imageWithSystemSymbolName:symbol accessibilityDescription:label];
    if (image != nil) {
        item.collapsedRepresentationImage = image;
    } else {
        item.collapsedRepresentationLabel = label;
    }
    item.customizationLabel = label;
    item.popoverTouchBar = [self touchBarWithItems:items];
    return item;
}

- (NSTouchBarItem *)touchBar:(NSTouchBar *)touchBar makeItemForIdentifier:(NSTouchBarItemIdentifier)identifier {
    if ([identifier isEqualToString:MLTouchBarStats]) {
        MLTouchBarStatsLabel *label = [MLTouchBarStatsLabel labelWithString:@""];
        label.font = [NSFont monospacedDigitSystemFontOfSize:13 weight:NSFontWeightMedium];
        __weak typeof(self) weakSelf = self;
        label.textProvider = ^NSString *{ return [weakSelf touchBarStatsText]; };
        NSCustomTouchBarItem *item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        item.view = label;
        return item;
    }
    if ([identifier isEqualToString:MLTouchBarMouse]) {
        return [self touchBarButton:identifier symbol:@"cursorarrow.motionlines"
                              label:MLString(@"Mouse Mode", nil) action:@selector(toggleMouseModeFromMenu:)];
    }
    if ([identifier isEqualToString:MLTouchBarOverlay]) {
        return [self touchBarButton:identifier symbol:@"chart.bar.xaxis"
                              label:MLString(@"Toggle Statistics", nil) action:@selector(touchBarToggleOverlay:)];
    }
    if ([identifier isEqualToString:MLTouchBarBitrate]) {
        return [self touchBarPopover:identifier symbol:@"speedometer"
                               label:MLString(@"Bitrate", nil) items:@[MLTouchBarBitrateSlider]];
    }
    if ([identifier isEqualToString:MLTouchBarBitrateSlider]) {
        return [self touchBarBitrateSliderItem:identifier];
    }
    if ([identifier isEqualToString:MLTouchBarMore]) {
        return [self touchBarPopover:identifier symbol:@"ellipsis.circle"
                               label:MLString(@"More", nil) items:@[MLTouchBarReconnect, MLTouchBarExit]];
    }
    if ([identifier isEqualToString:MLTouchBarReconnect]) {
        return [self touchBarButton:identifier symbol:@"arrow.clockwise"
                              label:MLString(@"Reconnect", nil) action:@selector(reconnectFromMenu:)];
    }
    if ([identifier isEqualToString:MLTouchBarExit]) {
        return [self touchBarButton:identifier symbol:@"xmark.circle"
                              label:MLString(@"Exit Stream", nil) action:@selector(performCloseStreamWindow:)];
    }
    return nil;
}

- (void)touchBarToggleOverlay:(id)sender {
    [self toggleOverlay];
}

#pragma mark - Bitrate

- (NSTouchBarItem *)touchBarBitrateSliderItem:(NSTouchBarItemIdentifier)identifier {
    NSArray<NSNumber *> *steps = [StreamViewController streamBitrateSteps];
    NSDictionary *prefs = [SettingsClass getSettingsFor:self.app.host.uuid];
    NSInteger kbps = [prefs[@"autoAdjustBitrate"] boolValue] ? 0 : [prefs[@"customBitrate"] integerValue];
    if (kbps <= 0) {
        kbps = [self automaticBitrateKbpsForRunningStream];
    }
    NSUInteger index = [steps indexOfObjectPassingTest:^BOOL(NSNumber *step, NSUInteger i, BOOL *stop) {
        return step.doubleValue * 1000.0 >= kbps;
    }];

    NSSliderTouchBarItem *item = [[NSSliderTouchBarItem alloc] initWithIdentifier:identifier];
    item.slider.minValue = 0;
    item.slider.maxValue = steps.count - 1;
    item.slider.doubleValue = index == NSNotFound ? steps.count - 1 : index;
    item.label = [self touchBarBitrateLabel:item.slider.doubleValue];
    item.target = self;
    item.action = @selector(touchBarBitrateChanged:);
    return item;
}

- (NSString *)touchBarBitrateLabel:(double)position {
    NSArray<NSNumber *> *steps = [StreamViewController streamBitrateSteps];
    NSInteger index = MAX(0, MIN((NSInteger)round(position), (NSInteger)steps.count - 1));
    return [NSString stringWithFormat:@"%g Mbps", steps[index].doubleValue];
}

// The menu's handler saves the value and sends it once the finger has settled. A host that cannot
// change the bitrate of a running stream gets it at the next connection.
- (void)touchBarBitrateChanged:(NSSliderTouchBarItem *)item {
    item.label = [self touchBarBitrateLabel:item.slider.doubleValue];
    [self handleBitrateSliderChanged:item.slider];
}

@end
