# GR2Analyst 3 on Apple Silicon Macs

Run [GR2Analyst 3](https://www.grlevelx.com/gr2analyst_3/) on an M-series Mac, no Windows virtual machine needed. Radar, live polling, warnings and placefiles all work.

You need an Apple Silicon Mac, about 2 GB of free space, and your own GR2Analyst installer and registration key from [GRLevelX](https://www.grlevelx.com/). This project only does the setup.

> **New in version 5:** installs that work on a busy Mac, no more "receive keystrokes" prompt, Wine's files kept out of iCloud Drive, and a failed install can just be run again. See [what's new](CHANGELOG.md).

## Install (about 10 minutes)

**1. Make a folder on your Desktop.** Name it `GR2Analyst`.

**2. Download GR2Analyst 3** from [grlevelx.com/gr2analyst_3](https://www.grlevelx.com/gr2analyst_3/). Move the file you get, `gr2analyst_3_setup.exe`, into your new `GR2Analyst` folder.

**3. Open Terminal.** Press **⌘ Space**, type `Terminal` and press **Return**.

**4. Paste this line into Terminal and press Return:**

```bash
cd ~/Desktop/GR2Analyst && curl -fsSL https://raw.githubusercontent.com/GavinMassa/GR2Analyst-Mac/main/get.sh | zsh
```

It downloads everything GR2Analyst needs (about 400 MB) and sets it all up. Wait until it says **Done**.

**5. Open GR2Analyst.** Double-click **GR2Analyst3** in your `GR2Analyst` folder. On first launch, enter your registration key.

<details>
<summary>Prefer git?</summary>

In step 4, run this instead. Git may first ask to install Apple's command line developer tools.

```bash
cd ~/Desktop/GR2Analyst && git clone https://github.com/GavinMassa/GR2Analyst-Mac.git && zsh GR2Analyst-Mac/install.sh
```
</details>

## Updating

When there's an update, GR2Analyst tells you the next time you open it and offers to copy the update command. Quit GR2Analyst, open Terminal, paste the command and press Return. It's always this:

```bash
cd ~/Desktop/GR2Analyst && zsh GR2Analyst-Mac/update.sh
```

Your settings, placefiles and registration stay as they are, and it's safe to run any time. If Terminal says `no such file`, you have a very early install: run `git -C GR2Analyst-Mac pull` first, then the command above.

## Other tools

Run these the same way: quit GR2Analyst, then in Terminal start with `cd ~/Desktop/GR2Analyst && ` followed by the command.

| Command | What it does |
|---|---|
| `zsh GR2Analyst-Mac/backup.sh` | Saves your preferences, polling feed, placefiles, color tables and panel layout to one `.zip` on your Desktop. It may include your registration, so don't share it. |
| `zsh GR2Analyst-Mac/restore.sh ` *(then drag the backup `.zip` onto the Terminal window)* | Brings a backup back, on this Mac or a new one. Your current settings are saved first, so it can be undone. |
| `zsh GR2Analyst-Mac/retina.sh off` | Switches off the sharp Retina display if text or controls ever look the wrong size. `on` switches it back. |
| `zsh GR2Analyst-Mac/uninstall.sh` | Offers to back up your settings, then moves the whole `GR2Analyst` folder to the Trash. |

## Good to know

- **Keep everything in the folder.** You can drag `GR2Analyst3.app` to the Dock, but don't move it out of the folder.
- **Quit GR2Analyst normally** (File → Exit, or close the window) so your settings save.
- **Where saved files go:** images saved to Desktop land on your Mac Desktop. Sweeps saved with control-S go to `Documents/GR2Analyst_3`. In GR2Analyst's save dialogs, Documents, Downloads and Pictures are your Mac's own folders.
- **Tested and working:** radar and all four panels, live polling, placefiles, the warnings list, scribble lines, arrows and circles, cross sections, volume mode, loops, saving images, panning, trackpad and mouse zoom.
- **"“applet” would like to receive keystrokes":** click **Deny**. Version 4 caused this prompt through Wine's game-controller driver, which GR2Analyst doesn't use. Typing in GR2Analyst works without the permission. Version 5 turns that driver off, so the prompt doesn't come back; run the [update](#updating) to get it.
- **iCloud Desktop:** if your Desktop syncs with iCloud Drive, the installer keeps Wine's files (the `engine`, `prefix` and `GR2Analyst-Mac` folders, over 1 GB) out of iCloud. They stay on this Mac, aren't uploaded, and can't be offloaded by "Optimize Mac Storage". Finder may show them as not synced; that's expected. Installs from before version 5 get this when you run the update.

Your folder after installing:

```
GR2Analyst/
├── GR2Analyst3.app          ← double-click this to start
├── gr2analyst_3_setup.exe
├── GR2Analyst-Mac/          (this project and its tools)
├── engine/                  (Wine, don't touch)
├── prefix/                  (GR2Analyst's files and settings, don't touch)
└── run.sh
```

### Common errors

| Message | Fix |
|---|---|
| `Rosetta 2 is required` | Run `softwareupdate --install-rosetta`, then run step 4 again. |
| `no GR2Analyst installer found` | Make sure `gr2analyst_3_setup.exe` is in the `GR2Analyst` folder, not in Downloads or inside `GR2Analyst-Mac`. |
| `GR2Analyst is already set up` | It's already installed. Open `GR2Analyst3.app`, or see [Updating](#updating). |
| `GR2Analyst install failed` | Run the same command again: it clears what the stopped install left and starts over. If it fails again, [open an issue](https://github.com/GavinMassa/GR2Analyst-Mac/issues) and attach `gr2-setup.log` from the folder. |
| `the install … didn't finish` (from the update) | The install stopped before GR2Analyst was installed. Run the install command from step 4 again in that folder. |
| `GR2Analyst is running` | Quit GR2Analyst with File → Exit, then run the command again. |
| `run this inside your GR2Analyst folder` | Start the command with `cd ~/Desktop/GR2Analyst &&` as shown. |

## How it works

| Piece | Why it's needed |
|---|---|
| [Sikarugir](https://github.com/Sikarugir-App/Engines) CrossOver 24 Wine engine | Runs the Windows app under Rosetta 2. Unlike standard Wine, it has the macOS hooks DXMT needs to draw into a window. |
| [DXMT](https://github.com/3Shain/dxmt) v0.81 | GR2Analyst requires Direct3D 11. DXMT translates it to Apple's Metal. Wine's built-in Direct3D and DXVK can't run it on a Mac. |
| Support libraries from [Gcenx's macOS Wine build](https://github.com/Gcenx/macOS_Wine_builds) | Libraries such as GnuTLS, FreeType and GStreamer that the engine expects. |
| Patched Direct2D (`d2d1-fix/`) | Wine's Direct2D ignores the rounded line style GR2Analyst asks for, so freehand scribbles get long spikes, and it can't draw arcs, so scribble circles don't appear. This project includes a rebuilt `d2d1.dll` that fixes both. |
| Retina mode at 2x scaling | Draws at your screen's full resolution, so map lines and text are sharp instead of stretched. |
| Display add-on (`display-fix/`) | Puts Wine's windows in the sRGB color space so macOS converts colors on the GPU instead of the processor (without it, panning stutters at Retina size), keeps vsync on so panning doesn't tear, and fills in saved images, which Wine would otherwise leave black. |
| Install waits for Wine's desktop | Wine lets a program wait only 10 seconds for its desktop to load the Mac display driver. On a busy Mac that can take longer, so the install starts the desktop first and waits before running the GR2Analyst installer. |
| Open-file limit raised during the install | Wine's server keeps a file open for every DLL, file and thread, and unlike Wine programs it never raises its own limit. Started from Terminal, whose limit is 256, it ran out during Wine's startup and the install hung. |
| Kept out of iCloud Drive (`com.apple.fileprovider.ignore#P` on `engine`, `prefix`, `GR2Analyst-Mac`) | Otherwise iCloud uploads over 1 GB of constantly changing Wine files, can offload them, and makes conflict copies of files Wine replaces. |
| Game controller driver off (`winebus.sys` disabled in `DllOverrides`) | GR2Analyst doesn't use controllers. With the driver on, Wine either polls for them all the time through SDL (about 1.5% CPU) or opens every input device itself, the keyboard included, which makes macOS ask to let the app "receive keystrokes from any application". |
| Trackpad fix (`UsePreciseScrolling = n`) | Without it, two-finger zoom jumps much too fast. |
| GR2Analyst auto-connect turned on | Connects to your polling feed at startup. Placefiles only load while connected, so without this they stay greyed out. |

Every download comes from its official release and is checked against a pinned SHA-256 checksum.

## Known issues

- **ProbSevere hover popups are cut off on the right if Retina is off.** With Retina on (the default) they show in full.
- **The Dock calls the running program `gr2analyst.exe`.** The Wine engine names it after the Windows program file.
- Wine prints warnings about Kerberos and NTLM in Terminal. They're harmless.

## Troubleshooting

To see error messages, start GR2Analyst from Terminal:

```bash
WINEDEBUG=err+all ~/Desktop/GR2Analyst/run.sh
```

Look for `Using feature level D3D_FEATURE_LEVEL_11_0`, which means graphics are working.

## Credits and licenses

The scripts in this repository are MIT-licensed (see `LICENSE`). They download, but don't redistribute, these projects, each under its own license:

- Wine and the CrossOver Wine sources (LGPL), built by [Sikarugir](https://github.com/Sikarugir-App) and [Gcenx](https://github.com/Gcenx)
- [DXMT](https://github.com/3Shain/dxmt) by Feifan He

The one exception is `d2d1-fix/d2d1.dll`, a modified build of Wine's Direct2D. It's covered by Wine's LGPL 2.1 license; the change and build steps are in `d2d1-fix/`.

The display add-on in `display-fix/` is this project's own code (MIT). Its `apply.sh` adds a load entry to your local copy of Wine's `winemac.so`; that file isn't redistributed.

The app icon is a photo of the KMUX radar (Monterey/San Francisco) by Gavin Massa, under the same MIT license.

GR2Analyst is commercial software from GRLevelX. This project is not affiliated with or endorsed by GRLevelX.
