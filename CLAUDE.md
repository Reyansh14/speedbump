# Notes for coding agents

The owner usually asks for changes from their phone and installs builds through TestFlight. Optimize for
changes that are small, safe, and compile the first time.

- **You probably can't compile locally.** iOS SDKs only exist on macOS. After pushing, check the `Build` workflow
  (`gh run watch` or the Actions tab). A red build means a broken phone loop, so fix it before calling the work done.
- **Behaviour tweaks go in `Shared/Config.swift`.** Prefer adding a knob there over hard-coding values.
- **The project file is generated.** Edit `project.yml`, never `*.xcodeproj`. New files under `App/`, `Shared/` or
  `Extensions/*` are picked up automatically.
- **Extensions are separate processes.** Share state only through `SharedState` (App Group UserDefaults) and the
  `ManagedSettingsStore(named: .speedbump)`. Never cache shared state in memory across calls.
- **The Monitor extension has about 6 MB of memory.** No SwiftUI and no heavy work in it.
- **DeviceActivity schedules must be at least 15 min long.** `Scheduler.startWindow` handles this by starting
  shorter windows in the past. Keep that workaround.
- **Shields can't open the app.** The only bridge is a local notification (`Notifier`) or the user opening the app.
- **New targets or extensions** need the `com.apple.developer.family-controls` entitlement and the App Group, both
  set in `project.yml`. They also need the Family Controls Distribution approval for their bundle ID to reach TestFlight.
- **Commits:** imperative subject line; bump `MARKETING_VERSION` in `project.yml` for user-visible changes.
  CI sets the build number.
