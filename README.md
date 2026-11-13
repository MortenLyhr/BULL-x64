# BULL 1.2 for OpenCiv4 (64-bit)

[BULL](https://sourceforge.net/projects/civ4bull/) 1.2 is the game core (`CvGameCoreDLL`) companion to the [BUG mod](https://sourceforge.net/projects/civ4bug/) for Civilization IV: Beyond the Sword 3.19. It was made by EmperorFool and the BUG team. This repository ports its C++ sources to 64-bit for [OpenCiv4](https://github.com/bssth/openciv4), the open-source engine that runs Beyond the Sword natively. It follows OpenCiv4's [porting guide](https://github.com/bssth/openciv4-dll/blob/main/docs/PORTING.md).

Gameplay is unchanged; BULL only adds information to the interface, as in the original.

## Branches

- **`base`**: BULL 1.2 exactly as released (SourceForge svn `tags/releases/1.2`): `Assets`, `SDK`, `Optional` and the original readmes.
- **`x64`** (default): `base` plus the port. `git diff base x64` shows the whole port: 40 files, about 240 lines.

The port has three commits:

1. **OpenCiv4's x64/clang port of the 3.19 SDK, merged into BULL.** This is a per-file three-way merge: the base is the unmodified 3.19 SDK ([openciv4-dll](https://github.com/bssth/openciv4-dll) `f9f737a`), one side is BULL 1.2, the other is openciv4-dll `03b745c`. Forty files merged cleanly. The one conflict, `getHappiness` in `CyInfoInterface2.cpp`, was the same bug fixed on both sides, and BULL's version was kept.
2. **A BULL bug fix.** The hurry-overflow hover text passed a `CvWStringBuffer` through `getText`'s varargs. MSVC 2003 let it through; clang aborts at runtime. It now passes `.getCString()`.
3. **MapFinder screenshots off Windows.** `CvGame::takeJPEGScreenShot` returns `false` on non-Windows platforms; the original captured the desktop with Win32 and CxImage.

## Status

| Platform | State |
|---|---|
| macOS arm64 (Apple Silicon) | Built with Apple clang and OpenCiv4's game-core CMake. 30 AI turns with BUG 4.4 plus a save and reload ran without errors, and every game-core function the engine calls is present. BUG's options show BULL's settings; `gc.getBullName()` returns "BULL" 1.2. |
| Windows x64 | Not built or tested yet. The sources contain OpenCiv4's Windows port, but the `.def` export file that `CvGameCoreDLL-x64.dll` needs is missing ([PORTING.md §5](https://github.com/bssth/openciv4-dll/blob/main/docs/PORTING.md)). |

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

## Playing (macOS)

On macOS, OpenCiv4 doesn't load a mod's own game core yet; it uses the one it finds by library name. Until it does, put BULL's in front with `DYLD_LIBRARY_PATH`. Load BUG 4.4 (with BULL's `Assets` copied into it) as the mod:

```bash
DYLD_LIBRARY_PATH=$PWD/build-bull/mod openciv4/build/macos/bin/oc4core \
	--civ4 "<Beyond the Sword install>" --mod "<BUG Mod folder>" --menu
```

## Updating to a newer OpenCiv4 game core

When openciv4-dll moves past `03b745c`, carry its changes over the same way: for each file openciv4-dll changed, run `git merge-file <BULL file> <file at 03b745c> <file at the new commit>`. Then rebuild, and check that every game-core symbol `oc4core` imports is exported (`nm -u oc4core` against `nm -gU` of the library).

## License

BULL is free software under the GNU General Public License, version 2 ([LICENSE](LICENSE)), as published on its SourceForge project. It includes Firaxis's Civilization IV SDK sources, which remain under Firaxis's terms. The port's changes are under the same GPLv2.
