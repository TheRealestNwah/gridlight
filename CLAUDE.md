# Gridlight

Gridlight is an unofficial native PC port of the Xbox 360 (XBLA) Madden NFL Arcade, built by static recompilation with the ReXGlue SDK. Codex reads this file too (through `AGENTS.md`), so it holds the rules for every agent.

- `README.md`: the pitch.
- `roadmap.md`: milestones M0–M6 to 1.0. Keep it current as work lands.
- `GLOSSARY.md`: the project's vocabulary. Use its terms.
- `docs/adr/`: decisions (Xbox 360 build, no Online play, ReXGlue, Recompiled code never committed).

## Status

M0 to M3 are done: the Port builds from the user's package, boots, and was played through one full game. M4 (a full, stable game with Local multiplayer) is next. The Source build has no title update, and no record of one was found (searched 2026-12-26). The June 2010 roster update was separate: the game downloaded it from EA when joining an online match.

## Layout

- `scripts/setup.ps1`: installs LLVM/Clang, CMake, Ninja and the VS 2022 C++ tools with Windows SDK 26100, then creates `local.json`.
- `scripts/setup-sdk.ps1`: downloads ReXGlue SDK 0.15.0 into `build/tools/` and checks its SHA-256 and license.
- `scripts/enter-toolchain.ps1`: loads the VS developer shell and LLVM/CMake PATH.
- `scripts/extract-xbla.ps1`: unpacks the configured package with the SDK's `rexglue vfs dump` into a staging folder, then promotes it.
- `scripts/build-port.ps1`: builds the Host and, with the package configured, runs codegen and builds the Port.
- `scripts/build-drivers.ps1`: builds ReXGlue's D3D12 and Vulkan drivers from pinned source with the fixes in `patches/`. `build-port.ps1` runs it and copies the drivers into `build/port/`.
- `patches/`: fixes to ReXGlue that no release has.
- `scripts/build-tools.ps1`: builds the headless XEX inspector.
- `scripts/run-port.ps1`: starts the Port and writes a boot log under `build/boot/`.
- `src/game_hooks.cpp`: replacements for game functions, built into the game DLL (ReXGlue's `REX_DETOUR` and similar).
- `src/test_pad.cpp`: virtual gamepad for tests, off unless `GRIDLIGHT_TEST_PAD` is set (see Testing).
- `src/`: Host app (`gridlight_app.cpp`) and the glue to the Recompiled code (`recompiled_guest.cpp`, built only with it).
- `config/gridlight.toml`: ReXGlue analysis hints, empty because none are needed so far.
- `tools/inspect_xex.cpp`: headless XEX inspector.
- `local.json.example`: template for the paths to your own package and extraction folder.
- `.github/workflows/ci.yml`: Markdown lint, a guard against tracked Game files, PowerShell parse checks, and a Host-only build.
- `docs/agents/`: config read by the Matt Pocock engineering skills.

## Build

On x64 Windows 11 with WinGet and Git, from the repository root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\setup.ps1
```

Edit `local.json`: set `game.package` to your XBLA package file (a 40-hex-character file name from the console's `Content\0000000000000000\<title ID>\000D0000\` folder) and `game.extracted` to a folder outside the checkout. Then:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\extract-xbla.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build-port.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run-port.ps1
```

Without Game files, build only the Host and tools:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build-port.ps1 -HostOnly
```

## Testing without a person

Set `GRIDLIGHT_TEST_PAD` to a text file's path and start the Port with `--hid.background_input=true --hid.shared_pads=true`. The Port presses what the file says and follows lines added while it runs, so the window needs no focus. Each line is a duration in milliseconds and the inputs to hold (`150 start`, `120 a`, `800 -lefty`), or only a duration to wait. The title screen takes input about 17 seconds after launch, and pressing A repeatedly from there starts a match.

Give test windows a clear `--ui.title`, their own `--app.user_root` and `--app.cache_root`, and never start or stop the Port while the user is playing.

## Lint

```bash
npx markdownlint-cli2 "**/*.md" "#build/**"
```

## Game files (most important rule)

- **Never commit Game files or Recompiled code** (see `GLOSSARY.md`, ADR-0004): packages, XEX, title updates, extracted assets, generated C++, screenshots or videos of the game. CI rejects common game-file names, but the rule is broader than the guard.
- The user supplies their own copy. Extract outside the repo, and write other generated output outside the repo or into gitignored `build/`.
- Never download game files: no title updates, dumps or other people's XEXs. If a title update turns out to be needed, stop and ask the user.

## Code sources and licenses

- Our code is MIT. ReXGlue SDK (BSD-style, derived from Xenia) and XenonRecomp (MIT) are fine to depend on, with their notices kept.
- Scripts and Host code were adapted from the user's own MIT-licensed skate. Recomp.
- Never copy code from a repo without a compatible license (for example skate3recomp). Reading it for reference is fine.

## Working rules

- Work on a branch and open a PR. Docs-only changes may go straight to `main`. Never push code to `main` directly, force-push, push tags or cut releases.
- PR and commit titles are short and imperative. Put `Closes #N` in the PR body for each issue it resolves.
- Log each bug you find as its own labeled GitHub issue. Planned work is tracked in `roadmap.md`, not issues.
- One agent session per checkout. Parallel sessions each use their own git worktree.
- **Stop and ask the user before:** downloading anything game-related, copying code from an unlicensed repo, changing repo settings or visibility, or any destructive git operation.

## Gotchas

- The package holds both the trial and the full game, and its license decides which one runs. The Port runs from extracted files, so `run-port.ps1` reads the license from the package and passes it as `kernel.license_mask`. Never hardcode a full license.
- The boot log has a `frame rate` line every second.
- The Host draws at 2x (2560x1440). Override with `--gpu.resolution_scale_x` and `--gpu.resolution_scale_y`.
- The game is two modules: `default.xex` is a small launcher, and the game code is in `Arcadegame.dll` (also an XEX). Both are recompiled, the second into `gridlight_Arcadegame.dll`. `build-port.ps1` pins the SHA-256 of both.
- The game quits at boot unless `\Device\cache1` is writable. `gridlight_app.cpp` mounts it in memory.
- ReXGlue is Clang-only, and needs Clang 22 or newer. `setup.ps1` does not upgrade an older LLVM install.
- `rexglue vfs dump` does not check package data against its stored hashes, so a damaged copy extracts without an error. Compare file hashes after transferring the package. `build-port.ps1` catches damage to the two executables only. Title update (`.xexp`) handling is not written.
- The game runs as jobs, each with its own rate (set by `sub_88A2F4E8`): two at 60, one at 30, and drawing at 30 in menus and loading or 65 in a match. Drawing gets the real time since its last frame. `game_hooks.cpp` raises only the 65. Raising the 30 makes the "How to Play" page before a match never appear.
- Players' jersey digits are wrong at a distance with ReXGlue's own driver DLLs (rexglue-sdk#543, still in 0.16.1). `patches/rexglue-stacked-mips.patch` fixes it. When upgrading ReXGlue, check whether the patch is still needed, and update the commit in `build-drivers.ps1`.
- ReXGlue logs imports it cannot resolve. It does not list functions that are only stubbed.
- `main` requires the `lint` and `tooling` checks. Turn on auto-merge right after opening a PR (`gh pr merge <n> --auto --squash --delete-branch`).
- The logo is set in Bungee (SIL Open Font License). Don't base artwork on the game's logo.

## Agent skills

### Issue tracker

Issues are tracked in this repo's GitHub Issues (via `gh`). See `docs/agents/issue-tracker.md`.

### Triage labels

Default triage labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.
