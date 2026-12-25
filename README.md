<p align="center">
  <img src="docs/assets/logo.png" alt="Madden Arcade Recomp" width="520">
</p>

# Madden NFL Arcade PC Port

[![CI](https://github.com/TheRealestNwah/madden-nfl-arcade-pc-port/actions/workflows/ci.yml/badge.svg)](https://github.com/TheRealestNwah/madden-nfl-arcade-pc-port/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A native PC port of Madden NFL Arcade (EA, 2009), built from the Xbox 360 Xbox Live Arcade release by static recompilation with the [ReXGlue SDK](https://github.com/rexglue/rexglue-sdk).

**Status: early work in progress. There is nothing to play yet.** The build tooling is in place; the game itself has not been recompiled. See the [roadmap](roadmap.md).

> **Built with AI.** This project's code, tools and documentation were written by
> Claude, an AI model from Anthropic, directed by the maintainer.
> See [AI disclosure](#ai-disclosure).

## Plans

- First, play exactly like the Xbox 360 release: 720p, 30 fps, same menus and rules.
- Later, PC extras such as higher resolutions, widescreen UI, an unlocked frame rate and remappable controls.
- Local multiplayer with controllers. Online play is disabled.
- Windows x64 first.

## You need your own copy

This repository contains no game files, and none are distributed. You need the Xbox 360 release, dumped from a copy you own. The PS3 release cannot be used.

## Building

On x64 Windows 11 with WinGet and Git, from the repository root:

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

## AI disclosure

This project is developed with [Claude Code](https://claude.com/claude-code), Anthropic's AI coding assistant. Claude writes the code, tools and documentation. The maintainer ([@TheRealestNwah](https://github.com/TheRealestNwah)) sets the direction, tests the project and makes release decisions.

## Support

Everything on my GitHub is free of charge and open source. If you find it useful and want to leave a tip or buy me a coffee, you can do that at [ko-fi.com/morrowheat23](https://ko-fi.com/morrowheat23). It's appreciated, never expected.

## License

The code in this repository is [MIT licensed](LICENSE). The license does not cover the game or anything generated from it. This project is not affiliated with or endorsed by EA, the NFL or Microsoft.
