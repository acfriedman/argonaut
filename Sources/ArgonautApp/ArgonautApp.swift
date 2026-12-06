import AppKit
import SwiftUI

/// Argonaut's menu bar app: a hotkey opens a panel where a typed phrase runs, and the menu bar holds the
/// rest.
@main
struct ArgonautApp: App {
    /// Starts the panel and hotkey once AppKit is up, which a SwiftUI scene can't do on its own.
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra {
            MenuContentView(viewModel: delegate.menu)
        } label: {
            MenuBarLabelView(viewModel: delegate.menu)
        }
        Settings {
            SettingsView(viewModel: delegate.settings)
        }
    }
}

/// Hands the app's launch to its model, so the panel and hotkey start once AppKit is ready.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    /// The app's state, made with the delegate so the scenes have it from the start.
    let model: AppModel

    /// The menu bar's behavior.
    let menu: MenuViewModel

    /// Settings' behavior.
    let settings: SettingsViewModel

    /// Makes the app's state and each scene's view model.
    override init() {
        let model = AppModel()
        self.model = model
        menu = MenuViewModel(app: model)
        settings = SettingsViewModel(app: model)
        super.init()
    }

    /// Starts the model once the app has launched.
    ///
    /// - Parameter _: The notification.
    func applicationDidFinishLaunching(_: Notification) {
        model.start()
    }
}
