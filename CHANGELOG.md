# What's new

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
