# Clacksy

A small macOS menu bar app that plays mechanical keyboard sounds as you type, in any app.

> **Status:** working. All four planned phases are complete.

## Why

Any app that reacts to your typing needs permission to see key presses. Clacksy aims to be small enough that you can read the code and check what it does before granting that.

## Features

- Sounds on key presses across all apps
- Import Mechvibes sound packs (zip) and delete them from the app
- Pick a pack by its own name, with one simple fallback sound when none is imported
- Volume, preview and enable/disable
- Launch at login
- Menu bar icon and one small settings window

Held-key repeats stay silent. Modifier keys play a sound on press if the pack has one for them, and keys with no sound in the pack stay silent.

## Privacy

- The key listener is listen-only, so it cannot block or change typing.
- The key code is read only to choose a sound. It is never saved or sent.
- No network code, telemetry or automatic updates.
- Needs the Input Monitoring permission, not Accessibility.

## Design

Swift and AppKit, with no third-party dependencies planned. Sounds are loaded into memory once and played through a single reused audio engine, which stops when you are not typing.

## Requirements

- Apple silicon Mac
- macOS 26
- Apple Command Line Tools (`xcode-select --install`)

No paid Apple Developer account is needed.

## Sound packs

Download a pack from [Mechvibes](https://mechvibes.com/) and import it from the app. Packs are not included in this repository, and each has its own license. A tested OGG pack works.

## Limitations

- Password fields usually block key listening, so typing there is silent.
- Bluetooth audio adds noticeable delay.

## Roadmap

1. Key detection and a single sound
2. Sound pack import and selection
3. Settings window and menu controls
4. CPU and RAM measurements

## Build

### One-time: create a signing certificate

This keeps the Input Monitoring permission across rebuilds.

1. Open Keychain Access (search for it in Spotlight).
2. Choose **Keychain Access → Certificate Assistant → Create a Certificate**.
3. Name: `Clacksy Dev`. Identity type: **Self Signed Root**. Certificate type: **Code Signing**.
4. Click **Create**.

### Build and run

```
bash build.sh
open build/Clacksy.app
```

If macOS asks whether `codesign` may use the key, choose **Always Allow**.

### Important

- **Create the certificate before granting permission.** If `build.sh` warns that `Clacksy Dev` was not found, the permission will reset after every rebuild. Check the exact name with `security find-identity -p codesigning`.
- **If you already allowed a build without the certificate:** quit Clacksy, rebuild, then remove Clacksy from System Settings → Privacy & Security → Input Monitoring with the **−** button and allow it again.
- **Quit and reopen Clacksy** after allowing Input Monitoring.
- **Already have an Apple Development certificate?** You can use it instead of creating `Clacksy Dev`: run `CLACKSY_IDENTITY="Apple Development" bash build.sh && open build/Clacksy.app`. Use the same certificate every time, or the permission will reset.
- **`Permission denied` from `./build.sh`?** Run `bash build.sh` instead.
- **Release sounds:** if a pack defines a sound for releasing a key, it plays too.
- **A pack fails to import with an audio error?** macOS may not be able to read its audio format.

## Install

```
CLACKSY_IDENTITY="Apple Development" bash build.sh install
open /Applications/Clacksy.app
```

Leave out `CLACKSY_IDENTITY=...` if you use the `Clacksy Dev` certificate. Turn on **Launch at Login** from the installed copy.

## Settings and behaviour

- Opening the app shows the settings window. Closing it leaves Clacksy running in the menu bar.
- Audio stops after 30 seconds without typing, so the first key after a pause may sound slightly late.

## Uninstall

1. Turn off **Launch at Login**, then quit Clacksy.
2. Move `/Applications/Clacksy.app` to the Trash.
3. Delete `~/Library/Application Support/Clacksy` (imported packs).
4. Remove Clacksy from System Settings → Privacy & Security → Input Monitoring.
5. Optional: delete `~/Library/Preferences/com.piyu5hkumar.clacksy.plist` (saved settings).

## Performance

Measured with `bash measure.sh` on an Apple silicon Mac running macOS 26.0.1.

| State | CPU average | CPU peak | Memory |
|---|---|---|---|
| Idle, window closed | 0.00% | 0.0% | 30 MB |
| Typing | 0.77% | 1.5% | 31 MB |

App size: 1.3 MB, mostly the app icon.
