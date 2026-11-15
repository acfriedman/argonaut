import AppKit

/// Writes the panel to a PNG and quits, so the app can be reviewed from a script without screen access.
///
/// Set `SHORTHAND_SNAPSHOT` to the PNG's path, `SHORTHAND_TYPE` to the text to type, and `SHORTHAND_DOWN`
/// to how many rows to move the highlight down, and `SHORTHAND_SHORTCUT` to a shortcut to show being typed
/// for the highlighted row. Point `SHORTHAND_CONFIG` at a phrases file to leave yours
/// alone; a snapshot registers no hotkey and writes no starter file.
struct Snapshot {
    /// The snapshot the environment asks for, or `nil` for an ordinary launch.
    @MainActor static var requested: Snapshot? {
        let environment = ProcessInfo.processInfo.environment
        guard let path = environment["SHORTHAND_SNAPSHOT"] else { return nil }
        return Snapshot(
            file: URL(fileURLWithPath: path),
            typed: environment["SHORTHAND_TYPE"] ?? "",
            moves: Int(environment["SHORTHAND_DOWN"] ?? "") ?? 0,
            shortcut: environment["SHORTHAND_SHORTCUT"]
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
    func take(of controller: PanelController, panel: PanelModel) {
        controller.show(takingKeyboard: false)
        panel.type(typed)
        for _ in 0 ..< moves {
            _ = panel.handle(.moveDown)
        }
        if let shortcut {
            panel.startNaming()
            panel.typeShortcut(shortcut)
        }
        Task {
            try? await Task.sleep(for: .seconds(1))
            controller.capture(to: file)
            NSApp.terminate(nil)
        }
    }
}
