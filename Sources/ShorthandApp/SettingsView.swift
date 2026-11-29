import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Settings: which phrases file to read, which hotkey opens the panel, and whether the app opens at login.
struct SettingsView: View {
    /// The app's state.
    let model: AppModel

    var body: some View {
        Form {
            Section("Phrases file") {
                Text((model.library.file.path as NSString).abbreviatingWithTildeInPath)
                    .textSelection(.enabled)
                    .truncationMode(.middle)
                HStack {
                    Button("Choose…", action: chooseFile)
                    Button("Show in Finder") {
                        NSWorkspace.shared.activateFileViewerSelecting([model.library.file])
                    }
                    Button("Use Standard File") {
                        model.library.choose(nil)
                    }
                    .disabled(model.library.isStandardFile)
                }
            }
            Section("Hotkey") {
                Picker("Open Shorthand with", selection: Binding(get: { model.hotKey }, set: { model.choose($0) })) {
                    ForEach(HotKeyChoice.allCases) { choice in
                        Text(choice.label).tag(choice)
                    }
                }
                if model.hotKey == .commandSpace {
                    // macOS gives a system shortcut its keys without telling the app that registered them too.
                    Text(
                        "Spotlight keeps ⌘Space unless you turn off Show Spotlight search in System Settings → "
                            + "Keyboard → Keyboard Shortcuts → Spotlight."
                    )
                    .font(.callout)
                    .foregroundStyle(.secondary)
                }
                if let problem = model.hotKeyProblem {
                    Text(problem)
                        .foregroundStyle(.red)
                }
            }
            Section("Startup") {
                Toggle(
                    "Open at login",
                    isOn: Binding(get: { model.loginItem.isEnabled }, set: { model.loginItem.set($0) })
                )
                .disabled(!model.loginItem.isAvailable)
                if let note = model.loginItem.note {
                    Text(note)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .onAppear {
            // The user may have changed it in System Settings since Settings was last open.
            model.loginItem.refresh()
        }
    }

    /// Asks for a phrases file and switches to it.
    private func chooseFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "toml") ?? .plainText]
        panel.directoryURL = model.library.file.deletingLastPathComponent()
        panel.prompt = "Use"
        guard panel.runModal() == .OK, let file = panel.url else { return }
        model.library.choose(file)
    }
}
