//
//  MLGPUSelection.h
//  Moonlight for macOS
//
//  Which GPU the Metal renderer uses on a Mac with more than one (Intel MacBook Pro 15"/16").
//

#import <Foundation/Foundation.h>
#import <Metal/Metal.h>

typedef NS_ENUM(NSInteger, MLRenderGPUPreference) {
    // The GPU that drives the display: the finished frame is not copied to another GPU.
    MLRenderGPUPreferenceAuto = 0,
    // The integrated GPU: less heat, longer battery life.
    MLRenderGPUPreferenceIntegrated = 1,
    // The discrete GPU. macOS moves the display over to it as well.
    MLRenderGPUPreferenceDiscrete = 2,
};

// User defaults, for the whole Mac and not per host: they describe this machine.
extern NSString * const MLRenderGPUPreferenceDefaultsKey;
extern NSString * const MLImmediateDecodeDefaultsKey;

// Does this Mac have a Metal GPU at all? Does not wake the discrete GPU.
BOOL MLMetalIsAvailable(void);
// Reads the preference and the display state on every call. A renderer asks once and keeps the answer.
id<MTLDevice> MLPreferredRenderDevice(void);
// On unless the user switched it off.
BOOL MLImmediateDecodeEnabled(void);
