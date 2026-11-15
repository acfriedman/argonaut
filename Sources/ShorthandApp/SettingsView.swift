import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Settings: which phrases file to read and which hotkey opens the panel.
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
        }
        .formStyle(.grouped)
        .frame(width: 480)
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
