// gr2display: small add-on loaded by Wine's Mac display driver (winemac.so).
//
// 1. Smooth panning. Wine draws each window from an sRGB image, but the window
//    itself is in the display's color space (e.g. "Color LCD" on XDR screens),
//    so macOS color-converts the whole window on the CPU every frame. At Retina
//    size that is ~4x the pixels and panning stutters, worst in multi-panel
//    views. Putting the window in sRGB lets the window server convert on the GPU.
// 2. No tearing. GR2Analyst presents with vsync off; on macOS that shows tear
//    lines while panning. Forcing CAMetalLayer display sync on removes them.
//
// Set GR2_SRGB=0 or GR2_VSYNC=0 to turn a part off; GR2_DISPLAY_LOG=file logs.
// Build: clang -arch x86_64 -mmacosx-version-min=11.0 -dynamiclib -fobjc-arc -O2 \
//          -framework AppKit -framework QuartzCore -o gr2display.dylib gr2display.m
#import <AppKit/AppKit.h>
#import <QuartzCore/CAMetalLayer.h>
#import <objc/runtime.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static FILE *logf_;
static void L(NSString *s) { if (logf_) { fprintf(logf_, "[%d] %s\n", getpid(), s.UTF8String); fflush(logf_); } }
static int enabled(const char *name) { const char *v = getenv(name); return !(v && !strcmp(v, "0")); }

static IMP orig_order;
static void my_order(NSWindow *self, SEL _cmd, NSWindowOrderingMode m, NSInteger rel)
{
    NSColorSpace *srgb = [NSColorSpace sRGBColorSpace];
    if (![self.colorSpace isEqual:srgb]) {
        L([NSString stringWithFormat:@"%@: color space %@ -> sRGB", NSStringFromClass([self class]), self.colorSpace.localizedName]);
        self.colorSpace = srgb;
    }
    ((void (*)(id, SEL, NSWindowOrderingMode, NSInteger))orig_order)(self, _cmd, m, rel);
}

static IMP orig_sync;
static void my_sync(id self, SEL _cmd, BOOL on)
{
    if (!on) L(@"app asked for vsync off; keeping it on");
    ((void (*)(id, SEL, BOOL))orig_sync)(self, _cmd, YES);
}

__attribute__((constructor)) static void gr2display_init(void)
{
    const char *p = getenv("GR2_DISPLAY_LOG");
    if (p) logf_ = fopen(p, "a");
    if (enabled("GR2_SRGB")) {
        Method m = class_getInstanceMethod([NSWindow class], @selector(orderWindow:relativeTo:));
        if (m) orig_order = method_setImplementation(m, (IMP)my_order);
    }
    if (enabled("GR2_VSYNC")) {
        Method m = class_getInstanceMethod([CAMetalLayer class], @selector(setDisplaySyncEnabled:));
        if (m) orig_sync = method_setImplementation(m, (IMP)my_sync);
    }
    L(@"gr2display loaded");
}
