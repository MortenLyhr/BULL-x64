# BULL 1.2 for OpenCiv4 (64-bit)

[BULL](https://sourceforge.net/projects/civ4bull/) 1.2 is the game core (`CvGameCoreDLL`) companion to the [BUG mod](https://sourceforge.net/projects/civ4bug/) for Civilization IV: Beyond the Sword 3.19. It was made by EmperorFool and the BUG team. This repository ports its C++ sources to 64-bit for [OpenCiv4](https://github.com/bssth/openciv4), the open-source engine that runs Beyond the Sword natively. It follows OpenCiv4's [porting guide](https://github.com/bssth/openciv4-dll/blob/main/docs/PORTING.md).

Gameplay is unchanged; BULL only adds information to the interface, as in the original.

## Branches

- **`base`**: BULL 1.2 exactly as released (SourceForge svn `tags/releases/1.2`): `Assets`, `SDK`, `Optional` and the original readmes.
- **`x64`** (default): `base` plus the port. `git diff base x64` shows the whole port: 49 files in `SDK`, about 390 lines.

The port has four commits:

1. **OpenCiv4's x64/clang port of the 3.19 SDK, merged into BULL.** This is a per-file three-way merge: the base is the unmodified 3.19 SDK ([openciv4-dll](https://github.com/bssth/openciv4-dll) `f9f737a`), one side is BULL 1.2, the other is openciv4-dll `03b745c`. Forty files merged cleanly. The one conflict, `getHappiness` in `CyInfoInterface2.cpp`, was the same bug fixed on both sides, and BULL's version was kept.
2. **A BULL bug fix.** The hurry-overflow hover text passed a `CvWStringBuffer` through `getText`'s varargs. MSVC 2003 let it through; clang aborts at runtime. It now passes `.getCString()`.
3. **MapFinder screenshots off Windows.** `CvGame::takeJPEGScreenShot` returns `false` on non-Windows platforms; the original captured the desktop with Win32 and CxImage.
4. **Updated to openciv4-dll `7eb1d6b`** (2026-11-14). The same per-file three-way merge, from `03b745c` to `7eb1d6b`: 13 files, all clean. It brings upstream's fixes: an out-of-bounds terrain read in `CvPlot`'s see levels, a leak of `CvPlayerAI`'s unit id array, a fresh `va_list` copy for each attempt in `CvString::formatv`, and header includes spelled as the files are named.

The x64 port is now at openciv4-dll **`7eb1d6b`**. Build it with an OpenCiv4 tree whose `gamecore` submodule is at that commit or later (OpenCiv4 `master` from 2026-11-14), so the build gets that commit's compatibility layer and compiler settings too (signed plain `char` off MSVC, the extra POSIX calls mods make). Built that way, BULL exports all 451 game-core functions the engine imports and plays 30 AI turns with BUG 4.4 without errors.

## Status

| Platform | State |
|---|---|
| macOS arm64 (Apple Silicon) | Built with Apple clang and OpenCiv4's game-core CMake. 30 AI turns with BUG 4.4 plus a save and reload ran without errors, and every game-core function the engine calls is present. BUG's options show BULL's settings; `gc.getBullName()` returns "BULL" 1.2. |
| Windows x64 | Built by the release workflow with MSVC, and its exports checked against the stock core's. Not played yet. BULL has no `.def` of its own (its Makefile's `CvGameCoreDLL.def` is an output of the link), so its `DllExport` functions are exported as they are ([PORTING.md §5](https://github.com/bssth/openciv4-dll/blob/main/docs/PORTING.md)). |
| Linux x64 | Built by the release workflow with clang, and its exports checked. Not played yet. |

## Releases

[Releases](https://github.com/MortenLyhr/BULL-x64/releases) carry one zip per system, `bull-x64-<system>.zip`: the mod's `Assets` with the 64-bit core and the licence, unzipped into OpenCiv4's Mods folder as `BULL` (OpenCiv4's mod list does that itself). The release notes say which openciv4-dll commit the cores were built against, and give the zips' SHA-256 sums.

`.github/workflows/release.yml` builds them: on every push to `x64` it builds and checks; on a tag `v*` it also makes a draft release, which is published by hand. `tools/package.sh` is the macOS and Linux build, usable locally:

```bash
tools/package.sh <openciv4-dll checkout> <Python 2.7 folder> <pybind11 2.9.2 folder> dist
```

It stops if BULL's core lacks a function the stock core exports, other than those listed in `tools/not-exported.txt` (functions the engine never calls). `tools/compare-exports.ps1` is the same check on Windows.

## Building (macOS)

You need an OpenCiv4 source tree with its `gamecore` submodule, built as its README describes.

```bash
cmake -S openciv4/gamecore -B build-bull -G Ninja -DCMAKE_BUILD_TYPE=Release \
	-DOC4_PYTHON27_DIR=$HOME/.pyenv/versions/2.7.18 \
	-DOC4_PYBIND11_DIR=$PWD/openciv4/external/pybind11-2.9.2 \
	-DOC4_MOD_SOURCE_DIR=$PWD/BULL-x64/SDK \
	-DOC4_MOD_DEFINITIONS=_MOD_AIAUTOPLAY
cmake --build build-bull --target CvGameCoreDLL_mod
```

The result is `build-bull/mod/libCvGameCoreDLL-arm64.dylib`. `_MOD_AIAUTOPLAY` is the flag BULL's own Makefile sets.

## Playing BUG + BULL together (macOS)

Most players use BULL together with [BUG](https://sourceforge.net/projects/civ4bug/), the interface mod. BUG adds the options screen (Ctrl+Alt+O), the scoreboard, the plot list, the advisor screens and more. BULL adds the hover texts and settings that BUG switches on when it finds BULL. BUFFY bundles the two, plus Hall-of-Fame checks. BUG is Python and XML only and runs on OpenCiv4 unchanged, so this repository doesn't include it.

The two mods share no files, so they go into one mod folder:

1. **Get BUG 4.4.** BULL 1.2 was released alongside BUG 4.4.

   ```bash
   svn export https://svn.code.sf.net/p/civ4bug/code/tags/releases/4.4 bug-4.4
   ```

2. **Make the mod folder.** BUG ships as a `CustomAssets` install. As a mod, its `CustomAssets` content becomes the mod's `Assets`:

   ```bash
   mkdir -p "BUG Mod"
   cp -R bug-4.4/CustomAssets "BUG Mod/Assets"
   cp -R bug-4.4/Info bug-4.4/UserSettings "BUG Mod/"
   cp bug-4.4/Readme.txt "BUG Mod/BUG Readme.txt"
   cp -R BULL-x64/Assets/. "BUG Mod/Assets/"
   cp BULL-x64/Readme.txt "BUG Mod/BULL Readme.txt"
   printf '[CONFIG]\nNoCustomAssets = 1\n' > "BUG Mod/BUG Mod.ini"
   ```

   The last line is optional. Without it, BUG prints a harmless `KeyError: 'CONFIG'` traceback at startup while it looks for its `CustomAssets` setting. BULL's 32-bit `CvGameCoreDLL.dll` comes along in `Assets`. OpenCiv4 ignores it, and it keeps the folder usable in the original game too.

3. **Build BULL's 64-bit core,** as in [Building (macOS)](#building-macos).

4. **Start OpenCiv4 with the mod.** On macOS, OpenCiv4 doesn't load a mod's own game core yet; it uses whichever core it finds by library name. So put BULL's first with `DYLD_LIBRARY_PATH`:

   ```bash
   DYLD_LIBRARY_PATH=$PWD/build-bull/mod openciv4/build/macos/bin/oc4core \
   	--civ4 "<Beyond the Sword install>" --mod "$PWD/BUG Mod" --menu
   ```

   At startup, oc4core prints "a mod's own game core is not loaded on this platform yet: running the vanilla one". On the next line, `game core .../build-bull/mod/libCvGameCoreDLL-arm64.dylib` shows that BULL's core is the one running.

5. **Check that both are on.** In a game, press Ctrl+Alt+O: BUG's options open, and its tabs include BULL's settings. Hovering over a city bar or a building shows BULL's extra lines.

**Windows:** the release's `CvGameCoreDLL-x64.dll` goes into `BUG Mod/Assets` next to the 32-bit DLL. OpenCiv4 on Windows then loads it by itself, with no extra environment variables.

## Updating to a newer OpenCiv4 game core

When openciv4-dll moves past `7eb1d6b`, carry its changes over the same way: for each file openciv4-dll changed, run `git merge-file <BULL file> <file at 7eb1d6b> <file at the new commit>`. Then rebuild, and check that every game-core symbol `oc4core` imports is exported (`nm -u oc4core` against `nm -gU` of the library).

## License

BULL is free software under the GNU General Public License, version 2 ([LICENSE](LICENSE)), as published on its SourceForge project. It includes Firaxis's Civilization IV SDK sources, which remain under Firaxis's terms. The port's changes are under the same GPLv2.
