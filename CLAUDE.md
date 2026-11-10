# Madden NFL Arcade PC Port

A PC port of Madden NFL Arcade.

## Status

Project just created — no code yet. Fill in the sections below as the toolchain and layout are chosen.

## Build

TBD

## Test

TBD

## Lint / typecheck

TBD

## Layout

- `CLAUDE.md` — this file (agent instructions; `AGENTS.md` points here)
- `README.md` — project overview
- `docs/agents/` — config read by the Matt Pocock engineering skills (issue tracker, triage labels, domain docs)

## Gotchas

- Never commit original game assets or binaries (ROMs, disc images, extracted data). Keep them local and gitignored.
- CI (typecheck/lint + tests) must be added and set as a required check once there is code to run.

## Agent skills

### Issue tracker

Issues are tracked in this repo's GitHub Issues (via `gh`). See `docs/agents/issue-tracker.md`.

### Triage labels

Default triage labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` and `docs/adr/` at the repo root (created lazily). See `docs/agents/domain.md`.
