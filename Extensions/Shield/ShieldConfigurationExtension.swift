import ManagedSettings
import ManagedSettingsUI
import UIKit

/// Draws the screen shown over a blocked app or site.
final class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        make(target: application.localizedDisplayName)
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        make(target: application.localizedDisplayName ?? category.localizedDisplayName)
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        make(target: webDomain.domain)
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        make(target: webDomain.domain ?? category.localizedDisplayName)
    }

    private func make(target: String?) -> ShieldConfiguration {
        let state = SharedState.shared
        let lockedIn = state.isLockedInNow
        let unlocks = state.unlocksToday.count

        var lines: [String] = [Config.shieldNudges.randomElement() ?? ""]
        if lockedIn, let until = state.lockedInUntil {
            lines.append("Locked in until \(until.formatted(date: .omitted, time: .shortened)).")
        } else {
            let wait = Config.waitSeconds(unlocksToday: unlocks)
            lines.append("Unlocks today: \(unlocks). The next one costs \(wait)s.")
        }

        let ink = UIColor(white: 0.95, alpha: 1)
        return ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterialDark,
            backgroundColor: UIColor(red: 0.07, green: 0.07, blue: 0.09, alpha: 0.92),
            icon: UIImage(systemName: "road.lanes"),
            title: ShieldConfiguration.Label(text: target.map { "\($0) is behind a speedbump" } ?? Config.shieldTitle, color: ink),
            subtitle: ShieldConfiguration.Label(text: lines.joined(separator: "\n\n"), color: ink.withAlphaComponent(0.7)),
            primaryButtonLabel: ShieldConfiguration.Label(text: Config.shieldCloseLabel, color: .black),
            primaryButtonBackgroundColor: UIColor(red: 1.0, green: 0.78, blue: 0.2, alpha: 1),
            secondaryButtonLabel: lockedIn ? nil : ShieldConfiguration.Label(text: Config.shieldUnlockLabel, color: ink.withAlphaComponent(0.6))
        )
    }
}
