# Roadmap

Planned work before 1.0. Decisions behind it are in `docs/adr/`; terms are in `GLOSSARY.md`.

## Scope (settled)

- Native port of the Xbox 360 XBLA release with its final title update ([ADR-0001](docs/adr/0001-port-the-xbox-360-build.md)).
- Players supply Game files from their own copy; the repo never contains or distributes them.
- Faithful phase first (720p, 30 fps, same menus), then an Enhancement phase (higher resolutions, widescreen UI, unlocked frame rate, remappable controls).
- Online play disabled ([ADR-0002](docs/adr/0002-no-online-play.md)); Local multiplayer kept.
- Windows x64 first; Linux / Steam Deck later if cheap.
- Repo stays private until the game is playable. Any public release is source only; no built binaries without the maintainer's OK each time.

## Milestones

TBD (planning in progress).
