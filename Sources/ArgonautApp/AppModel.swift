import AppKit
import Observation

/// The app's state: the phrases file, the panel, the hotkey, and opening at login, so the menu, the
/// panel, and Settings share one.
@MainActor
@Observable
final class AppModel {
    /// The phrases file and its vocabulary.
    let library: Library

    /// The panel's state.
    let panel: PanelViewModel

    /// Whether the app opens at login.
    let loginItem = LoginItem()

    /// The hotkey that opens the panel.
    private(set) var hotKey: HotKeyChoice

    /// Why the hotkey couldn't be registered, until it can.
    private(set) var hotKeyProblem: String?

    /// The registered hotkey.
    @ObservationIgnored private var registration: HotKey?

    /// The panel's window.
    @ObservationIgnored private var controller: PanelController?

    /// Reads the phrases file and the saved hotkey; nothing shows until ``start()``.
    init() {
        let library = Library(file: Library.chosenFile)
        self.library = library
        panel = PanelViewModel(library: library)
        hotKey = HotKeyChoice.saved
        library.onReload = { [weak self] in
            self?.panel.vocabularyChanged()
        }
    }

    /// Starts the app once AppKit is up: no Dock icon, a starter file on first launch, the panel, the
    /// hotkey, and the file watch.
    func start() {
        NSApp.setActivationPolicy(.accessory)
        let controller = PanelController(model: panel)
        self.controller = controller
        if let snapshot = Snapshot.requested {
            snapshot.take(of: controller, panel: panel)
            return
        }
        library.createStarterIfNeeded()
        library.watch()
        registerHotKey()
    }

    /// Switches the hotkey and saves it.
    ///
    /// - Parameter choice: The new hotkey.
    func choose(_ choice: HotKeyChoice) {
        hotKey = choice
        choice.save()
        registerHotKey()
    }

    /// Registers the chosen hotkey in place of the old one, noting when another app holds it.
    private func registerHotKey() {
        registration?.unregister()
        registration = nil
        do {
            registration = try HotKey(hotKey) { [weak self] in
                self?.togglePanel()
            }
            hotKeyProblem = nil
        } catch {
            hotKeyProblem = "\(hotKey.label) is taken by another app; choose another hotkey in Settings."
        }
    }

    /// Opens or closes the panel.
    func togglePanel() {
        controller?.toggle()
    }
}
