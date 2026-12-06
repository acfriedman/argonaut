import Foundation

/// What Settings shows, ready to draw: the phrases file, the hotkey, and opening at login.
struct SettingsViewState {
    /// One hotkey Settings offers.
    struct HotKeyOption: Identifiable, Hashable {
        /// What tells the option apart in the picker.
        var id: String

        /// The keys as macOS writes them, such as `⌥Space`.
        var label: String
    }

    /// The phrases file's path, with the home folder as `~`.
    var filePath: String

    /// The folder the phrases file is in, where choosing another file starts.
    var fileFolder: URL

    /// Whether the phrases file is the standard one, which leaves nothing to switch back to.
    var isStandardFile: Bool

    /// The hotkeys to choose from.
    var hotKeyOptions: [HotKeyOption]

    /// The chosen hotkey's option ID.
    var hotKey: String

    /// Whether the chosen hotkey is Spotlight's, which needs Spotlight's own shortcut turned off.
    var showsSpotlightNote: Bool

    /// Why the hotkey couldn't be registered, until it can.
    var hotKeyProblem: String?

    /// Whether the app opens at login.
    var opensAtLogin: Bool

    /// Whether opening at login can be switched, which takes the installed app.
    var canOpenAtLogin: Bool

    /// What keeps the login switch from doing what it says, if anything.
    var loginNote: String?
}
