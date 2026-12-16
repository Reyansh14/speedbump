import Foundation

/// Every behavioural knob lives here. Want the app to act differently? Change a number in this file.
enum Config {
    // MARK: Unlocking (the "speedbump")

    /// How long a temporary unlock can be, in minutes. These are the buttons on the unlock screen.
    static let unlockDurations: [Int] = [2, 5, 10, 15]

    /// Wait before the first unlock of the day, in seconds.
    static let baseWaitSeconds: Double = 10
    /// Each later unlock today waits this many times longer than the one before.
    static let waitGrowth: Double = 1.6
    /// Never wait longer than this, in seconds.
    static let maxWaitSeconds: Double = 180

    /// Leaving the app during the countdown sends you back to the start.
    static let resetCountdownWhenBackgrounded = true

    /// You must type why you're unlocking before you can continue.
    static let requireIntention = true
    static let minIntentionLength = 3

    static func waitSeconds(unlocksToday: Int) -> Int {
        let raw = baseWaitSeconds * pow(waitGrowth, Double(unlocksToday))
        return Int(min(raw, maxWaitSeconds).rounded())
    }

    // MARK: Lock-in (hard mode: no unlocks at all until it ends)

    static let lockInDurations: [Int] = [25, 50, 90, 180]

    // MARK: Shield copy

    static let shieldTitle = "Speedbump"
    /// One of these is chosen at random each time the shield is shown.
    static let shieldNudges: [String] = [
        "Is this what you meant to do?",
        "You opened your phone for a reason. Was it this?",
        "Close it and go build the thing.",
        "Bored is fine. Bored is where ideas come from.",
    ]
    static let shieldCloseLabel = "Close"
    static let shieldUnlockLabel = "I actually need it"

    // MARK: Plumbing (must match project.yml)

    static let appGroupID = "group.com.reyansh14.speedbump"
    static let urlScheme = "speedbump"

    /// iOS rejects DeviceActivity schedules shorter than this. Short unlocks work around it in `Scheduler`.
    static let minScheduleMinutes: Double = 15
}
