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
// 3. Black image exports. GR2Analyst saves images by copying the screen with
//    BitBlt; Wine can't read the Metal-drawn radar and fails the copy. The
//    add-on fills a failed copy with a macOS capture of GR2Analyst's window.
//
// Set GR2_SRGB=0, GR2_VSYNC=0 or GR2_EXPORT_FIX=0 to turn a part off;
// GR2_DISPLAY_LOG=file logs.
// Build: clang -arch x86_64 -mmacosx-version-min=11.0 -dynamiclib -fobjc-arc -O2 \
//          -framework AppKit -framework QuartzCore -o gr2display.dylib gr2display.m
#import <AppKit/AppKit.h>
#import <QuartzCore/CAMetalLayer.h>
#import <objc/runtime.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <dlfcn.h>
#include <mach-o/dyld.h>
#include <mach-o/loader.h>
#include <sys/mman.h>
#import <CoreGraphics/CoreGraphics.h>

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

// ---------------------------------------------------------------------------
// 3. Image export. GR2Analyst saves images by BitBlt-ing its window (or the
//    radar panel) into a bitmap. The radar is drawn with Metal (DXMT), which
//    Wine's GDI can't read, so Wine fails the copy and the saved image is
//    black. When a large copy fails, capture GR2Analyst's own window from
//    macOS at the same spot and write those pixels into the destination.

typedef struct { int32_t x, y; } W_POINT;
typedef struct {
    uint32_t biSize; int32_t biWidth, biHeight; uint16_t biPlanes, biBitCount;
    uint32_t biCompression, biSizeImage; int32_t biXPelsPerMeter, biYPelsPerMeter;
    uint32_t biClrUsed, biClrImportant;
} W_BITMAPINFOHEADER;

typedef int (*bitblt_fn)(void *, int, int, int, int, void *, int, int, unsigned, unsigned, unsigned);
typedef int (*getdcpoint_fn)(void *, unsigned, W_POINT *);
typedef int (*getdevcaps_fn)(void *, int);
typedef int (*setdibits_fn)(void *, int, int, unsigned, unsigned, int, int, unsigned, unsigned,
                            const void *, const void *, unsigned, unsigned, unsigned, int, void *);
static bitblt_fn o_bitblt;
static getdcpoint_fn p_getdcpoint;
static getdevcaps_fn p_getdevcaps;
static setdibits_fn p_setdibits;

static void *image_sym(const char *suffix, const char *sym)
{
    for (uint32_t i = 0; i < _dyld_image_count(); i++) {
        const char *name = _dyld_get_image_name(i);
        size_t ln = strlen(name), ls = strlen(suffix);
        if (ln < ls || strcmp(name + ln - ls, suffix)) continue;
        void *h = dlopen(name, RTLD_NOLOAD | RTLD_LAZY);
        return h ? dlsym(h, sym) : NULL;
    }
    return NULL;
}

// Point the system-call table entry for `target` in win32u.so at `repl`.
static int patch_table_slot(const char *suffix, void *target, void *repl)
{
    int n = 0;
    for (uint32_t i = 0; i < _dyld_image_count(); i++) {
        const char *name = _dyld_get_image_name(i);
        size_t ln = strlen(name), ls = strlen(suffix);
        if (ln < ls || strcmp(name + ln - ls, suffix)) continue;
        const struct mach_header_64 *mh = (const void *)_dyld_get_image_header(i);
        intptr_t slide = _dyld_get_image_vmaddr_slide(i);
        const struct load_command *lc = (const void *)(mh + 1);
        for (uint32_t c = 0; c < mh->ncmds; c++, lc = (const void *)((const char *)lc + lc->cmdsize)) {
            if (lc->cmd != LC_SEGMENT_64) continue;
            const struct segment_command_64 *seg = (const void *)lc;
            if (strncmp(seg->segname, "__DATA", 6)) continue;
            void **p = (void **)(slide + seg->vmaddr), **end = (void **)(slide + seg->vmaddr + seg->vmsize);
            for (; p < end; p++) {
                if (*p != target) continue;
                uintptr_t page = (uintptr_t)p & ~(uintptr_t)(getpagesize() - 1);
                if (mprotect((void *)page, getpagesize(), PROT_READ | PROT_WRITE)) continue;
                *p = repl; n++;
            }
        }
    }
    return n;
}

