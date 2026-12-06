import AppKit
import Observation

/// Settings' behavior: it turns the app's state into what Settings shows, and decides what each choice does.
@MainActor
@Observable
final class SettingsViewModel {
    /// The app's state.
    private let app: AppModel

    /// Makes Settings' behavior for the app.
    ///
    /// - Parameter app: The app's state.
    init(app: AppModel) {
        self.app = app
    }

    /// What Settings shows.
    var state: SettingsViewState {
        let file = app.library.file
        return SettingsViewState(
            filePath: (file.path as NSString).abbreviatingWithTildeInPath,
            fileFolder: file.deletingLastPathComponent(),
            isStandardFile: app.library.isStandardFile,
            hotKeyOptions: HotKeyChoice.allCases.map { SettingsViewState.HotKeyOption(id: $0.id, label: $0.label) },
            hotKey: app.hotKey.id,
            showsSpotlightNote: app.hotKey == .commandSpace,
            hotKeyProblem: app.hotKeyProblem,
            opensAtLogin: app.loginItem.isEnabled,
            canOpenAtLogin: app.loginItem.isAvailable,
            loginNote: app.loginItem.note
        )
    }

    /// Switches to the phrases file the user chose.
    ///
    /// - Parameter file: The file.
    func didChooseFile(_ file: URL) {
        app.library.choose(file)
    }

    /// Shows the phrases file in Finder.
    func didTapShowInFinder() {
        NSWorkspace.shared.activateFileViewerSelecting([app.library.file])
    }

    /// Switches back to the standard phrases file.
    func didTapUseStandardFile() {
        app.library.choose(nil)
    }

    /// Switches the hotkey to the one the user picked.
    ///
    /// - Parameter id: The picked option's ID.
    func didChooseHotKey(_ id: String) {
        guard let choice = HotKeyChoice(rawValue: id) else { return }
        app.choose(choice)
    }

    /// Turns opening at login on or off.
    ///
    /// - Parameter isOn: Whether the app should open at login.
    func didToggleOpenAtLogin(_ isOn: Bool) {
        app.loginItem.set(isOn)
    }

    /// Reads opening at login again when Settings opens, since the user may have changed it in System Settings.
    func didAppear() {
        app.loginItem.refresh()
    }
}
