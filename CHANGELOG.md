# What's new

## Version 4 (December 2026)

- **Scribble circles work.** Pressing C in scribble mode now draws circles; before, nothing appeared. Wine's Direct2D couldn't draw arcs, and the patched one in `d2d1-fix/` now can.
- **Saving images works.** Saved radar and window images used to come out completely black. Wine couldn't copy the Metal-drawn radar; the display add-on now fills the copy in from macOS.
- **Saved images go to your Mac Desktop.** GR2Analyst saves images to its Desktop folder, which used to be a hidden folder inside the install. It now points at your real Desktop.
- **Uses less battery.** Wine was polling for game controllers all the time (about 1.5% CPU even with GR2Analyst idle); that's now off. GR2Analyst itself averages about 3% CPU when idle.
- **Cleans up after a crash.** If a session ends abruptly, Wine can leave background processes running that keep using CPU. Opening GR2Analyst now stops any left over from its install.
- ProbSevere popups are no longer listed as cut off: with Retina on they show in full.

**To get version 4,** quit GR2Analyst and run:

```bash
cd ~/Desktop/GR2Analyst && zsh GR2Analyst-Mac/update.sh
```

## Version 3 (December 2026)

- **Smooth panning.** Dragging the map no longer stutters on Retina screens, even in 4-panel view. macOS was color-converting the whole window on the processor every frame; it now happens on the graphics chip.
- **No more tearing.** Tear lines while panning are gone (vsync is now kept on).

Both come from a small display add-on in `display-fix/`. Retina stays on, so everything stays sharp.

**To get version 3,** quit GR2Analyst and run:

```bash
cd ~/Desktop/GR2Analyst && zsh GR2Analyst-Mac/update.sh
```

## Version 2 (December 2026)

**Easier to install and keep up to date**
- **One-line install.** Step 4 is now a single pasted command. No git and no Apple developer tools needed.
- **Update notices.** When an update is out, GR2Analyst tells you the next time you open it and offers to copy the update command.
- **Updating works without git**, and is always the same command: `zsh GR2Analyst-Mac/update.sh`.

**Looks and works better**
- **Smooth scribbles.** Freehand drawings no longer grow long spikes and shards. This comes from a fix to Wine's Direct2D, included in this project.
- **Sharper display.** GR2Analyst now draws at your Mac's full Retina resolution, so map lines and text are crisp. Switch it off with `retina.sh off` if anything looks the wrong size.
- **New app icon.** A photo of the KMUX radar, replacing the generic script icon.

**New tools**
- `backup.sh` and `restore.sh` save and bring back your settings, placefiles, color tables and layout.
- `uninstall.sh` offers a backup, then moves everything to the Trash.

**To get version 2 on an existing install,** quit GR2Analyst and run:

```bash
cd ~/Desktop/GR2Analyst && git -C GR2Analyst-Mac pull && zsh GR2Analyst-Mac/update.sh
```

It applies the scribble fix, Retina display, new launcher and icon. Your settings stay as they are.

## Version 1 (December 2026)

- First release: GR2Analyst 3 on Apple Silicon Macs using a CrossOver 24 Wine engine and DXMT (Direct3D 11 to Metal).
- Polling connects at startup so placefiles load, and trackpad zoom no longer jumps.
