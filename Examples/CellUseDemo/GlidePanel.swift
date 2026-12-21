import SwiftUI
import CellUse

/// Task entry panel: local one-shot commands, or the vision agent backed by
/// the user's OpenAI-compatible API settings.
struct GlidePanel: View {
    let model: ProbeModel
    @State private var vision = true
    @State private var command = ""
    @State private var settings = MuseAPISettings.load()
    @State private var confirm = false
    @FocusState private var editing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker("Control mode", selection: $vision) {
                Text("Local").tag(false)
                Text("AI (API)").tag(true)
            }.pickerStyle(.segmented)
            Text("What should I do?").font(.title2.bold())
            TextField("Type or dictate a command", text: $command, axis: .vertical)
                .lineLimit(1...4).focused($editing).textFieldStyle(.roundedBorder)
            if vision {
                MuseSettingsFields(settings: $settings)
                Text("Each step sends your command and a full screenshot to \(settings.baseURL). Up to \(settings.maxActions) actions. API charges may apply. Taps can miss; supervise the run.")
                    .font(.footnote).foregroundStyle(.secondary)
            } else {
                HStack {
                    ForEach(["Scroll down", "Tap General", "Type Hello"], id: \.self) { sample in
                        Button(sample) { command = sample }.buttonStyle(.bordered).controlSize(.small)
                    }
                }
                Text("Dictate Scroll up or down, Tap followed by a unique visible label, or Type followed by text. Type accepts up to 32 printable ASCII characters. Screen images stay on this phone in Local mode.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Text("Prepare the target app first. After starting, switch to it within 4 seconds. Return here to stop.")
                .font(.callout.bold())
            if let run = model.agentRun {
                Text("\(run.report.runner.status.rawValue.capitalized) · \(run.report.runner.acceptedInputCount) inputs accepted").bold()
                if let reason = run.report.runner.stopReason { Text(reason) }
                if !model.glideStatus.isEmpty { Text(model.glideStatus) }
                Text("Close this sheet and reconnect to run another task.")
            } else {
                Button {
                    editing = false
                    confirm = true
                } label: {
                    Label("Start task", systemImage: "play.fill").frame(maxWidth: .infinity)
                }.buttonStyle(.borderedProminent).controlSize(.large)
                .disabled(!model.canArmControlDemo || command.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                          || (vision ? !settings.isUsable
                                     : GlideCommand.local(command) == nil && LabelAgent.label(command) == nil))
                if !model.canArmControlDemo { Text("Return to phone setup to connect.").foregroundStyle(.secondary) }
                if vision && !settings.isUsable {
                    Text("Enter a base URL, model, and API key to enable AI mode.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .font(.subheadline)
        .padding().background(.indigo.opacity(0.07), in: RoundedRectangle(cornerRadius: 22))
        .confirmationDialog(vision ? "Send screenshots to your API provider and allow up to \(settings.maxActions) actions?"
                                   : "Allow one action in the next app?",
                            isPresented: $confirm, titleVisibility: .visible) {
            Button("Start and switch apps") {
                if vision { settings.save() }
                model.armTask(goal: command, settings: vision ? settings : nil)
            }
        }
        .onAppear { settings = MuseAPISettings.load() }
    }
}

/// Shared editor for the OpenAI-compatible API settings. Saving is explicit
/// in the parent (Start / Done), so edits here only touch local state.
struct MuseSettingsFields: View {
    @Binding var settings: MuseAPISettings

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            labeled("Base URL") {
                TextField(MuseAPISettings.defaultBaseURL, text: $settings.baseURL)
                    .keyboardType(.URL)
            }
            labeled("Model") {
                TextField(MuseAPISettings.defaultModel, text: $settings.model)
            }
            labeled("API key") {
                SecureField("Stored in Keychain", text: $settings.apiKey)
            }
            Stepper("Max actions: \(settings.maxActions)",
                    value: $settings.maxActions, in: 1...100)
            Text("Any OpenAI-compatible Chat Completions endpoint with vision input works, e.g. Meta Model API (\(MuseAPISettings.defaultBaseURL), \(MuseAPISettings.defaultModel)), OpenAI, or OpenRouter.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private func labeled(_ title: String, @ViewBuilder field: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            field()
                .autocorrectionDisabled().textInputAutocapitalization(.never)
                .textFieldStyle(.roundedBorder).privacySensitive()
        }
    }
}
