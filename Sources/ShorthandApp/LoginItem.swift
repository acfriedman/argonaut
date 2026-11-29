import Foundation
import Observation
import ServiceManagement

/// Whether Shorthand opens at login, through the system's login items.
///
/// Only an app bundle can be a login item, so `swift run` shows the switch turned off with the reason.
@MainActor
@Observable
final class LoginItem {
    /// Whether macOS will open Shorthand at login, as of the last check.
    private(set) var isEnabled = false

    /// What keeps the switch from doing what it says, such as waiting for approval in System Settings.
    private(set) var note: String?

    /// Whether the app runs from a bundle, which a login item needs.
    let isAvailable = Bundle.main.bundleIdentifier != nil

    /// Reads the current state.
    init() {
        refresh()
    }

    /// Turns opening at login on or off, then reads back what macOS made of it.
    ///
    /// - Parameter enabled: Whether to open at login.
    func set(_ enabled: Bool) {
        guard isAvailable else { return }
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            refresh()
        } catch {
            refresh()
            note = error.localizedDescription
        }
    }

    /// Reads the state again, since the user can change it in System Settings while the app runs.
    func refresh() {
        guard isAvailable else {
            isEnabled = false
            note = "Only the installed app can open at login. Run `make install` and use the copy in Applications."
            return
        }
        switch SMAppService.mainApp.status {
        case .enabled:
            isEnabled = true
            note = nil
        case .requiresApproval:
            isEnabled = true
            note = "Allow Shorthand in System Settings → General → Login Items."
        default:
            isEnabled = false
            note = nil
        }
    }
}
