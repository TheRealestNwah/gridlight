# Recompiled code is never committed

The C++ that ReXGlue generates is a mechanical translation of the Source build's executable, so it is treated like Game files: it is gitignored and regenerated at build time from the player's own dump. The repo's MIT license covers only hand-written code. Committing the generated code would make builds faster and diffs reviewable, but it would amount to distributing the game's code.

## Consequences

- CI can only build the hand-written host code; anything that needs Recompiled code runs locally.
- The repo cannot become public while any generated file is tracked, so CI fails if one is.
