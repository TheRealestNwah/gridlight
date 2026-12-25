# Static recompilation with ReXGlue

The port translates the Source build's PowerPC code ahead of time into C++ using the ReXGlue SDK (XenonRecomp-style codegen plus a Xenia-derived kernel, file system, GPU, audio and input runtime), pinned to 0.15.0, built with CMake, Ninja and LLVM Clang. A Xenia wrapper would just ship an emulator, and a matching decompilation would take years; static recompilation is proven on skate-recomp and keeps the original game logic intact.

## Consequences

- The version no longer follows skate-recomp (0.10.1). It was raised before the first codegen, when upgrading cost least.
- The build setup is copied from skate-recomp and then evolves on its own; code that stays identical in both may be extracted into a shared repo later.
- Toolchain is Clang-only, because ReXGlue is.
