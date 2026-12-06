import AppKit
import SwiftUI

/// The floating panel the hotkey opens: borderless, on every Space, and taking the keyboard without
/// activating the app, so focus goes back where it was when it closes.
final class LauncherPanel: NSPanel {
    /// Handles ⌘-keys before the panel's own handling, since an app with no menu bar of its own has no
    /// Edit menu to route them.
    var onKeyEquivalent: (NSEvent) -> Bool = { _ in false }

    /// Lets a borderless panel take the keyboard.
    override var canBecomeKey: Bool {
        true
    }

    /// Keeps the panel from becoming the main window, which would activate the app.
    override var canBecomeMain: Bool {
        false
    }

    /// Makes the panel, hidden.
    ///
    /// - Parameter width: Its width.
    init(width: CGFloat) {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: width, height: 60),
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: true
        )
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        hidesOnDeactivate = false
        isMovable = false
        isReleasedWhenClosed = false
        animationBehavior = .utilityWindow
    }

    /// Gives ⌘-keys to ``onKeyEquivalent`` first.
    ///
    /// - Parameter event: The key event.
    /// - Returns: `true` when the key was handled.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        onKeyEquivalent(event) || super.performKeyEquivalent(with: event)
    }
}

/// Shows, sizes, and hides the panel, and hands it the keys it needs.
@MainActor
final class PanelController: NSObject, NSWindowDelegate {
    /// The panel.
    private let panel: LauncherPanel

    /// The panel's state.
    private let model: PanelViewModel

    /// The SwiftUI content.
    private let hosting: NSHostingView<PanelView>

    /// Makes the panel, hidden, and wires the model to it.
    ///
    /// - Parameter model: The panel's state.
    init(model: PanelViewModel) {
        self.model = model
        panel = LauncherPanel(width: PanelView.width)
        hosting = NSHostingView(rootView: PanelView(viewModel: model))
        super.init()
        panel.contentView = hosting
        panel.delegate = self
        panel.onKeyEquivalent = { [weak self] event in
            self?.handleKeyEquivalent(event) ?? false
        }
        model.onClose = { [weak self] in
            self?.hide()
        }
        model.onResize = { [weak self] height in
            self?.resize(to: height)
        }
    }

    /// Handles the panel's ⌘-keys: ⌘E opens the highlighted row's file, and the editing keys reach the field.
    ///
    /// - Parameter event: The key event.
    /// - Returns: `true` when the key was handled.
    private func handleKeyEquivalent(_ event: NSEvent) -> Bool {
        guard event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
              let key = event.charactersIgnoringModifiers else { return false }
        let editing: [String: Selector] = [
            "x": #selector(NSText.cut(_:)),
            "c": #selector(NSText.copy(_:)),
            "v": #selector(NSText.paste(_:)),
            "a": #selector(NSText.selectAll(_:)),
            "z": Selector(("undo:"))
        ]
        if key == "e" {
            model.didPressEditSource()
            return true
        }
        if key == "s" {
            model.didPressNameShortcut()
            return true
        }
        guard let action = editing[key] else { return false }
        return NSApp.sendAction(action, to: nil, from: panel)
    }

    /// Fits the panel to its content, keeping its top edge where it is.
    ///
    /// - Parameter height: The content's height.
    private func resize(to height: CGFloat) {
        var frame = panel.frame
        guard abs(frame.height - height) > 0.5 else { return }
        frame.origin.y = frame.maxY - height
        frame.size.height = height
        panel.setFrame(frame, display: true)
        panel.invalidateShadow()
    }

    /// Opens the panel when it's closed, and closes it when it's open, as the hotkey does.
    func toggle() {
        if isVisible {
            hide()
        } else {
            show()
        }
    }

    /// Whether the panel is on screen.
    var isVisible: Bool {
        panel.isVisible
    }

    /// Opens the panel, empty, near the top of the screen the pointer is on.
    ///
    /// - Parameter takingKeyboard: Whether the panel takes the keyboard, as it does when the hotkey opens
    ///   it; a snapshot leaves the keyboard where it is, so it can't catch what someone is typing.
    func show(takingKeyboard: Bool = true) {
        model.prepare()
        hosting.layoutSubtreeIfNeeded()
        let screen = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let height = max(hosting.fittingSize.height, 60)
        // The top edge stays put as rows come and go, placed so a full panel sits in the middle of the screen.
        let top = visible.midY + PanelView.fullHeight / 2
        panel.setFrame(
            NSRect(x: visible.midX - PanelView.width / 2, y: top - height, width: PanelView.width, height: height),
            display: true
        )
        if takingKeyboard {
            panel.makeKeyAndOrderFront(nil)
        } else {
            panel.orderFrontRegardless()
        }
    }

    /// Writes the panel to a PNG, so it can be reviewed from a script without screen access.
    ///
    /// - Parameter file: The PNG's location.
    func capture(to file: URL) {
        guard let view = panel.contentView?.superview ?? panel.contentView,
              let image = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: image)
        try? image.representation(using: .png, properties: [:])?.write(to: file)
    }

    /// Closes the panel when it loses the keyboard, as when another window is clicked.
    ///
    /// - Parameter _: The notification.
    func windowDidResignKey(_: Notification) {
        hide()
    }

    /// Closes the panel.
    func hide() {
        panel.orderOut(nil)
    }
}
