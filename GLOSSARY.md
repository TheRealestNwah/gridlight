# Gridlight

Gridlight is an unofficial native PC port of Madden NFL Arcade (EA, 2009), built from the Xbox 360 Xbox Live Arcade release.

## Game

**Source build**:
The Xbox 360 Xbox Live Arcade release of Madden NFL Arcade with its final title update applied; the one version the port is made from.
_Avoid_: the original, the 360 version, the XBLA game (when the exact build matters)

**Title update**:
A patch Microsoft delivered to the console that replaces parts of an Xbox 360 game; the Source build includes the last one.
_Avoid_: TU (in prose), patch

**PS3 release**:
The PlayStation 3 edition of the game. Not ported; at most a reference.
_Avoid_: PS3 build (implies it is a port target)

**Game files**:
The Source build's executable and data, supplied by the player from a copy they own. Never stored in or distributed with this repo.
_Avoid_: assets (too narrow), ROM, ISO

## Port

**Native port**:
A PC program that runs the Source build's own game logic and data directly on Windows, with no emulator underneath.
_Avoid_: remake, emulator wrapper

**Faithful phase**:
The first phase of the port, which aims to play exactly like the Source build (720p, 30 fps, same menus and rules).
_Avoid_: v1, vanilla

**Enhancement phase**:
The later phase that adds PC-only improvements on top of a working Faithful phase, such as higher resolutions or unlocked frame rate.
_Avoid_: mods, extras

**Recompiled code**:
The C++ generated from the Source build's executable. Treated like Game files: never committed.
_Avoid_: generated sources, decomp

**Reference**:
The Source build running in Xenia Canary, used to check how the port should look and behave. The PS3 release running in RPCS3 is a secondary reference only.
_Avoid_: emulator copy, original

## Play

**Online play**:
Matches over Xbox Live against remote players. Disabled in the port.
_Avoid_: multiplayer (ambiguous)

**Local multiplayer**:
Several players with their own controllers on one PC. Kept in the port.
_Avoid_: couch co-op, multiplayer (ambiguous)