// Capture this process's on-screen window(s) covering `r` (global points).
static CGImageRef capture_own_windows(CGRect r)
{
    CFArrayRef info = CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly | kCGWindowListExcludeDesktopElements, kCGNullWindowID);
    if (!info) return NULL;
    CFMutableArrayRef ids = CFArrayCreateMutable(NULL, 0, NULL);
    pid_t me = getpid();
    for (CFIndex i = 0; i < CFArrayGetCount(info); i++) {
        CFDictionaryRef w = CFArrayGetValueAtIndex(info, i);
        int pid = 0, layer = 1; int64_t wid = 0; CGRect b;
        CFNumberGetValue(CFDictionaryGetValue(w, kCGWindowOwnerPID), kCFNumberIntType, &pid);
        CFNumberGetValue(CFDictionaryGetValue(w, kCGWindowLayer), kCFNumberIntType, &layer);
        CFNumberGetValue(CFDictionaryGetValue(w, kCGWindowNumber), kCFNumberSInt64Type, &wid);
        if (pid != me || layer != 0) continue;
        if (!CGRectMakeWithDictionaryRepresentation(CFDictionaryGetValue(w, kCGWindowBounds), &b)) continue;
        if (!CGRectIntersectsRect(b, r)) continue;
        CFArrayAppendValue(ids, (const void *)(uintptr_t)wid);
    }
    CFRelease(info);
    CGImageRef img = NULL;
    if (CFArrayGetCount(ids)) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        img = CGWindowListCreateImageFromArray(r, ids, kCGWindowImageBestResolution | kCGWindowImageBoundsIgnoreFraming);
#pragma clang diagnostic pop
    }
    CFRelease(ids);
    return img;
}

static int fill_from_screen(void *dst, int x, int y, int w, int h, void *src, int sx, int sy)
{
    W_POINT org = {0, 0};
    if (!p_getdcpoint(src, 2 /* NtGdiGetDCOrg */, &org)) return 0;
    // Windows screen pixels -> macOS points (2 per point in Retina mode).
    // DESKTOPHORZRES is the real width; HORZRES is DPI-scaled and too big.
    double scale = (double)p_getdevcaps(src, 118 /* DESKTOPHORZRES */) / CGDisplayBounds(CGMainDisplayID()).size.width;
    if (scale <= 0) scale = 1;
    CGRect r = CGRectMake((org.x + sx) / scale, (org.y + sy) / scale, w / scale, h / scale);
    CGImageRef img = capture_own_windows(r);
    if (!img) { L(@"export: macOS returned no image"); return 0; }

    size_t stride = (size_t)w * 4;
    void *bits = calloc(h, stride);
    CGColorSpaceRef cs = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef ctx = CGBitmapContextCreate(bits, w, h, 8, stride, cs,
                                             kCGImageAlphaNoneSkipFirst | kCGBitmapByteOrder32Little);
    int lines = 0;
    if (ctx) {
        CGContextSetInterpolationQuality(ctx, kCGInterpolationHigh);
        CGContextDrawImage(ctx, CGRectMake(0, 0, w, h), img);
        CGContextRelease(ctx);
        W_BITMAPINFOHEADER bi = { sizeof(bi), w, -h, 1, 32, 0 /* BI_RGB */, (uint32_t)(stride * h), 0, 0, 0, 0 };
        lines = p_setdibits(dst, x, y, w, h, 0, 0, 0, h, bits, &bi, 0 /* DIB_RGB_COLORS */,
                            (unsigned)(stride * h), sizeof(bi), 0, NULL);
    }
    L([NSString stringWithFormat:@"export: filled %dx%d from macOS (%zux%zu) -> %d lines", w, h, CGImageGetWidth(img), CGImageGetHeight(img), lines]);
    CGColorSpaceRelease(cs);
    CGImageRelease(img);
    free(bits);
    return lines == h;
}

static int h_bitblt(void *d, int x, int y, int w, int h, void *s, int sx, int sy, unsigned rop, unsigned bk, unsigned fl)
{
    int r = o_bitblt(d, x, y, w, h, s, sx, sy, rop, bk, fl);
    if (!r && s && s != d && w >= 64 && h >= 64 && (rop & 0x00ffffff) == 0x00cc0020 /* SRCCOPY */) {
        @autoreleasepool { r = fill_from_screen(d, x, y, w, h, s, sx, sy); }
    }
    return r;
}

static void install_export_fix(void)
{
    void *t = image_sym("/win32u.so", "NtGdiBitBlt");
    p_getdcpoint = image_sym("/win32u.so", "NtGdiGetDCPoint");
    p_getdevcaps = image_sym("/win32u.so", "NtGdiGetDeviceCaps");
    p_setdibits = image_sym("/win32u.so", "NtGdiSetDIBitsToDeviceInternal");
    if (!t || !p_getdcpoint || !p_getdevcaps || !p_setdibits) { L(@"export fix: win32u functions not found"); return; }
    o_bitblt = t;
    L([NSString stringWithFormat:@"export fix: %d slot(s)", patch_table_slot("/win32u.so", t, (void *)h_bitblt)]);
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
    if (enabled("GR2_EXPORT_FIX"))
        install_export_fix();
    L(@"gr2display loaded");
}
