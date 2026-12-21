import SwiftUI
import CellUse

/// Task entry panel: Local AI (on-device Apple Intelligence + OCR, no API
/// key) or the vision agent backed by the user's OpenAI-compatible API.
struct GlidePanel: View {
    let model: ProbeModel
    @State private var vision = false
    @State private var command = ""
    @State private var settings = MuseAPISettings.load()
    @State private var confirm = false
    @FocusState private var editing: Bool

    private var localStatus: LocalAIStatus { LocalAIStatus.current }
    private var isOneShot: Bool {
        GlideCommand.local(command) != nil || GlideCommand.positionTap(command) != nil || LabelAgent.label(command) != nil
    }
    private var canStart: Bool {
        guard model.canArmControlDemo,
              !command.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { return false }
        return vision ? settings.isUsable : (isOneShot || localStatus.isAvailable)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker("Control mode", selection: $vision) {
                Text("Local AI").tag(false)
                Text("AI (API)").tag(true)
            }.pickerStyle(.segmented)
            Text("What should I do?").font(.title2.bold())
            TextField(vision ? "e.g. Open Settings and turn on Wi-Fi"
                             : "e.g. 設定を開いてWi-Fiをオンにして",
                      text: $command, axis: .vertical)
                .lineLimit(1...4).focused($editing).textFieldStyle(.roundedBorder)
            if vision {
                MuseSettingsFields(settings: $settings)
                Text("Each step sends your command and a full screenshot to \(settings.baseURL). Up to \(settings.maxActions) actions. API charges may apply. Taps can miss; supervise the run.")
                    .font(.footnote).foregroundStyle(.secondary)
            } else {
                localSection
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
                .disabled(!canStart)
                if !model.canArmControlDemo { Text("Return to phone setup to connect.").foregroundStyle(.secondary) }
                if vision && !settings.isUsable {
                    Text("Enter a base URL, model, and API key to enable AI (API) mode.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .font(.subheadline)
        .padding().background(.indigo.opacity(0.07), in: RoundedRectangle(cornerRadius: 22))
        .confirmationDialog(confirmTitle, isPresented: $confirm, titleVisibility: .visible) {
            Button("Start and switch apps") {
                settings.save()
                model.armTask(goal: command,
                              settings: vision ? settings : nil,
                              maxActions: settings.maxActions)
            }
        }
        .onAppear { settings = MuseAPISettings.load() }
    }

    private var confirmTitle: String {
        if vision {
            return "Send screenshots to your API provider and allow up to \(settings.maxActions) actions?"
        }
        return isOneShot
            ? "Allow one action in the next app?"
            : "Let Local AI operate the next app for up to \(settings.maxActions) actions? Everything stays on this iPhone."
    }

    @ViewBuilder
    private var localSection: some View {
        switch localStatus {
        case .available:
            Label("Apple Intelligence ready — runs fully on this iPhone, no API key.",
                  systemImage: "checkmark.circle.fill")
                .font(.footnote).foregroundStyle(.green)
            Text("Describe the task in your own words. Local AI reads the screen text (OCR) and taps, scrolls, or types one step at a time, up to \(settings.maxActions) actions. Icon-only buttons are tapped by position (e.g. 右下のプラスボタンを押して). Screenshots never leave the phone.")
                .font(.footnote).foregroundStyle(.secondary)
        case .unavailable(let reason):
            Label(reason, systemImage: "exclamationmark.triangle.fill")
                .font(.footnote).foregroundStyle(.orange)
        }
        Stepper("Max actions: \(settings.maxActions)",
                value: $settings.maxActions, in: 1...100)
        HStack {
            ForEach(["下にスクロール", "一般をタップ", "Helloと入力"], id: \.self) { sample in
                Button(sample) { command = sample }.buttonStyle(.bordered).controlSize(.small)
            }
        }
        Text("One-shot commands also work: 下にスクロール / 左にスワイプ / 〜をタップ / 右下のプラスボタンを押して / 〜と入力 (ASCII, max 32 chars), or Scroll down / Tap General / Type Hello.")
            .font(.footnote).foregroundStyle(.secondary)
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
