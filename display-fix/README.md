# Display add-on: smooth panning, no tearing, working image export

`gr2display.dylib` is a small macOS library that Wine's Mac display driver
(`winemac.so`) loads at startup. It fixes three things:

**Choppy panning on Retina screens.** Wine draws each window from an sRGB
image, but the window itself uses the display's color profile ("Color LCD" on
MacBook Pro XDR screens). macOS then color-converts the entire window on the
CPU every frame. At Retina resolution that's four times the pixels, so dragging
the map stutters, badly in 2- and 4-panel views. A profile showed about two
thirds of the drawing time in that conversion. The add-on puts Wine's windows
in sRGB, so the conversion happens on the GPU instead.

**Tear lines while panning.** GR2Analyst asks for frames with vsync off. On
Windows the compositor hides that; on macOS it shows as tearing. The add-on
keeps Metal's display sync on.

**Black saved images.** GR2Analyst saves an image by copying that part of the
screen with `BitBlt` (with `CAPTUREBLT`). The radar is drawn with Metal, which
Wine's GDI can't read, so Wine fails the copy and GR2Analyst saves a black
picture. The add-on hooks `NtGdiBitBlt` in Wine's `win32u.so` system-call
table. When a large screen copy fails, it captures GR2Analyst's own window from
macOS at the same spot (only GR2Analyst's windows, so no Screen Recording
permission is needed) and writes those pixels into the destination bitmap.

## Files

| File | What it is |
|---|---|
| `gr2display.m` | The source (Objective-C). |
| `gr2display.dylib` | The built library (Intel, since Wine runs under Rosetta). |
| `apply.sh` | Copies the library next to `winemac.so` and adds one "load this library" entry to `winemac.so`, then re-signs it. Safe to run again. |

`install.sh` and `update.sh` run `apply.sh` for you. To undo it:

```bash
cd ~/Desktop/GR2Analyst && zsh GR2Analyst-Mac/display-fix/apply.sh engine/wswine.bundle --remove
```

To switch off one part without removing it, start GR2Analyst from Terminal
with `GR2_SRGB=0`, `GR2_VSYNC=0` or `GR2_EXPORT_FIX=0` in front of `./run.sh`.

## Rebuilding

```bash
clang -arch x86_64 -mmacosx-version-min=11.0 -dynamiclib -fobjc-arc -O2 \
  -framework AppKit -framework QuartzCore -o gr2display.dylib gr2display.m
codesign -s - -f gr2display.dylib
```

The add-on is MIT-licensed like the rest of this project. `apply.sh` changes
your own copy of `winemac.so`; this project doesn't redistribute it.
