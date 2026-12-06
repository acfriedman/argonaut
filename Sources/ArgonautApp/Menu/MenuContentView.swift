import AppKit
import SwiftUI

/// The menu bar menu: open the panel, edit or reload the file, its problems, Settings, and Quit.
struct MenuContentView: View {
    /// The menu bar's behavior, which holds what the menu shows and decides what each item does.
    let viewModel: MenuViewModel

    /// Opens the Settings window.
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        let state = viewModel.state
        Button(state.openTitle) {
            viewModel.didTapOpen()
        }
        Button(state.editTitle) {
            viewModel.didTapEdit()
        }
        Button("Reload") {
            viewModel.didTapReload()
        }
        if let problem = state.hotKeyProblem {
            Divider()
            Text(problem)
        }
        if let count = state.problemCount {
            Divider()
            Text(count)
            ForEach(state.problems) { problem in
                Button(problem.title) {
                    viewModel.didTapProblem(problem.id)
                }
            }
        }
        if let failure = state.launchFailure {
            Divider()
            Text(failure)
        }
        Divider()
        Button("Settings…") {
            NSApp.activate()
            openSettings()
        }
        .keyboardShortcut(",")
        Button("Quit Argonaut") {
            NSApp.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
