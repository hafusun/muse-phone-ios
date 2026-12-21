import SwiftUI

/// Muse Phone home: phone setup (pairing + local VPN), API settings, and
/// the task panel. No account sign-in; the model is whichever
/// OpenAI-compatible endpoint the user configures.
struct MuseHome: View {
    @State private var model = ProbeModel()
    @State private var setup = false
    @State private var reconnecting = false
    @State private var problem = ""
    @State private var settings = MuseAPISettings.load()
    @State private var savedNote = ""
    @AppStorage("glide.connectedOnce") private var returning = false
    @Environment(\.scenePhase) private var phase

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    connectionCard
                    GlidePanel(model: model)
                    settingsCard
                    safetyNote
                }
                .padding(20)
            }
            .navigationTitle("Muse Phone")
            .sheet(isPresented: $setup) {
                NavigationStack { PhoneSetup(model: model) }
            }
            .onChange(of: phase) { _, phase in
                model.sceneChanged(isBackground: phase == .background)
            }
            .onChange(of: SkydiveLaunch.shared.pending, initial: true) { _, _ in
                _ = SkydiveLaunch.shared.consume()
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Talk to your iPhone")
                .font(.largeTitle.bold()).tracking(-0.8)
            Text("Give an instruction, switch to the target app, and the model you configure operates it from screenshots — one tap, swipe, or typing action at a time.")
                .foregroundStyle(.secondary)
        }
    }

    private var connectionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(model.phoneReady ? "iPhone connected" : "iPhone not connected",
                  systemImage: model.phoneReady ? "checkmark.circle.fill" : "iphone.slash")
                .font(.headline)
                .foregroundStyle(model.phoneReady ? .green : .primary)
            if !model.message.isEmpty {
                Text(model.message).font(.subheadline).foregroundStyle(.secondary)
            }
            if !problem.isEmpty {
                Text(problem).font(.subheadline).foregroundStyle(.red)
            }
            HStack(spacing: 12) {
                Button {
                    setup = true
                } label: {
                    Label(returning ? "Phone setup" : "Set up phone control",
                          systemImage: "iphone")
                }.buttonStyle(.borderedProminent)
                if returning && !model.phoneReady {
                    Button {
                        reconnect()
                    } label: {
                        if reconnecting { ProgressView() }
                        else { Label("Reconnect", systemImage: "arrow.clockwise") }
                    }.buttonStyle(.bordered).disabled(reconnecting)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.blue.opacity(0.07), in: RoundedRectangle(cornerRadius: 22))
    }

    private var settingsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("API settings").font(.title2.bold())
            MuseSettingsFields(settings: $settings)
            HStack(spacing: 12) {
                Button("Save settings") {
                    settings.save()
                    savedNote = "Saved. The API key is in the Keychain."
                }.buttonStyle(.borderedProminent)
                if !savedNote.isEmpty {
                    Text(savedNote).font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 22))
        .onAppear { settings = MuseAPISettings.load() }
    }

    private var safetyNote: some View {
        Text("Screenshots and your instruction go only to the endpoint above. The agent is instructed never to send, purchase, delete, or handle secrets, but taps can still miss — supervise every run and return here to stop. iOS may suspend long background runs.")
            .font(.footnote).foregroundStyle(.secondary)
    }

    private func reconnect() {
        reconnecting = true
        problem = ""
        Task { @MainActor in
            defer { reconnecting = false }
            do {
                try await model.restorePhone()
            } catch {
                problem = "Couldn’t reconnect. Open Phone setup and try again."
            }
        }
    }
}
