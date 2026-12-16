import SwiftUI
import UserNotifications

@main
struct SpeedbumpApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var model = AppModel.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .preferredColorScheme(.dark)
                .tint(Color(red: 1.0, green: 0.78, blue: 0.2))
                .onOpenURL { url in
                    if url.scheme == Config.urlScheme, url.host == Notifier.unlockRoute { model.showUnlock = true }
                }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.refresh(heal: true) }
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    // Tapping the notification that the shield's unlock button posted opens the unlock screen.
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        if response.notification.request.content.userInfo[Notifier.routeKey] as? String == Notifier.unlockRoute {
            await MainActor.run { AppModel.shared.showUnlock = true }
        }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner]
    }
}
