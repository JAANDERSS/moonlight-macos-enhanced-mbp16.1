//
//  MLDirectSubmitPolicy.h
//  Moonlight for macOS
//
//  Whether frames go to the decoder as soon as they are complete (direct submission) or wait for the
//  next display-link tick (pull). Waiting costs up to one refresh interval of latency; it only pays off
//  when the user asked for buffering, V-Sync or interpolation. Plain C, tested by tests/direct-submit.
//

#ifndef MLDirectSubmitPolicy_h
#define MLDirectSubmitPolicy_h

#include <stdbool.h>

enum {
    MLDirectSubmitRendererAuto = 0,
    MLDirectSubmitRendererMetal = 1,
    MLDirectSubmitRendererNative = 2,
    MLDirectSubmitRendererCompatibility = 3,
};

typedef struct {
    int rendererMode;         // the values above, as in StreamConfiguration.videoRendererMode
    bool immediateDecode;     // the "Decode Frames Immediately" switch
    bool vsync;
    int displaySyncMode;      // 0 auto, 1 on, 2 off (Metal renderer only)
    bool compatibilityMode;
    bool sdrWorkaround;
    bool frameInterpolation;  // Metal renderer only; it is paced by the display link
    int bufferLevel;          // 0 low, 1 standard, 2 high
    int frameQueueTarget;     // -1 auto, otherwise the frames the user wants queued
} MLDirectSubmitInputs;

static inline bool MLShouldSubmitDirectly(MLDirectSubmitInputs in) {
    // The Native renderer has always worked this way, whatever the timing options say.
    if (in.rendererMode == MLDirectSubmitRendererNative) return true;
    if (!in.immediateDecode || in.rendererMode == MLDirectSubmitRendererCompatibility) return false;
    if (in.vsync || in.compatibilityMode || in.sdrWorkaround) return false;
    if (in.bufferLevel >= 2 || in.frameQueueTarget > 0) return false;
    if (in.rendererMode == MLDirectSubmitRendererMetal &&
        (in.frameInterpolation || in.displaySyncMode == 1)) return false;
    return true;
}

#endif
