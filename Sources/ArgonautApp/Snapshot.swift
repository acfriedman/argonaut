import AppKit

/// Writes the panel to a PNG and quits, so the app can be reviewed from a script without screen access.
///
/// Set `ARGONAUT_SNAPSHOT` to the PNG's path, `ARGONAUT_TYPE` to the text to type, and `ARGONAUT_DOWN`
/// to how many rows to move the highlight down, and `ARGONAUT_SHORTCUT` to a shortcut to show being typed
/// for the highlighted row. Point `ARGONAUT_CONFIG` at a phrases file to leave yours
/// alone; a snapshot registers no hotkey and writes no starter file.
struct Snapshot {
    /// The snapshot the environment asks for, or `nil` for an ordinary launch.
    @MainActor static var requested: Snapshot? {
        let environment = ProcessInfo.processInfo.environment
        guard let path = environment["ARGONAUT_SNAPSHOT"] else { return nil }
        return Snapshot(
            file: URL(fileURLWithPath: path),
            typed: environment["ARGONAUT_TYPE"] ?? "",
            moves: Int(environment["ARGONAUT_DOWN"] ?? "") ?? 0,
            shortcut: environment["ARGONAUT_SHORTCUT"]
        )
    }

    /// Where the PNG goes.
    let file: URL

    /// The text to type.
    let typed: String

    /// How many rows to move the highlight down.
    let moves: Int

    /// A shortcut to show being typed for the highlighted row, or `nil` to leave the rows as they are.
    let shortcut: String?

    /// Opens the panel, types, waits for it to draw, writes the PNG, and quits.
    ///
    /// - Parameters:
    ///   - controller: The panel's window.
    ///   - panel: The panel's state.
    @MainActor
    func take(of controller: PanelController, panel: PanelViewModel) {
        controller.show(takingKeyboard: false)
        panel.didType(typed)
        for _ in 0 ..< moves {
            panel.didPressDown()
        }
        if let shortcut {
            panel.didPressNameShortcut()
            panel.didTypeShortcut(shortcut)
        }
        Task {
            try? await Task.sleep(for: .seconds(1))
            controller.capture(to: file)
            NSApp.terminate(nil)
        }
    }
}
