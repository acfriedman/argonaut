import Carbon.HIToolbox

/// The hotkeys Settings offers, each Space with modifiers, since a recorder for any key is more than the
/// first version needs.
enum HotKeyChoice: String, CaseIterable, Identifiable {
    /// ⌥Space, the default.
    case optionSpace

    /// ⌘Space, Spotlight's shortcut, for people who turn Spotlight's off.
    case commandSpace

    /// ⌃⌥Space.
    case controlOptionSpace

    /// ⇧⌘Space.
    case shiftCommandSpace

    /// ⌃⌥⇧⌘Space, the Hyper key's Space for people who map Caps Lock to Hyper.
    case hyperSpace

    /// The defaults key that holds the choice.
    private static let key = "hotKey"

    /// The choice Settings saved, or ⌥Space.
    static var saved: HotKeyChoice {
        UserDefaults.standard.string(forKey: key).flatMap(HotKeyChoice.init(rawValue:)) ?? .optionSpace
    }

    /// What tells the choices apart in a picker.
    var id: String {
        rawValue
    }

    /// The keys as macOS writes them.
    var label: String {
        switch self {
        case .optionSpace: "⌥Space"
        case .commandSpace: "⌘Space"
        case .controlOptionSpace: "⌃⌥Space"
        case .shiftCommandSpace: "⇧⌘Space"
        case .hyperSpace: "⌃⌥⇧⌘Space"
        }
    }

    /// The modifiers as Carbon takes them.
    var modifiers: UInt32 {
        switch self {
        case .optionSpace: UInt32(optionKey)
        case .commandSpace: UInt32(cmdKey)
        case .controlOptionSpace: UInt32(controlKey | optionKey)
        case .shiftCommandSpace: UInt32(shiftKey | cmdKey)
        case .hyperSpace: UInt32(controlKey | optionKey | shiftKey | cmdKey)
        }
    }

    /// Saves the choice for the next launch.
    func save() {
        UserDefaults.standard.set(rawValue, forKey: Self.key)
    }
}

/// Why a hotkey couldn't be registered, usually because another app holds it.
struct HotKeyError: Error {
    /// Carbon's status.
    let status: OSStatus
}

/// A system-wide hotkey through Carbon, which needs no Accessibility permission, unlike watching every key.
@MainActor
final class HotKey {
    /// The registered key.
    private var reference: EventHotKeyRef?

    /// The handler that hears it.
    private var handler: EventHandlerRef?

    /// What to do when it's pressed.
    private let action: @MainActor () -> Void

    /// Registers a hotkey.
    ///
    /// - Parameters:
    ///   - choice: The keys.
    ///   - action: What to do when they're pressed.
    /// - Throws: ``HotKeyError`` when the keys can't be registered, such as when another app holds them.
    init(_ choice: HotKeyChoice, action: @escaping @MainActor () -> Void) throws(HotKeyError) {
        self.action = action
        var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let context = Unmanaged.passUnretained(self).toOpaque()
        let installed = InstallEventHandler(GetApplicationEventTarget(), { _, _, context in
            guard let context else { return OSStatus(eventNotHandledErr) }
            let hotKey = Unmanaged<HotKey>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated {
                hotKey.action()
            }
            return noErr
        }, 1, &pressed, context, &handler)
        guard installed == noErr else { throw HotKeyError(status: installed) }
        let identifier = EventHotKeyID(signature: OSType(0x5348_5254), id: 1)
        let status = RegisterEventHotKey(
            UInt32(kVK_Space),
            choice.modifiers,
            identifier,
            GetApplicationEventTarget(),
            0,
            &reference
        )
        guard status == noErr else {
            unregister()
            throw HotKeyError(status: status)
        }
    }

    /// Releases the hotkey and its handler, so the keys go back to other apps.
    func unregister() {
        if let reference {
            UnregisterEventHotKey(reference)
        }
        if let handler {
            RemoveEventHandler(handler)
        }
        reference = nil
        handler = nil
    }
}
