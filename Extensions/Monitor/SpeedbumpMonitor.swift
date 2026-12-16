import DeviceActivity
import Foundation

/// iOS starts this process in the background when a schedule starts or ends, even if the app isn't running.
/// Memory is tight (about 6 MB), so it only touches UserDefaults and ManagedSettings.
final class SpeedbumpMonitor: DeviceActivityMonitor {
    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        let state = SharedState.shared

        switch activity {
        case .unlockWindow:
            // Ending a window early (stopMonitoring before a new unlock) can fire this late.
            // Don't cut short an unlock that is still running.
            if let until = state.unlockedUntil, until.timeIntervalSinceNow > 5 { return }
            state.unlockedUntil = nil
        case .lockIn:
            if let until = state.lockedInUntil, until.timeIntervalSinceNow > 5 { return }
            state.lockedInUntil = nil
        default:
            break
        }
        Blocker.sync()
    }
}
