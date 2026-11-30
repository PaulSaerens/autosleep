# AutoSleep

A tiny macOS menu bar app: keep your Mac awake for a chosen duration, then pause
whatever is playing and put the Mac to sleep (or just turn the screen off).

## Install

1. Download [`release/AutoSleep-1.0.zip`](release/AutoSleep-1.0.zip?raw=1)
   (universal: Apple Silicon + Intel, macOS 13+).
2. Unzip and move `AutoSleep.app` to `/Applications`.
3. The app is not notarized, so macOS blocks the first launch. Either
   right-click → **Open** → **Open**, or run:
   ```sh
   xattr -dr com.apple.quarantine /Applications/AutoSleep.app
   ```

## Build & run

```sh
./scripts/build-app.sh            # builds build/AutoSleep.app
./scripts/build-app.sh --install  # also copies it to /Applications and launches it
./scripts/build-app.sh --release  # universal build + build/AutoSleep-<version>.zip
```

Requires macOS 13+ and Xcode / Swift command line tools.

The app icon is drawn in code: edit `scripts/make-icon.swift`, then run
`swift scripts/make-icon.swift` to regenerate `Resources/AppIcon.icns`.

## How it works

| Piece | File | Mechanism |
|---|---|---|
| Stay awake | `PowerManager.swift` | IOKit assertion `PreventUserIdleDisplaySleep` |
| Sleep | `PowerManager.swift` | `pmset sleepnow` (system sleep) or `pmset displaysleepnow` (screen off) |
| Pause media | `MediaController.swift` | MediaRemote "pause" to the Now Playing app + AppleScript `pause` to Music, Spotify, TV, QuickTime, VLC if running |
| Timer & UI | `SleepTimer.swift`, `AutoSleepApp.swift` | SwiftUI `MenuBarExtra` |

The first time media is paused, macOS asks for permission to control each
scriptable player (System Settings → Privacy & Security → Automation).

## Limitations

- MediaRemote only pauses the app that owns the system "Now Playing" session;
  other browser tabs still playing are not paused (they are silenced anyway when
  the Mac sleeps).
- If you wake the Mac after the deadline passed, the timer simply stops.
