import SwiftUI
import FamilyControls
import UserNotifications

struct RootView: View {
    @ObservedObject private var auth = AuthorizationCenter.shared

    var body: some View {
        if auth.authorizationStatus == .approved {
            HomeView()
        } else {
            OnboardingView()
        }
    }
}

struct OnboardingView: View {
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Spacer()
            Image(systemName: "road.lanes")
                .font(.system(size: 56))
                .foregroundStyle(.tint)
            Text("Speedbump")
                .font(.largeTitle.bold())
            Text("Distracting apps stay blocked. You can still get in, but every unlock makes you wait, and each one today waits longer than the last.")
                .foregroundStyle(.secondary)
            Text("It needs Screen Time access to block apps, and notifications so the unlock button on a blocked app can bring you here.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            if let error { Text(error).font(.footnote).foregroundStyle(.red) }
            Spacer()
            Button {
                Task { await authorize() }
            } label: {
                Text("Allow Screen Time access").frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(.black)
        }
        .padding(28)
    }

    private func authorize() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        } catch {
            self.error = "Screen Time access failed: \(error.localizedDescription)"
        }
    }
}
