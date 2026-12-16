import Foundation
import UserNotifications

/// A shield can't open the app, so the unlock button posts a notification that does.
enum Notifier {
    static let routeKey = "route"
    static let unlockRoute = "unlock"

    static func postUnlockPrompt() {
        let content = UNMutableNotificationContent()
        let state = SharedState.shared
        if state.isLockedInNow, let until = state.lockedInUntil {
            content.title = "You're locked in"
            content.body = "No unlocks until \(until.formatted(date: .omitted, time: .shortened)). You chose this."
        } else {
            let wait = Config.waitSeconds(unlocksToday: state.unlocksToday.count)
            content.title = "Tap to unlock"
            content.body = "This one costs \(wait)s of waiting. Still worth it?"
            content.userInfo = [routeKey: unlockRoute]
        }
        content.sound = nil
        content.interruptionLevel = .active

        let request = UNNotificationRequest(identifier: "speedbump.unlock", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
