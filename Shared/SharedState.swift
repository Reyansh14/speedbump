import Foundation
import FamilyControls

/// One unlock, kept so you can look back at why you unlocked.
struct UnlockEvent: Codable, Identifiable, Hashable {
    var id = UUID()
    var date: Date
    var minutes: Int
    var intention: String
}

/// State shared between the app and its extensions through the App Group's UserDefaults.
/// Extensions are separate processes, so every read goes back to disk; nothing is cached.
final class SharedState {
    static let shared = SharedState()

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private enum Key {
        static let selection = "selection"
        static let unlockedUntil = "unlockedUntil"
        static let lockedInUntil = "lockedInUntil"
        static let unlockLog = "unlockLog"
        static let shieldEnabled = "shieldEnabled"
    }

    private init() {
        // A missing App Group makes this fall back to standard defaults, so the app still runs (on the Simulator, say).
        defaults = UserDefaults(suiteName: Config.appGroupID) ?? .standard
    }

    // MARK: What to block

    var selection: FamilyActivitySelection {
        get {
            guard let data = defaults.data(forKey: Key.selection),
                  let value = try? decoder.decode(FamilyActivitySelection.self, from: data)
            else { return FamilyActivitySelection() }
            return value
        }
        set { defaults.set(try? encoder.encode(newValue), forKey: Key.selection) }
    }

    var hasSelection: Bool {
        let s = selection
        return !(s.applicationTokens.isEmpty && s.categoryTokens.isEmpty && s.webDomainTokens.isEmpty)
    }

    /// Master switch. Off means nothing is ever shielded.
    var shieldEnabled: Bool {
        get { defaults.object(forKey: Key.shieldEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.shieldEnabled) }
    }

    // MARK: Temporary unlock / lock-in

    var unlockedUntil: Date? {
        get { defaults.object(forKey: Key.unlockedUntil) as? Date }
        set { defaults.set(newValue, forKey: Key.unlockedUntil) }
    }

    var lockedInUntil: Date? {
        get { defaults.object(forKey: Key.lockedInUntil) as? Date }
        set { defaults.set(newValue, forKey: Key.lockedInUntil) }
    }

    var isUnlockedNow: Bool { (unlockedUntil ?? .distantPast) > Date() }
    var isLockedInNow: Bool { (lockedInUntil ?? .distantPast) > Date() }

    // MARK: History

    var unlockLog: [UnlockEvent] {
        get {
            guard let data = defaults.data(forKey: Key.unlockLog),
                  let value = try? decoder.decode([UnlockEvent].self, from: data)
            else { return [] }
            return value
        }
        set { defaults.set(try? encoder.encode(Array(newValue.suffix(500))), forKey: Key.unlockLog) }
    }

    var unlocksToday: [UnlockEvent] {
        unlockLog.filter { Calendar.current.isDateInToday($0.date) }
    }

    func recordUnlock(minutes: Int, intention: String) {
        var log = unlockLog
        log.append(UnlockEvent(date: Date(), minutes: minutes, intention: intention))
        unlockLog = log
    }
}
