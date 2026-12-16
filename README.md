# Speedbump

A personal, lightweight Opal-style app blocker for iPhone. Distracting apps are **always** shielded. You can
still get in, but only by going over a speedbump:

1. Tap **"I actually need it"** on the shield. A notification appears; tap it.
2. Type what you need the app for.
3. Wait. The first unlock of the day costs 10s, and each one after that waits 1.6× longer (up to 3 min).
   Leaving the app restarts the wait.
4. Pick 2, 5, 10 or 15 minutes. When the time is up, the shield comes back by itself.

**Lock in** is hard mode: no unlocks at all for 25 min to 3 h.

There are no rules or schedules to configure. Every knob is in [`Shared/Config.swift`](Shared/Config.swift):
change a number, push, and a new build lands on your phone.

## How it works

| Piece | What it does |
|---|---|
| `App/` | SwiftUI app: block-list picker, unlock flow, lock-in, today's unlock log |
| `Shared/` | Compiled into every target: config, App Group state, shield control, schedules |
| `Extensions/Shield` | `ShieldConfigurationDataSource`, which draws the block screen |
| `Extensions/ShieldAction` | `ShieldActionDelegate`; the unlock button posts a notification that opens the app |
| `Extensions/Monitor` | `DeviceActivityMonitor`, which re-applies the shield when an unlock window ends, even if the app is killed |

The app and its extensions share state through the App Group `group.com.reyansh14.speedbump` and
one named `ManagedSettingsStore`.

## Building

The Xcode project is generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```sh
brew install xcodegen
xcodegen generate && open Speedbump.xcodeproj
```

- **On your Mac (first install):** set your team in Signing & Capabilities for all 4 targets, or set
  `DEVELOPMENT_TEAM` in `project.yml`. Then run on your iPhone. Family Controls (Development) works right away
  for builds installed from Xcode.
- **From CI → TestFlight (the phone-only loop):** see the header of `.github/workflows/testflight.yml`.
  This needs Apple to approve the **Family Controls (Distribution)** entitlement for your team.
  [Request it here](https://developer.apple.com/contact/request/family-controls-distribution).
- **Compile check:** `.github/workflows/build.yml` runs on every push. It needs no secrets.
