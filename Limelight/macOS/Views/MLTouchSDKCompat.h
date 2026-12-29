//
//  MLTouchSDKCompat.h
//  Moonlight for macOS
//
//  The macOS 27 touch declarations this app uses, for building with an older SDK (Xcode 26 is the last Xcode
//  for Intel Macs). Declarations only: every use is behind an availability check for macOS 27.
//

#import <AppKit/AppKit.h>

#if __MAC_OS_X_VERSION_MAX_ALLOWED < 270000

typedef NS_OPTIONS(NSUInteger, NSScreenTouchCapabilities) {
    NSScreenTouchCapabilitiesMultiTouch = 1 << 0,
};

@interface NSScreen (MLTouchSDKCompat)
@property (readonly) NSScreenTouchCapabilities touchCapabilities API_AVAILABLE(macos(27.0));
@end

#endif
