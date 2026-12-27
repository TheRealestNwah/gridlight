// Replacements for functions in the game's own code. Built into the game DLL, only with Recompiled code.
#include <rex/ppc/hook.h>

// Sets how many times a second one of the game's jobs runs. Drawing is its own job: the game
// asks for 65 in a match and 30 in menus and loading, and passes it the time since the last frame.
// Game logic runs in other jobs at 60 and 30, so drawing faster doesn't speed up the game.
// Raising the 30 as well makes the "How to Play" page before a match never appear.
REX_DETOUR(sub_88A2F4E8, void, (u32 job, f32 rate)) {
    original(job, rate == 65.0f ? 125.0f : rate);
}
