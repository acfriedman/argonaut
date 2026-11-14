import AppKit
import ShorthandConfig
import SwiftUI

/// Shorthand's menu bar app: a hotkey opens a panel where a typed phrase runs, and the menu bar holds the
/// rest.
@main
struct ShorthandApp: App {
    /// Starts the panel and hotkey once AppKit is up, which a SwiftUI scene can't do on its own.
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: delegate.model)
        } label: {
            MenuBarLabel(library: delegate.model.library)
        }
        Settings {
            SettingsView(model: delegate.model)
        }
    }
}

/// Hands the app's launch to its model, so the panel and hotkey start once AppKit is ready.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    /// The app's state, made with the delegate so the scenes have it from the start.
    let model = AppModel()

    /// Starts the model once the app has launched.
    ///
    /// - Parameter _: The notification.
    func applicationDidFinishLaunching(_: Notification) {
        model.start()
    }
}

/// The menu bar icon, which turns to a warning when the phrases file has errors.
struct MenuBarLabel: View {
    /// The phrases file and its vocabulary.
    let library: Library

    var body: some View {
        Image(systemName: library.hasErrors ? "exclamationmark.triangle" : "chevron.right.square")
    }
}

/// The menu bar menu: open the panel, edit or reload the file, its problems, Settings, and Quit.
struct MenuContent: View {
    /// The app's state.
    let model: AppModel

    /// Opens the Settings window.
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Button("Open Shorthand (\(model.hotKey.label))") {
            model.togglePanel()
        }
        Button("Edit \(model.library.file.lastPathComponent)") {
            model.library.edit()
        }
        Button("Reload") {
            model.library.reload()
        }
        if let problem = model.hotKeyProblem {
            Divider()
            Text(problem)
        }
        if !model.library.problems.isEmpty {
            Divider()
            Text(counted(model.library.problems.count, "problem"))
            ForEach(Array(model.library.problems.prefix(5).enumerated()), id: \.offset) { _, problem in
                Button("Line \(problem.location.line): \(problem.message)") {
                    model.library.edit()
                }
            }
        }
        if let failure = model.library.launchFailure {
            Divider()
            Text(failure)
        }
        Divider()
        Button("Settings…") {
            NSApp.activate()
            openSettings()
        }
        .keyboardShortcut(",")
        Button("Quit Shorthand") {
            NSApp.terminate(nil)
        }
        .keyboardShortcut("q")
    }

    /// A count with its noun, made plural when it needs to be.
    ///
    /// - Parameters:
    ///   - count: The count.
    ///   - noun: The noun, singular.
    /// - Returns: Such as `1 problem` or `3 problems`.
    private func counted(_ count: Int, _ noun: String) -> String {
        "\(count) \(noun)\(count == 1 ? "" : "s")"
    }
}
