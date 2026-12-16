import Foundation
import FamilyControls
import SwiftUI

/// The app's view of `SharedState`. Extensions write to the same store, so it re-reads on every refresh.
@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()

    @Published var selection = FamilyActivitySelection()
    @Published var shieldEnabled = true
    @Published var unlockedUntil: Date?
    @Published var lockedInUntil: Date?
    @Published var todayLog: [UnlockEvent] = []
    @Published var showUnlock = false
    @Published var errorMessage: String?

    private let state = SharedState.shared
    private var ticker: Timer?

    private init() {
        refresh(heal: true)
        // The status countdowns need a refresh every few seconds.
        ticker = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in
            Task { @MainActor in AppModel.shared.refresh(heal: true) }
        }
    }

    var isUnlocked: Bool { (unlockedUntil ?? .distantPast) > Date() }
    var isLockedIn: Bool { (lockedInUntil ?? .distantPast) > Date() }
    var nextWaitSeconds: Int { Config.waitSeconds(unlocksToday: todayLog.count) }
    var hasSelection: Bool {
        !(selection.applicationTokens.isEmpty && selection.categoryTokens.isEmpty && selection.webDomainTokens.isEmpty)
    }

    /// Re-reads shared state. With `heal`, it also clears an unlock or lock-in that has ended and puts the shield back.
    /// That covers a monitor extension that failed to run.
    func refresh(heal: Bool = false) {
        if heal {
            if let u = state.unlockedUntil, u <= Date() { state.unlockedUntil = nil }
            if let l = state.lockedInUntil, l <= Date() { state.lockedInUntil = nil }
            Blocker.sync()
        }
        selection = state.selection
        shieldEnabled = state.shieldEnabled
        unlockedUntil = state.unlockedUntil
        lockedInUntil = state.lockedInUntil
        todayLog = state.unlocksToday.reversed()
    }

    func setSelection(_ newValue: FamilyActivitySelection) {
        state.selection = newValue
        Blocker.sync()
        refresh()
    }

    func setShieldEnabled(_ on: Bool) {
        if !on && isLockedIn { errorMessage = "You're locked in. Blocking stays on until it ends."; refresh(); return }
        state.shieldEnabled = on
        Blocker.sync()
        refresh()
    }

    func unlock(minutes: Int, intention: String) {
        do { try Scheduler.unlock(minutes: minutes, intention: intention) }
        catch { errorMessage = error.localizedDescription }
        refresh()
    }

    func relock() {
        Scheduler.relock()
        refresh()
    }

    func lockIn(minutes: Int) {
        do { try Scheduler.lockIn(minutes: minutes) }
        catch { errorMessage = error.localizedDescription }
        refresh()
    }
}
