# Clacksy plan

Built in phases. A phase starts only after the previous one is built and tested on the Mac.

Target: macOS 26.0.1, Apple silicon, Swift 6.2.1, Command Line Tools only.

## Rules

- Swift and AppKit, no third-party dependencies unless justified first.
- No network code or telemetry.
- Never save or send typed keys.
- Simple, modular code with few comments.
- Never stage or commit changes.
- Do not upgrade macOS.

## Phase 1: Core

- [x] `build.sh`, `Info.plist`, `.gitignore`
- [x] Signing setup steps (tested with an Apple Development certificate)
- [x] Menu bar icon with Quit
- [x] Listen-only key listener with Input Monitoring check and explanation
- [x] One fallback sound through the reused audio engine

**Done when:** typing in any app makes a sound with no noticeable delay on the built-in speakers, modifiers and held-key repeats are silent, and permission survives a rebuild.

## Phase 2: Sound packs

- [x] Import a Mechvibes pack zip
- [x] Read old and new config formats
- [x] Map key codes to sounds
- [x] List packs by name and remember the selection
- [x] Delete a pack from the menu, with confirmation (moves it to Trash)
- [x] Modifier keys play on press if the pack has a sound for them
- [x] Keys with no sound in the pack stay silent
- [x] Check OGG support (a tested OGG pack works, no extra decoder needed)

**Done when:** the WOB Rainy 75 PRO pack imports and plays, and fast typing has no glitches.

## Phase 3: Controls

- [x] Small settings window, created only when opened
- [x] Menu: enable/disable, pack, volume, launch at login, settings, quit (import, delete and preview are in the window)
- [x] Saved settings
- [x] Stop audio after 30 seconds idle
- [x] Recover after sleep and audio device changes

**Done when:** every control works and settings survive a restart.

## Phase 4: Measure and finish

- [x] CPU and RAM while idle and while typing
- [x] App size
- [x] Fix anything that looks high (nothing needed fixing)
- [x] Update README with results and uninstall steps

**Done when:** idle CPU is close to zero and the measurements are written down.
