# Roadmap

Planned work before 1.0. Decisions behind it are in `docs/adr/`; terms are in `GLOSSARY.md`.

## Scope (settled)

- Native port of the Xbox 360 XBLA release with its final title update ([ADR-0001](docs/adr/0001-port-the-xbox-360-build.md)).
- Players supply Game files from their own copy; the repo never contains or distributes them.
- Faithful phase first (original frame rate: 60 fps during plays, 30 fps in menus and between plays; same menus), then an Enhancement phase (widescreen UI, 120 fps or unlocked frame rate everywhere, remappable controls). Higher resolution and 120 fps in matches were moved up: the Port draws at 2560x1440 by default, and matches run at about 120 fps. Menus still run at 30.
- Online play disabled ([ADR-0002](docs/adr/0002-no-online-play.md)); Local multiplayer kept.
- Static recompilation with ReXGlue 0.15.0, build setup copied from skate-recomp ([ADR-0003](docs/adr/0003-static-recompilation-with-rexglue.md)).
- Reference: the Source build in Xenia Canary; the PS3 release in RPCS3 as a secondary check.
- Controls: gamepads first, enough controllers for the original's Local multiplayer; fixed keyboard preset; remapping in the Enhancement phase.
- Recompiled code is regenerated from the player's dump and never committed ([ADR-0004](docs/adr/0004-recompiled-code-is-never-committed.md)). Repo code is MIT.
- Saves and settings in `%LOCALAPPDATA%\Gridlight\` (portable mode via a file next to the program), in the original Xbox save format.
- Achievements dropped in the Faithful phase; local tracking with unlock notifications is a possible enhancement.
- Windows x64 first; Linux / Steam Deck later if cheap.
- Repo stays private until the game is playable. Any public release is source only; no built binaries without the maintainer's OK each time.

## Milestones

- **M0** - Tooling: build setup, CI, and unpacking the player's XBLA package into Game files outside the repo. Done.
- **M1** - Recompiled code builds. Done, without a title update.
- **M2** - Boots to the title screen. Done.
- **M3** - A game reaches kickoff. Done.
- **M4** - A full game plays through and is stable, including Local multiplayer.
- **M5** - Native renderer (optional: only if ReXGlue's GPU backend falls short).
- **M6** - Enhancement phase PC options, including 120 fps or unlocked everywhere, leading to 1.0.
