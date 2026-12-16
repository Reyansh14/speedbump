import SwiftUI
import FamilyControls

struct HomeView: View {
    @EnvironmentObject private var model: AppModel
    @State private var showPicker = false
    @State private var pickerSelection = FamilyActivitySelection()

    var body: some View {
        NavigationStack {
            List {
                statusSection
                actionsSection
                blockListSection
                todaySection
            }
            .navigationTitle("Speedbump")
            .familyActivityPicker(isPresented: $showPicker, selection: $pickerSelection)
            .onChange(of: showPicker) { _, open in
                // Save once the picker closes, not on every tap inside it.
                if !open { model.setSelection(pickerSelection) }
            }
            .sheet(isPresented: $model.showUnlock) {
                UnlockView().environmentObject(model)
            }
            .alert("Heads up", isPresented: Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(model.errorMessage ?? "")
            }
        }
    }

    // MARK: Sections

    private var statusSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 6) {
                Text(statusTitle).font(.title2.bold())
                Text(statusDetail).foregroundStyle(.secondary)
            }
            .padding(.vertical, 6)
            if model.isUnlocked && !model.isLockedIn {
                Button("Lock it back up now") { model.relock() }
            }
        }
    }

    private var actionsSection: some View {
        Section {
            Button {
                model.showUnlock = true
            } label: {
                Label("Unlock for a few minutes…", systemImage: "lock.open")
            }
            .disabled(!model.hasSelection || model.isLockedIn || !model.shieldEnabled)

            Menu {
                ForEach(Config.lockInDurations, id: \.self) { m in
                    Button(durationText(m)) { model.lockIn(minutes: m) }
                }
            } label: {
                Label("Lock in (no unlocks)…", systemImage: "lock.fill")
            }
            .disabled(!model.hasSelection)
        } footer: {
            Text("Next unlock costs \(model.nextWaitSeconds)s of waiting. The wait grows with each unlock and resets at midnight.")
        }
    }

    private var blockListSection: some View {
        Section("Blocked") {
            Button {
                pickerSelection = model.selection
                showPicker = true
            } label: {
                Label(model.hasSelection ? "Edit block list" : "Choose apps to block", systemImage: "square.grid.2x2")
            }
            .disabled(model.isLockedIn)

            if model.hasSelection {
                tokenRow
            }

            Toggle("Blocking on", isOn: Binding(get: { model.shieldEnabled }, set: { model.setShieldEnabled($0) }))
        }
    }

    private var tokenRow: some View {
        let s = model.selection
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(Array(s.categoryTokens), id: \.self) { Label($0).labelStyle(.iconOnly) }
                ForEach(Array(s.applicationTokens), id: \.self) { Label($0).labelStyle(.iconOnly) }
                ForEach(Array(s.webDomainTokens), id: \.self) { Label($0).labelStyle(.iconOnly) }
            }
            .font(.title)
            .padding(.vertical, 4)
        }
    }

    private var todaySection: some View {
        Section("Today · \(model.todayLog.count) unlock\(model.todayLog.count == 1 ? "" : "s")") {
            if model.todayLog.isEmpty {
                Text("No unlocks yet.").foregroundStyle(.secondary)
            }
            ForEach(model.todayLog) { e in
                VStack(alignment: .leading, spacing: 2) {
                    Text(e.intention.isEmpty ? "No reason given" : e.intention)
                    Text("\(e.date.formatted(date: .omitted, time: .shortened)) · \(e.minutes) min")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: Copy

    private var statusTitle: String {
        if !model.hasSelection { return "Nothing blocked yet" }
        if !model.shieldEnabled { return "Blocking is off" }
        if model.isLockedIn { return "Locked in" }
        if model.isUnlocked { return "Unlocked" }
        return "Blocking"
    }

    private var statusDetail: String {
        let s = model.selection
        if !model.hasSelection { return "Choose the apps that eat your time." }
        if !model.shieldEnabled { return "Your block list is saved, but nothing is blocked." }
        if model.isLockedIn, let l = model.lockedInUntil { return "No unlocks until \(l.formatted(date: .omitted, time: .shortened))." }
        if model.isUnlocked, let u = model.unlockedUntil { return "Re-locks at \(u.formatted(date: .omitted, time: .shortened))." }
        return "\(s.applicationTokens.count) apps · \(s.categoryTokens.count) categories · \(s.webDomainTokens.count) sites"
    }
}

func durationText(_ minutes: Int) -> String {
    minutes < 60 ? "\(minutes) min" : (minutes % 60 == 0 ? "\(minutes / 60) h" : "\(minutes / 60) h \(minutes % 60) min")
}
