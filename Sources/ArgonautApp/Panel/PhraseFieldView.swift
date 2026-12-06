import AppKit
import SwiftUI

/// The panel's text field, an `NSTextField` so the arrow keys, Tab, Return, and Escape reach the panel
/// before the field editor acts on them, which a SwiftUI `TextField` doesn't reliably allow.
struct PhraseFieldView: NSViewRepresentable {
    /// The text, which the field reports as it changes.
    let text: String

    /// Goes up when the field should take the keyboard.
    let focusRequest: Int

    /// Takes the field's new text.
    let onType: (String) -> Void

    /// Called for ↑, which moves the highlight up.
    let onUp: () -> Void

    /// Called for ↓, which moves the highlight down.
    let onDown: () -> Void

    /// Called for Tab, which completes the highlighted row.
    let onTab: () -> Void

    /// Called for Return, which runs the highlighted row.
    let onReturn: () -> Void

    /// Called for Escape, which clears the text, then closes the panel.
    let onEscape: () -> Void

    /// Makes the field, without a border or background so the panel draws them.
    ///
    /// - Parameter context: SwiftUI's context, whose coordinator becomes the field's delegate.
    /// - Returns: The field.
    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField()
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 22)
        field.placeholderString = "Type a phrase"
        field.cell?.usesSingleLineMode = true
        field.cell?.lineBreakMode = .byTruncatingHead
        field.delegate = context.coordinator
        return field
    }

    /// Brings the field up to date with the panel's text, and focuses it when asked.
    ///
    /// - Parameters:
    ///   - field: The field.
    ///   - context: SwiftUI's context, whose coordinator remembers the last focus request.
    func updateNSView(_ field: NSTextField, context: Context) {
        context.coordinator.parent = self
        if field.stringValue != text {
            field.stringValue = text
            field.currentEditor()?.selectedRange = NSRange(location: (text as NSString).length, length: 0)
        }
        if context.coordinator.focusRequest != focusRequest {
            context.coordinator.focusRequest = focusRequest
            DispatchQueue.main.async {
                // Taking focus selects the text, which the next key would replace.
                field.window?.makeFirstResponder(field)
                field.currentEditor()?.selectedRange = NSRange(
                    location: (field.stringValue as NSString).length,
                    length: 0
                )
            }
        }
    }

    /// Makes the field's delegate.
    ///
    /// - Returns: The coordinator.
    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    /// The field's delegate, which reports typing and passes the panel's keys on.
    @MainActor
    final class Coordinator: NSObject, NSTextFieldDelegate {
        /// The field as SwiftUI last described it.
        var parent: PhraseFieldView

        /// The focus request last acted on.
        var focusRequest = 0

        /// Makes the delegate.
        ///
        /// - Parameter parent: The field as SwiftUI describes it.
        init(parent: PhraseFieldView) {
            self.parent = parent
        }

        /// Reports the new text after each edit.
        ///
        /// - Parameter notification: The notification, whose object is the field.
        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            parent.onType(field.stringValue)
        }

        /// Passes the panel's keys on before the field editor acts on them.
        ///
        /// - Parameters:
        ///   - _: The field.
        ///   - textView: The field editor.
        ///   - selector: The command the key maps to.
        /// - Returns: `true` for the panel's keys, which the panel handles, and `false` for the rest.
        func control(_: NSControl, textView _: NSTextView, doCommandBy selector: Selector) -> Bool {
            let handlers: [Selector: () -> Void] = [
                #selector(NSResponder.moveUp(_:)): parent.onUp,
                #selector(NSResponder.moveDown(_:)): parent.onDown,
                #selector(NSResponder.insertTab(_:)): parent.onTab,
                #selector(NSResponder.insertNewline(_:)): parent.onReturn,
                #selector(NSResponder.cancelOperation(_:)): parent.onEscape
            ]
            guard let handler = handlers[selector] else { return false }
            handler()
            return true
        }
    }
}
