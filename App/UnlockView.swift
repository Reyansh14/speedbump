import SwiftUI

/// The speedbump: say why, wait (longer each time today), then pick how long.
struct UnlockView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    @State private var intention = ""
    @State private var waitStart: Date?
    @State private var waitTotal = 0
    @FocusState private var fieldFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 24) {
                if model.isLockedIn {
                    lockedIn
                } else if let waitStart {
                    TimelineView(.periodic(from: .now, by: 0.2)) { ctx in
                        let remaining = Double(waitTotal) - ctx.date.timeIntervalSince(waitStart)
                        if remaining > 0 { waiting(remaining: remaining) } else { chooseDuration }
                    }
                } else {
                    intentionStep
                }
                Spacer()
            }
            .padding(24)
            .navigationTitle("Unlock")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Never mind") { dismiss() } }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            // Leaving the app during the wait sends you back to the start.
            if phase == .background, Config.resetCountdownWhenBackgrounded, let start = waitStart,
               Date().timeIntervalSince(start) < Double(waitTotal) {
                waitStart = nil
            }
        }
    }

    private var lockedIn: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("You're locked in.").font(.title.bold())
            if let l = model.lockedInUntil {
                Text("No unlocks until \(l.formatted(date: .omitted, time: .shortened)). Past you decided this, and past you was right.")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var intentionStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("What do you need it for?").font(.title2.bold())
            TextField("e.g. reply to Sam's DM", text: $intention, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .focused($fieldFocused)
                .onAppear { fieldFocused = true }
            Text("Unlock #\(model.todayLog.count + 1) today. It costs \(model.nextWaitSeconds)s of waiting, and the app has to stay open.")
                .font(.footnote).foregroundStyle(.secondary)
            Button {
                fieldFocused = false
                waitTotal = model.nextWaitSeconds
                waitStart = Date()
            } label: {
                Text("Start the wait").frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(.black)
            .disabled(Config.requireIntention && intention.trimmingCharacters(in: .whitespacesAndNewlines).count < Config.minIntentionLength)
        }
    }

    private func waiting(remaining: Double) -> some View {
        VStack(spacing: 20) {
            ZStack {
                Circle().stroke(.quaternary, lineWidth: 10)
                Circle()
                    .trim(from: 0, to: max(0, remaining / Double(max(waitTotal, 1))))
                    .stroke(.tint, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int(remaining.rounded(.up)))")
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .monospacedDigit()
            }
            .frame(width: 200, height: 200)
            .frame(maxWidth: .infinity)
            Text("“\(intention)”").font(.headline).multilineTextAlignment(.center).frame(maxWidth: .infinity)
            Text("Still want it? Closing the app starts the wait over.")
                .font(.footnote).foregroundStyle(.secondary).frame(maxWidth: .infinity)
        }
    }

    private var chooseDuration: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("How long?").font(.title2.bold())
            ForEach(Config.unlockDurations, id: \.self) { m in
                Button {
                    model.unlock(minutes: m, intention: intention.trimmingCharacters(in: .whitespacesAndNewlines))
                    dismiss()
                } label: {
                    Text(durationText(m)).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.bordered)
            }
            Button("Actually, I'm good") { dismiss() }
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
        }
    }
}
