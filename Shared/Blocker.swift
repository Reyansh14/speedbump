import Foundation
import ManagedSettings
import DeviceActivity

extension ManagedSettingsStore.Name {
    /// The app and every extension use this one store, so any of them can raise or lower the shield.
    static let speedbump = Self("speedbump")
}

extension DeviceActivityName {
    /// Schedule whose end re-applies the shield after a temporary unlock.
    static let unlockWindow = Self("speedbump.unlockWindow")
    /// Schedule whose end clears lock-in.
    static let lockIn = Self("speedbump.lockIn")
}

/// Raises and lowers the shield. Safe to call from the app or any extension.
enum Blocker {
    static var store: ManagedSettingsStore { ManagedSettingsStore(named: .speedbump) }

    /// Makes the shield match the shared state: on unless blocking is off, nothing is selected, or an unlock is running.
    static func sync() {
        let state = SharedState.shared
        let shouldShield = state.shieldEnabled
            && state.hasSelection
            && (state.isLockedInNow || !state.isUnlockedNow)
        shouldShield ? shieldOn() : shieldOff()
    }

    static func shieldOn() {
        let selection = SharedState.shared.selection
        let store = self.store
        store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
        store.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
        if selection.categoryTokens.isEmpty {
            store.shield.applicationCategories = nil
            store.shield.webDomainCategories = nil
        } else {
            store.shield.applicationCategories = .specific(selection.categoryTokens, except: [])
            store.shield.webDomainCategories = .specific(selection.categoryTokens, except: [])
        }
    }

    static func shieldOff() {
        store.clearAllSettings()
    }
}

/// Starts the DeviceActivity schedules that bring the shield back when an unlock ends.
enum Scheduler {
    enum UnlockError: LocalizedError {
        case lockedIn(until: Date)
        var errorDescription: String? {
            switch self {
            case .lockedIn(let until):
                return "Locked in until \(until.formatted(date: .omitted, time: .shortened))."
            }
        }
    }

    private static let center = DeviceActivityCenter()

    /// Lowers the shield for `minutes`. The monitor extension raises it again when the schedule ends.
    static func unlock(minutes: Int, intention: String) throws {
        let state = SharedState.shared
        if state.isLockedInNow, let until = state.lockedInUntil { throw UnlockError.lockedIn(until: until) }

        let end = Date().addingTimeInterval(Double(minutes) * 60)
        try startWindow(.unlockWindow, endingAt: end)

        state.unlockedUntil = end
        state.recordUnlock(minutes: minutes, intention: intention)
        Blocker.sync()
    }

    /// Ends an unlock early.
    static func relock() {
        center.stopMonitoring([.unlockWindow])
        SharedState.shared.unlockedUntil = nil
        Blocker.sync()
    }

    /// Hard mode: shield on, no unlocks, until `minutes` from now.
    static func lockIn(minutes: Int) throws {
        let state = SharedState.shared
        let end = Date().addingTimeInterval(Double(minutes) * 60)
        try startWindow(.lockIn, endingAt: end)
        center.stopMonitoring([.unlockWindow])
        state.unlockedUntil = nil
        state.lockedInUntil = max(end, state.lockedInUntil ?? .distantPast)
        Blocker.sync()
    }

    /// iOS rejects schedules shorter than 15 minutes, so a shorter window starts in the past.
    /// The schedule still lasts 15 minutes or more, and `intervalDidEnd` fires at `end`.
    private static func startWindow(_ name: DeviceActivityName, endingAt end: Date) throws {
        let minLength = (Config.minScheduleMinutes + 1) * 60
        let start = min(Date(), end.addingTimeInterval(-minLength))
        let parts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        let calendar = Calendar.current
        let schedule = DeviceActivitySchedule(
            intervalStart: calendar.dateComponents(parts, from: start),
            intervalEnd: calendar.dateComponents(parts, from: end),
            repeats: false
        )
        center.stopMonitoring([name])
        try center.startMonitoring(name, during: schedule)
    }
}
