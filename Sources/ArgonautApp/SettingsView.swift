import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Settings: which phrases file to read, which hotkey opens the panel, and whether the app opens at login.
struct SettingsView: View {
    /// Settings' behavior, which holds what Settings shows and decides what each choice does.
    let viewModel: SettingsViewModel

    var body: some View {
        let state = viewModel.state
        Form {
            Section("Phrases file") {
                Text(state.filePath)
                    .textSelection(.enabled)
                    .truncationMode(.middle)
                HStack {
                    Button("Choose…") { chooseFile(from: state.fileFolder) }
                    Button("Show in Finder") {
                        viewModel.didTapShowInFinder()
                    }
                    Button("Use Standard File") {
                        viewModel.didTapUseStandardFile()
                    }
                    .disabled(state.isStandardFile)
                }
            }
            Section("Hotkey") {
                Picker(
                    "Open Argonaut with",
                    selection: Binding(get: { state.hotKey }, set: { viewModel.didChooseHotKey($0) })
                ) {
                    ForEach(state.hotKeyOptions) { option in
                        Text(option.label).tag(option.id)
                    }
                }
                if state.showsSpotlightNote {
                    // macOS gives a system shortcut its keys without telling the app that registered them too.
                    Text(
                        "Spotlight keeps ⌘Space unless you turn off Show Spotlight search in System Settings → "
                            + "Keyboard → Keyboard Shortcuts → Spotlight."
                    )
                    .font(.callout)
                    .foregroundStyle(.secondary)
                }
                if let problem = state.hotKeyProblem {
                    Text(problem)
                        .foregroundStyle(.red)
                }
            }
            Section("Startup") {
                Toggle(
                    "Open at login",
                    isOn: Binding(get: { state.opensAtLogin }, set: { viewModel.didToggleOpenAtLogin($0) })
                )
                .disabled(!state.canOpenAtLogin)
                if let note = state.loginNote {
                    Text(note)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .onAppear {
            viewModel.didAppear()
        }
    }

    /// Asks for a phrases file and hands the choice to the view model.
    ///
    /// - Parameter folder: The folder the panel opens in.
    private func chooseFile(from folder: URL) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "toml") ?? .plainText]
        panel.directoryURL = folder
        panel.prompt = "Use"
        guard panel.runModal() == .OK, let file = panel.url else { return }
        viewModel.didChooseFile(file)
    }
}
