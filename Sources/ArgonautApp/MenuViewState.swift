/// What the menu bar shows, ready to draw: its icon, and the menu's titles and problems.
struct MenuViewState {
    /// One problem in the phrases file, as a menu item that opens the file.
    struct Problem: Identifiable {
        /// What tells the problem apart in the menu: its place in the list.
        var id: Int

        /// The item's title, such as `Line 3: Unknown key`.
        var title: String
    }

    /// The menu bar icon's symbol, which turns to a warning when the phrases file has errors.
    var iconName: String

    /// The title of the item that opens the panel, with its hotkey.
    var openTitle: String

    /// The title of the item that opens the phrases file, with the file's name.
    var editTitle: String

    /// Why the hotkey couldn't be registered, until it can.
    var hotKeyProblem: String?

    /// How many problems the phrases file has, such as `3 problems`, or `nil` when it has none.
    var problemCount: String?

    /// The first few problems.
    var problems: [Problem]

    /// Why the last action that ran failed, until the next one succeeds.
    var launchFailure: String?
}
