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

- [ ] Import a Mechvibes pack zip
- [ ] Read old and new config formats
- [ ] Map key codes to sounds
- [ ] List packs by name and remember the selection
- [ ] Check OGG support and decide how to handle it

**Done when:** the WOB Rainy 75 PRO pack imports and plays, and fast typing has no glitches.

## Phase 3: Controls

- [ ] Small settings window, created only when opened
- [ ] Menu: enable/disable, pack, volume, preview, launch at login, quit
- [ ] Saved settings
- [ ] Stop audio after 30 seconds idle
- [ ] Recover after sleep and audio device changes

**Done when:** every control works and settings survive a restart.

## Phase 4: Measure and finish

- [ ] CPU and RAM while idle and while typing
- [ ] App size
- [ ] Fix anything that looks high
- [ ] Update README with results and uninstall steps

**Done when:** idle CPU is close to zero and the measurements are written down.
