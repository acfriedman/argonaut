import Foundation

/// What the panel shows, ready to draw: the text, the rows, and the line under them.
struct PanelViewState {
    /// One row: its title on the leading side and the keys that run it on the trailing side.
    struct Row: Identifiable {
        /// What tells the row apart from the others.
        var id: String

        /// The title, with keys in code when the row says why it can't run.
        var title: AttributedString

        /// The phrase that runs the row.
        var key: String

        /// Whether the row can't run, which dims it.
        var isUnavailable: Bool

        /// Whether the row is highlighted.
        var isSelected: Bool

        /// Whether the row is being given a shortcut, which shows the shortcut field in place of its keys.
        var isNaming: Bool
    }

    /// The text typed in the phrase field.
    var text: String

    /// The rows matching the text, in order.
    var rows: [Row]

    /// The highlighted row's ID, which the list scrolls to.
    var selectedRowID: String?

    /// Goes up each time the phrase field should take the keyboard.
    var focusRequest: Int

    /// The shortcut typed so far for the row being given one.
    var shortcutDraft: String

    /// Why the typed shortcut can't be saved, until it changes.
    var shortcutProblem: AttributedString?

    /// The first error in the phrases file, or the last failed run, with how many more errors there are.
    var problem: AttributedString?
}
