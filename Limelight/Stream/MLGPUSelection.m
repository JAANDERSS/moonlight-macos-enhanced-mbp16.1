//
//  MLGPUSelection.m
//  Moonlight for macOS
//

#import "MLGPUSelection.h"
#import <CoreGraphics/CoreGraphics.h>
#import "Logger.h"

NSString * const MLRenderGPUPreferenceDefaultsKey = @"MLRenderGPUPreference";
NSString * const MLImmediateDecodeDefaultsKey = @"MLImmediateDecode";

BOOL MLMetalIsAvailable(void)
{
    static BOOL available = NO;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        available = MTLCopyAllDevices().count > 0;
    });
    return available;
}

id<MTLDevice> MLPreferredRenderDevice(void)
{
    MLRenderGPUPreference preference =
        (MLRenderGPUPreference)[[NSUserDefaults standardUserDefaults] integerForKey:MLRenderGPUPreferenceDefaultsKey];
    NSArray<id<MTLDevice>> *devices = MTLCopyAllDevices();
    id<MTLDevice> chosen = nil;

    if (devices.count > 1 && preference != MLRenderGPUPreferenceAuto) {
        const BOOL wantsIntegrated = preference == MLRenderGPUPreferenceIntegrated;
        for (id<MTLDevice> device in devices) {
            // An external GPU can be unplugged during a stream: only Auto may land on one.
            if (!device.isRemovable && device.isLowPower == wantsIntegrated) {
                chosen = device;
                break;
            }
        }
    }
    if (chosen == nil) {
        chosen = CGDirectDisplayCopyCurrentMetalDevice(CGMainDisplayID());
    }
    if (chosen == nil) {
        chosen = MTLCreateSystemDefaultDevice();
    }
    Log(LOG_I, @"[video] Render GPU: %@ (preference=%ld, GPUs=%lu)",
        chosen.name ?: @"none", (long)preference, (unsigned long)devices.count);
    return chosen;
}

BOOL MLImmediateDecodeEnabled(void)
{
    id value = [[NSUserDefaults standardUserDefaults] objectForKey:MLImmediateDecodeDefaultsKey];
    return value == nil || [value boolValue];
}
