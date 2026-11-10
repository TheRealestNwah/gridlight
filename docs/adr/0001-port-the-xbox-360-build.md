# Port the Xbox 360 XBLA build, not the PS3 release

The game shipped on both Xbox Live Arcade and PSN. The port is built from the Xbox 360 XBLA release with its final title update, even though the maintainer currently owns the PS3 release. The Xbox 360 path has a proven static-recompilation toolchain (ReXGlue/XenonRecomp, already used in skate-recomp), while the PS3's Cell/SPU code has far less mature tooling. Wanting a better way to play than the PS3 release is the reason the project exists.

## Consequences

- The player must supply Game files dumped from their own Xbox 360 copy. Nothing from the PS3 release is used for the port itself.
- The PS3 release may still serve as a behaviour reference.
