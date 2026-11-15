import AppKit
import Observation
import ShorthandLaunch
import ShorthandMatch

/// A key the phrase field hands to the panel instead of handling itself.
enum PhraseCommand {
    /// ↑, which moves the highlight up.
    case moveUp

    /// ↓, which moves the highlight down.
    case moveDown

    /// Tab, which completes the highlighted row.
    case complete

    /// Return, which runs the highlighted row.
    case submit

    /// Escape, which clears the text, then closes the panel.
    case cancel
}

/// The panel's state and what its keys do, between the ``Prompt`` that decides and the window that shows it.
@MainActor
@Observable
final class PanelModel {
    /// The text, its rows, and the highlight.
    private(set) var prompt: Prompt

    /// Goes up each time the panel opens, so the phrase field takes the keyboard again.
    private(set) var focusRequest = 0

    /// The phrases file and its vocabulary.
    let library: Library

    /// Closes the panel.
    @ObservationIgnored var onClose: () -> Void = {}

    /// Fits the panel to its content's height.
    @ObservationIgnored var onResize: (CGFloat) -> Void = { _ in }

    /// Performs what a phrase resolves to.
    @ObservationIgnored private let launcher = Launcher()

    /// Makes the panel's state for a library.
    ///
    /// - Parameter library: The phrases file and its vocabulary.
    init(library: Library) {
        self.library = library
        prompt = Prompt(matcher: library.matcher)
    }

    /// Readies the panel to open: empty, matching the current vocabulary, with the field focused.
    func prepare() {
        prompt = Prompt(matcher: library.matcher)
        focusRequest += 1
    }

    /// Matches the vocabulary after the file is saved, keeping what's typed.
    func vocabularyChanged() {
        prompt.use(library.matcher)
    }

    /// Takes the field's new text.
    ///
    /// - Parameter text: The text.
    func type(_ text: String) {
        prompt.type(text)
    }

    /// Handles a key the field passed on.
    ///
    /// - Parameter command: The key.
    /// - Returns: `true`, since the panel handles every key the field passes on.
    func handle(_ command: PhraseCommand) -> Bool {
        switch command {
        case .moveUp: prompt.move(by: -1)
        case .moveDown: prompt.move(by: 1)
        case .complete: prompt.complete()
        case .submit: submit()
        case .cancel: cancel()
        }
        return true
    }

    /// Clears the text, or closes the panel when there is none.
    private func cancel() {
        if prompt.text.isEmpty {
            onClose()
        } else {
            prompt.clear()
        }
    }

    /// Runs a row, as a click on it does.
    ///
    /// - Parameter index: The row's index.
    func run(at index: Int) {
        prompt.select(index)
        submit()
    }

    /// Runs the highlighted row: performs its action after closing the panel and counts it, completes it, or
    /// beeps.
    private func submit() {
        let phrase = prompt.selected?.phrase
        switch prompt.submit() {
        case let .perform(action):
            onClose()
            let launcher = launcher
            let library = library
            Task {
                do {
                    try await launcher.perform(action)
                    library.report(nil)
                    if let phrase {
                        library.record(phrase)
                    }
                } catch {
                    library.report("\(error)")
                    NSSound.beep()
                }
            }
        case .completed:
            break
        case .nothing:
            NSSound.beep()
        }
    }

    /// Opens the file where the highlighted row is defined, or the phrases file when nothing is highlighted.
    func editSource() {
        onClose()
        library.edit(prompt.selected?.location.map { URL(fileURLWithPath: $0.file) })
    }
}
