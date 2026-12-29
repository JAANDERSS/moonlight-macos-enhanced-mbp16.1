// When a stream skips the display-link wait before decoding (MLDirectSubmitPolicy.h).
#include "MLDirectSubmitPolicy.h"
#include <stdio.h>

// BASE() sets the defaults and each case overrides one of them on purpose.
#if defined(__clang__)
#pragma clang diagnostic ignored "-Winitializer-overrides"
#else
#pragma GCC diagnostic ignored "-Woverride-init"
#endif

static int failures;
static void expect(const char *name, bool want, MLDirectSubmitInputs in) {
    if (MLShouldSubmitDirectly(in) != want) {
        printf("FAIL: %s\n", name);
        failures++;
    }
}

#define BASE(mode) .rendererMode = (mode), .immediateDecode = true, .bufferLevel = 1, .frameQueueTarget = -1

int main(void) {
    const int modes[] = {MLDirectSubmitRendererAuto, MLDirectSubmitRendererMetal};
    for (int i = 0; i < 2; i++) {
        const int m = modes[i];
        expect("default settings", true, (MLDirectSubmitInputs){BASE(m)});
        expect("queue target 0", true, (MLDirectSubmitInputs){BASE(m), .frameQueueTarget = 0});
        expect("switched off", false, (MLDirectSubmitInputs){BASE(m), .immediateDecode = false});
        expect("vsync", false, (MLDirectSubmitInputs){BASE(m), .vsync = true});
        expect("compatibility timing", false, (MLDirectSubmitInputs){BASE(m), .compatibilityMode = true});
        expect("SDR workaround", false, (MLDirectSubmitInputs){BASE(m), .sdrWorkaround = true});
        expect("high buffer", false, (MLDirectSubmitInputs){BASE(m), .bufferLevel = 2});
        expect("queue target 1", false, (MLDirectSubmitInputs){BASE(m), .frameQueueTarget = 1});
    }
    // Metal-only options must not slow the automatic (Native) path down.
    expect("Metal interpolation", false, (MLDirectSubmitInputs){BASE(MLDirectSubmitRendererMetal), .frameInterpolation = true});
    expect("Auto interpolation", true, (MLDirectSubmitInputs){BASE(MLDirectSubmitRendererAuto), .frameInterpolation = true});
    expect("Metal display sync", false, (MLDirectSubmitInputs){BASE(MLDirectSubmitRendererMetal), .displaySyncMode = 1});
    // Native always submitted directly, Compatibility never did.
    expect("Native", true, (MLDirectSubmitInputs){.rendererMode = MLDirectSubmitRendererNative, .vsync = true, .bufferLevel = 2});
    expect("Compatibility", false, (MLDirectSubmitInputs){BASE(MLDirectSubmitRendererCompatibility)});
    if (failures == 0) printf("direct submission policy: all checks passed\n");
    return failures != 0;
}
