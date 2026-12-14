# GR2Analyst 3 on Apple Silicon Macs

Run [GR2Analyst 3](https://www.grlevelx.com/gr2analyst_3/) on an M-series Mac without a Windows virtual machine. Radar, live polling, warnings and placefiles all work.

You need your own GR2Analyst installer and registration key from [GRLevelX](https://www.grlevelx.com/). This project only does the setup.

## Setup (about 10 minutes)

**1. Make a folder on your Desktop.** Name it `GR2Analyst`.

**2. Download GR2Analyst 3** from [grlevelx.com/gr2analyst_3](https://www.grlevelx.com/gr2analyst_3/). Move the file you get, `gr2analyst_3_setup.exe`, into your new `GR2Analyst` folder.

**3. Open Terminal.** Press **⌘ Space**, type `Terminal` and press **Return**.

**4. Go to your folder and download this project.** Paste these two lines into Terminal, pressing **Return** after each:

```bash
cd ~/Desktop/GR2Analyst
```

```bash
git clone https://github.com/GavinMassa/GR2Analyst-Mac.git
```

If a window asks to install "command line developer tools", click **Install**. When it finishes, paste the `git clone` line again.

**5. Run the installer:**

```bash
zsh GR2Analyst-Mac/install.sh
```

It downloads what it needs (about 400 MB) and sets everything up. Wait until it says **Done**.

**6. Open GR2Analyst.** Double-click **GR2Analyst3** in your `GR2Analyst` folder. On first launch, enter your registration key.

That's it. Your folder now looks like this:

```
GR2Analyst/
├── GR2Analyst3.app          ← double-click this to start
├── gr2analyst_3_setup.exe
├── GR2Analyst-Mac/          (this project)
├── engine/                  (Wine, don't touch)
├── prefix/                  (GR2Analyst's files and settings, don't touch)
└── run.sh
```

## Updating

When this project gets a fix, you can add it to your install without reinstalling. Quit GR2Analyst, open Terminal and run:

```bash
cd ~/Desktop/GR2Analyst && git -C GR2Analyst-Mac pull && zsh GR2Analyst-Mac/update.sh
```

It downloads the latest version of this project and applies any new fixes. Your settings, placefiles and registration stay as they are, and it's safe to run any time.

## Good to know

- **Keep everything in the folder.** You can drag `GR2Analyst3.app` to the Dock, but don't move it out of the folder.
- **Quit GR2Analyst normally** (File → Exit, or close the window) so your settings save.
- **Uninstall** by deleting the `GR2Analyst` folder.
- **iCloud Desktop users:** if your Desktop syncs to iCloud with "Optimize Mac Storage" on, macOS may offload files from the folder and GR2Analyst will stop starting. You can put the folder somewhere else, such as your home folder, and follow the same steps from there.

### Common errors

| Message | Fix |
|---|---|
| `Rosetta 2 is required` | Run `softwareupdate --install-rosetta`, then run step 5 again. |
| `no GR2Analyst installer found` | Make sure `gr2analyst_3_setup.exe` is in the `GR2Analyst` folder, not inside `GR2Analyst-Mac`. |
| `GR2Analyst is already set up` | It's already installed. Open `GR2Analyst3.app`, or see [Updating](#updating) to add new fixes. |
| `GR2Analyst is running` (when updating) | Quit GR2Analyst with File → Exit, then run the update again. |

## How it works

| Piece | Why it's needed |
|---|---|
| [Sikarugir](https://github.com/Sikarugir-App/Engines) CrossOver 24 Wine engine | Runs the Windows app under Rosetta 2. Unlike standard Wine, it has the macOS hooks DXMT needs to draw into a window. |
| [DXMT](https://github.com/3Shain/dxmt) v0.81 | GR2Analyst requires Direct3D 11. DXMT translates it to Apple's Metal. Wine's built-in Direct3D and DXVK can't run it on a Mac. |
| Support libraries from [Gcenx's macOS Wine build](https://github.com/Gcenx/macOS_Wine_builds) | Libraries such as GnuTLS, FreeType and GStreamer that the engine expects. |
| Patched Direct2D (`d2d1-fix/`) | Wine's Direct2D ignores the rounded line style GR2Analyst asks for, so freehand scribbles get long spikes. This repo includes a rebuilt `d2d1.dll` that draws round corners. |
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

The script in this repository is MIT-licensed (see `LICENSE`). It downloads, but does not redistribute, these projects, each under its own license:

- Wine and the CrossOver Wine sources (LGPL), built by [Sikarugir](https://github.com/Sikarugir-App) and [Gcenx](https://github.com/Gcenx)
- [DXMT](https://github.com/3Shain/dxmt) by Feifan He

The one exception is `d2d1-fix/d2d1.dll`, a modified build of Wine's Direct2D. It's covered by Wine's LGPL 2.1 license; the change and build steps are in `d2d1-fix/`.

GR2Analyst is commercial software from GRLevelX. This project is not affiliated with or endorsed by GRLevelX.
