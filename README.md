# GR2Analyst 3 on Apple Silicon Macs

Run [GR2Analyst 3](https://www.grlevelx.com/gr2analyst_3/) on an M-series Mac without a Windows virtual machine. Radar, live polling, warnings and placefiles all work.

You need your own GR2Analyst installer and registration key from [GRLevelX](https://www.grlevelx.com/). This project only does the setup.

## Setup (about 10 minutes)

**1. Make a folder on your Desktop.** Name it `GR2Analyst`.

**2. Download GR2Analyst 3** from [grlevelx.com/gr2analyst_3](https://www.grlevelx.com/gr2analyst_3/). Move the file you get, `gr2analyst_3_setup.exe`, into your new `GR2Analyst` folder.

**3. Open Terminal.** Press **⌘ Space**, type `Terminal` and press **Return**.

**4. Paste this line into Terminal and press Return:**

```bash
cd ~/Desktop/GR2Analyst && curl -fsSL https://raw.githubusercontent.com/GavinMassa/GR2Analyst-Mac/main/get.sh | zsh
```

It downloads this project and everything GR2Analyst needs (about 400 MB) and sets it all up. Wait until it says **Done**.

**5. Open GR2Analyst.** Double-click **GR2Analyst3** in your `GR2Analyst` folder. On first launch, enter your registration key.

That's it. Your folder now looks like this:

```
GR2Analyst/
├── GR2Analyst3.app          ← double-click this to start
├── gr2analyst_3_setup.exe
├── GR2Analyst-Mac/          (this project and its tools)
├── engine/                  (Wine, don't touch)
├── prefix/                  (GR2Analyst's files and settings, don't touch)
└── run.sh
```

<details>
<summary>Prefer git?</summary>

In step 4, run these instead. The first `git` command may ask to install Apple's command line developer tools.

```bash
cd ~/Desktop/GR2Analyst && git clone https://github.com/GavinMassa/GR2Analyst-Mac.git && zsh GR2Analyst-Mac/install.sh
```
</details>

## Updating

When there's a new fix, GR2Analyst tells you the next time you open it, and offers to copy the update command. To update, quit GR2Analyst, open Terminal and run:

```bash
cd ~/Desktop/GR2Analyst && zsh GR2Analyst-Mac/update.sh
```

It downloads the latest version of this project and applies any new fixes. Your settings, placefiles and registration stay as they are, and it's safe to run any time.

If you installed before December 15, 2026 and Terminal says `no such file`, run `git -C GR2Analyst-Mac pull` first, then the command above.

## Backing up your settings

Save your preferences, polling feed, placefiles, color tables and panel layout to one file on your Desktop (quit GR2Analyst first):

```bash
cd ~/Desktop/GR2Analyst && zsh GR2Analyst-Mac/backup.sh
```

To bring them back, on this Mac or a new one, run `restore.sh` with the backup file. Type the start of the command, then drag the `.zip` file onto the Terminal window to fill in its location:

```bash
cd ~/Desktop/GR2Analyst && zsh GR2Analyst-Mac/restore.sh ~/Desktop/GR2Analyst-settings-2026-12-15-1200.zip
```

Your current settings are saved first, so a restore can always be undone. A backup may include your GR2Analyst registration, so don't share it.

## Uninstalling

```bash
cd ~/Desktop/GR2Analyst && zsh GR2Analyst-Mac/uninstall.sh
```

It offers to back up your settings, then moves the whole `GR2Analyst` folder to the Trash. You can also just drag the folder to the Trash yourself.

## Good to know

- **Keep everything in the folder.** You can drag `GR2Analyst3.app` to the Dock, but don't move it out of the folder.
- **Quit GR2Analyst normally** (File → Exit, or close the window) so your settings save.
- **Sharp Retina display** is on by default. If text or controls ever look the wrong size, switch it off with `cd ~/Desktop/GR2Analyst && zsh GR2Analyst-Mac/retina.sh off` (and back with `on`).
- **Tested and working:** radar and all four panels, live polling, placefiles, the warnings list, scribbles, trackpad and mouse zoom.
- **iCloud Desktop users:** if your Desktop syncs to iCloud with "Optimize Mac Storage" on, macOS may offload files from the folder and GR2Analyst will stop starting. You can put the folder somewhere else, such as your home folder, and use that location in the commands instead of `~/Desktop/GR2Analyst`.

### Common errors

| Message | Fix |
|---|---|
| `Rosetta 2 is required` | Run `softwareupdate --install-rosetta`, then run step 4 again. |
| `no GR2Analyst installer found` | Make sure `gr2analyst_3_setup.exe` is in the `GR2Analyst` folder, not in Downloads or inside `GR2Analyst-Mac`. |
| `GR2Analyst is already set up` | It's already installed. Open `GR2Analyst3.app`, or see [Updating](#updating). |
| `GR2Analyst is running` | Quit GR2Analyst with File → Exit, then run the command again. |
| `run this inside your GR2Analyst folder` | Start the command with `cd ~/Desktop/GR2Analyst &&` as shown. |

## How it works

| Piece | Why it's needed |
|---|---|
| [Sikarugir](https://github.com/Sikarugir-App/Engines) CrossOver 24 Wine engine | Runs the Windows app under Rosetta 2. Unlike standard Wine, it has the macOS hooks DXMT needs to draw into a window. |
| [DXMT](https://github.com/3Shain/dxmt) v0.81 | GR2Analyst requires Direct3D 11. DXMT translates it to Apple's Metal. Wine's built-in Direct3D and DXVK can't run it on a Mac. |
| Support libraries from [Gcenx's macOS Wine build](https://github.com/Gcenx/macOS_Wine_builds) | Libraries such as GnuTLS, FreeType and GStreamer that the engine expects. |
| Patched Direct2D (`d2d1-fix/`) | Wine's Direct2D ignores the rounded line style GR2Analyst asks for, so freehand scribbles get long spikes. This repo includes a rebuilt `d2d1.dll` that draws round corners. |
| Retina mode at 2x scaling | Draws at your screen's full resolution, so map lines and text are sharp instead of stretched. |
| Trackpad fix (`UsePreciseScrolling = n`) | Without it, two-finger zoom jumps much too fast. |
| GR2Analyst auto-connect turned on | Connects to your polling feed at startup. Placefiles only load while connected, so without this they stay greyed out. |

Every download comes from its official release and is checked against a pinned SHA-256 checksum.

## Known issues

- **ProbSevere hover popups are cut off on the right.** GR2Analyst seems to give hover popups a fixed width.
- Wine prints warnings about Kerberos and NTLM in Terminal. They're harmless.

## Troubleshooting

To see error messages, start GR2Analyst from Terminal:

```bash
WINEDEBUG=err+all ~/Desktop/GR2Analyst/run.sh
```

Look for `Using feature level D3D_FEATURE_LEVEL_11_0`, which means graphics are working.

## Credits and licenses

The scripts in this repository are MIT-licensed (see `LICENSE`). It downloads, but does not redistribute, these projects, each under its own license:

- Wine and the CrossOver Wine sources (LGPL), built by [Sikarugir](https://github.com/Sikarugir-App) and [Gcenx](https://github.com/Gcenx)
- [DXMT](https://github.com/3Shain/dxmt) by Feifan He

The one exception is `d2d1-fix/d2d1.dll`, a modified build of Wine's Direct2D. It's covered by Wine's LGPL 2.1 license; the change and build steps are in `d2d1-fix/`.

The app icon is a photo of the KMUX radar (Monterey/San Francisco) by Gavin Massa, under the same MIT license.

GR2Analyst is commercial software from GRLevelX. This project is not affiliated with or endorsed by GRLevelX.
