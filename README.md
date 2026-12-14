# GR2Analyst 3 on Apple Silicon Macs

A setup script that runs [GR2Analyst 3](https://www.grlevelx.com/gr2analyst_3/) on an Apple Silicon (M-series) Mac. It uses Wine plus DXMT, a layer that turns Windows Direct3D 11 into Apple Metal, so no Windows virtual machine is needed. Radar rendering, live polling, warnings and placefiles all work.

This project only automates the setup. It does **not** include GR2Analyst. You need your own copy of the installer and your own registration key from [GRLevelX](https://www.grlevelx.com/).

## Requirements

- A Mac with Apple Silicon (M1 or later). Tested on an M4 Max.
- Rosetta 2. Install it with `softwareupdate --install-rosetta` if you don't have it.
- The GR2Analyst 3 installer (`gr2analyst_3_setup.exe`) from grlevelx.com.
- About 2 GB of free disk space and an internet connection.

## Install

1. Download this repository: **Code → Download ZIP**, then unzip it. Or clone it with git.
2. Open Terminal in the unzipped folder and run:

   ```bash
   ./install.sh ~/Downloads/gr2analyst_3_setup.exe
   ```

   Replace the path with wherever your installer is. GR2Analyst goes into `~/Applications/GR2Analyst3` unless you give a different folder as a second argument.
3. Open `~/Applications/GR2Analyst3/GR2Analyst3.app`. On first launch, enter your registration key.

The script downloads about 410 MB (the Wine engine, DXMT and support libraries) and takes a few minutes. Every download is checked against a pinned SHA-256 checksum.

If macOS blocks `install.sh` from running, run `chmod +x install.sh` first, or start it with `zsh install.sh ...`.

## Usage tips

- Start GR2Analyst with `GR2Analyst3.app`. You can drag it to the Dock, but leave it inside its install folder, because it launches `run.sh` from there.
- Quit GR2Analyst normally (**File → Exit** or close the window). It saves your settings when it closes.
- To uninstall, delete the install folder (`~/Applications/GR2Analyst3`).

## What the script sets up

| Piece | Why |
|---|---|
| [Sikarugir](https://github.com/Sikarugir-App/Engines) CrossOver 24 Wine engine (`WS12WineCX24.0.7_7`) | Runs the 32-bit Windows app under Rosetta 2. Unlike standard Wine, it exports the macOS driver hooks DXMT needs to draw into a window. |
| [DXMT](https://github.com/3Shain/dxmt) v0.81 | GR2Analyst requires Direct3D 11. Wine's built-in Direct3D is limited by macOS's old OpenGL, and DXVK needs geometry shaders that MoltenVK lacks. DXMT translates Direct3D 11 straight to Metal. |
| Support libraries from [Gcenx's macOS Wine build](https://github.com/Gcenx/macOS_Wine_builds) | The engine normally gets libraries such as GnuTLS, FreeType and GStreamer from the Sikarugir wrapper app. The script supplies them instead. |
| `UsePreciseScrolling = n` | Without it, trackpad scrolling sends a stream of tiny wheel events and zoom races. |
| GR2Analyst `AutoConnect` turned on | Connects to your polling feed at startup. Placefiles only load while GR2Analyst is connected, so without this they stay greyed out. |

## Known issues

- **ProbSevere hover popups are cut off on the right.** GR2Analyst appears to give its hover popup a fixed width. Fonts are the genuine macOS Arial and Tahoma, so this doesn't look like a Wine problem.
- Wine prints warnings about Kerberos and NTLM. They only matter if a server asks for Windows sign-in.

## Troubleshooting

Run GR2Analyst from Terminal with errors shown:

```bash
WINEDEBUG=err+all ~/Applications/GR2Analyst3/run.sh
```

If Direct3D fails, look for `Using feature level D3D_FEATURE_LEVEL_11_0` in the output. A line saying `Failed to create metal view` means DXMT isn't paired with the CrossOver-based engine.

## Credits and licenses

The script in this repository is MIT-licensed (see `LICENSE`). It downloads, but does not redistribute, these projects, each under its own license:

- Wine and the CrossOver Wine sources (LGPL), built by [Sikarugir](https://github.com/Sikarugir-App) and [Gcenx](https://github.com/Gcenx)
- [DXMT](https://github.com/3Shain/dxmt) by Feifan He
- GR2Analyst is commercial software from GRLevelX. This project is not affiliated with or endorsed by GRLevelX.
