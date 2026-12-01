# Floppy architecture — working agreement

## Goal

Gradually evolve the existing Lazarus GUI into a self-contained floppy application in Object Pascal. The initial hardware target is Greaseweazle V4.1 via its firmware's USB CDC serial protocol. The official `gw.exe` remains functional during the transition; the native client is a userspace implementation, not a Windows kernel driver or replacement firmware.

## Layout

- `app/gui/`: user interface, LCL forms and frames
- `app/services/`: use cases (read, write, format, verify and diagnostics)
- `app/core/`: device-independent disk types and interfaces
- `app/formats/`: disk images, encodings and filesystems
- `app/protocols/`: device command protocols, starting with Greaseweazle
- `app/transport/`: real byte transports, initially Windows COM
- `app/infrastructure/`: INI configuration, process bridge, logging

This resembles a layered architecture, but is not a forced linear pipeline. Formats can be used without hardware; transport must not parse FAT12. Direction of dependencies and ownership will be established as code is extracted rather than by adding placeholder interfaces.

## Migration rules

1. Keep `app/floppy.lpi`, `app/floppy.lpr`, existing `unit*.pas` and `unit*.lfm` at their current paths for now. No `lpi` search-path updates are required by this structural commit.
2. Maintain the existing GUI and `gw.exe` operations until replacement is verified.
3. Extract one responsibility at a time, compiling in Lazarus after every move. GUI redesign is coordinated with local Lazarus changes.
4. Do not develop mock devices or USB-floppy diagnostic support. Hardware tests can be deferred until a physical Greaseweazle is available.
5. Never claim real-device verification without testing a connected device; new write/format operations need target validation and explicit confirmation.
6. Preserve upstream attribution and GPL-2.0 obligations for the derivative GUI and keep `third_party/` as a reference.

This commit creates structure/documentation only: it does not change compiled Pascal code, build settings or runtime behavior.
