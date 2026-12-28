# LEGO Island (1997) on Linux and Windows

If you still have the *LEGO Island* CD, this folder will play it on today's 64-bit Linux and Windows. You start one script; it copies the game from your disc image and opens it, full screen and widescreen.

The hard work was done by others. The people of [isle-portable](https://github.com/isledecomp/isle-portable) and [the decompilation](https://github.com/isledecomp/isle) rebuilt the game's program from scratch. This project packs their program with a few scripts, so that it works from one folder without an internet connection.

You need your own copy. The game's pictures, sounds and films are not included, and the scripts never download them.

## Play

1. Download this project (the green **Code** button, then **Download ZIP**) and unpack it on your own disk.
2. Make an image of your CD: one file that holds the whole disc. Any CD program that can save an `.iso` should do. Put it in the `disc` folder. An `.img`, a `.bin` or a `.zip` with the image inside works too.
3. On Windows, double-click `play.cmd`. On Linux, open a terminal in the folder and run `./play.sh`.

The first start copies the disc, which takes a few seconds and 550 MB. You don't need an administrator password.

The game program was made for the English version 1.1. Its files on the CD are dated September 8, 1997.

The space bar skips a film. Saved players are in the `saves` folder.

For a desktop icon or a menu entry, run `install.cmd` or `./install.sh`. If something goes wrong, run `play.cmd --check` or `./play.sh --check`; it says what it finds and changes nothing.

| Option | What it does |
|---|---|
| `--window`, `--full` | plays in a window or full screen, and remembers it |
| `--setup` | copies the game without starting it |
| `--check` | looks for problems |
| `--update` | gets the newest version, if you used `git clone` |
| `--reset` | removes the copied game and the settings; keeps your saves |

More settings are in `data/isle.ini`, which appears after the first start.

## What it needs

Linux: a desktop from 2023 or later (glibc 2.38: Ubuntu 24.04, Fedora 39), with OpenGL ES. Windows: 10 or 11, with the [Microsoft Visual C++ runtime](https://aka.ms/vs/17/release/vc_redist.x64.exe), which most PCs already have.

The Windows scripts have not been tried on a real PC yet.

## What it writes outside this folder

Only the shortcuts you ask for in the install menu: desktop, app launcher, Omarchy or Steam. If several people share one installed copy on a Linux PC, each has their saves in `~/.local/share/lego-island-1997`.

## Licences

Our scripts and `cdfiles` are under the MIT licence, in `LICENSE`. The game program is isle-portable, under the LGPL 3.0; [THIRD-PARTY.md](THIRD-PARTY.md) says which version it is and where its source is. LEGO is a trademark of the LEGO Group, which has nothing to do with this project.
