# Madden NFL Arcade PC Port

A native PC port of Madden NFL Arcade (EA, 2009), built from the Xbox 360 Xbox Live Arcade release by static recompilation with the [ReXGlue SDK](https://github.com/rexglue/rexglue-sdk).

**Status: early work in progress. There is nothing to play yet.** The build tooling is in place; the game itself has not been recompiled. See the [roadmap](roadmap.md).

## Plans

- First, play exactly like the Xbox 360 release: 720p, 30 fps, same menus and rules.
- Later, PC extras such as higher resolutions, widescreen UI, an unlocked frame rate and remappable controls.
- Local multiplayer with controllers. Online play is disabled.
- Windows x64 first.

## You need your own copy

This repository contains no game files, and none are distributed. You need the Xbox 360 release, dumped from a copy you own. The PS3 release cannot be used.

## Building

On x64 Windows 11 with WinGet, Git and Python 3.13, from the repository root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\setup.ps1
```

In the new `local.json`, set `madden.package` to your package file and `madden.extracted` to a folder outside the repository. Then:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\extract-xbla.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build-port.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run-port.ps1
```

Without a copy of the game you can still build the host program with `build-port.ps1 -HostOnly`.

## License

The code in this repository is [MIT licensed](LICENSE). The license does not cover the game or anything generated from it. This project is not affiliated with or endorsed by EA, the NFL or Microsoft.
