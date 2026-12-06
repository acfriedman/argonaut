import AppKit
import ArgonautLaunch
import ArgonautMatch
import Observation

/// The panel's behavior: it turns the ``Prompt`` that matches phrases into the panel's view state, and decides
/// what each key, click, and typed shortcut does.
@MainActor
@Observable
final class PanelViewModel {
    /// The text, its rows, and the highlight.
    private var prompt: Prompt

    /// Goes up each time the panel opens, so the phrase field takes the keyboard again.
    private var focusRequest = 0

    /// The row being given a shortcut, by its ID, or `nil` when none is.
    private var naming: Candidate.ID?

    /// The shortcut typed so far for the row being named.
    private var shortcutDraft = ""

    /// Why the typed shortcut can't be saved, until the draft changes.
    private var shortcutProblem: String?

    /// The phrases file and its vocabulary.
    private let library: Library

    /// Closes the panel.
    @ObservationIgnored var onClose: () -> Void = {}

    /// Fits the panel to its content's height.
    @ObservationIgnored var onResize: (CGFloat) -> Void = { _ in }

    /// Performs what a phrase resolves to.
    @ObservationIgnored private let launcher = Launcher()

    /// Makes the panel's behavior for a library.
    ///
    /// - Parameter library: The phrases file and its vocabulary.
    init(library: Library) {
        self.library = library
        prompt = Prompt(matcher: library.matcher)
    }

    /// What the panel shows: the text, the rows, the highlight, and the first problem.
    var state: PanelViewState {
        PanelViewState(
            text: prompt.text,
            rows: prompt.candidates.enumerated().map { index, candidate in
                PanelViewState.Row(
                    id: candidate.id,
                    title: candidate
                        .outcome == .unavailable ? prose(candidate.title) : AttributedString(candidate.title),
                    key: candidate.key,
                    isUnavailable: candidate.outcome == .unavailable,
                    isSelected: index == prompt.selection,
                    isNaming: candidate.id == naming
                )
            },
            selectedRowID: prompt.selected?.id,
            focusRequest: focusRequest,
            shortcutDraft: shortcutDraft,
            shortcutProblem: shortcutProblem.map(prose),
            problem: problemMessage.map(prose)
        )
    }

    /// The first error in the file, or the last failed run, with how many more errors there are.
    private var problemMessage: String? {
        // Warnings stay in the menu and `argonaut check`, since some, like a key that is both a verb and a
        // target, can be meant.
        let problems = library.problems.filter { $0.severity == .error }
        if let first = problems.first {
            let name = URL(fileURLWithPath: first.location.file).lastPathComponent
            let more = problems.count > 1 ? " (and \(problems.count - 1) more)" : ""
            return "\(name):\(first.location.line): \(first.message)\(more)"
        }
        return library.launchFailure
    }

    /// Readies the panel to open: empty, matching the current vocabulary, with the field focused.
    func prepare() {
        prompt = Prompt(matcher: library.matcher)
        naming = nil
        focusRequest += 1
    }

    /// Takes the phrase field's new text.
    ///
    /// - Parameter text: The text.
    func didType(_ text: String) {
        prompt.type(text)
    }

    /// Moves the highlight up, for ↑.
    func didPressUp() {
        prompt.move(by: -1)
    }

    /// Moves the highlight down, for ↓.
    func didPressDown() {
        prompt.move(by: 1)
    }

    /// Completes the highlighted row, for Tab.
    func didPressTab() {
        prompt.complete()
    }

    /// Runs the highlighted row, for Return.
    func didPressReturn() {
        submit()
    }

    /// Clears the text, or closes the panel when there is none, for Escape.
    func didPressEscape() {
        if prompt.text.isEmpty {
            onClose()
        } else {
            prompt.clear()
        }
    }

    /// Runs a row the user clicked.
    ///
    /// - Parameter id: The row's ID.
    func didTapRow(_ id: String) {
        guard let index = prompt.candidates.firstIndex(where: { $0.id == id }) else { return }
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

    /// Starts giving a row a shortcut, after a click on its keys, as in Spotlight.
    ///
    /// - Parameter id: The row's ID.
    func didTapKeys(of id: String) {
        guard let index = prompt.candidates.firstIndex(where: { $0.id == id }) else { return }
        prompt.select(index)
        startNaming()
    }

    /// Starts giving the highlighted row a shortcut, for ⌘S.
    func didPressNameShortcut() {
        startNaming()
    }

    /// Starts giving the highlighted row a shortcut, or beeps when the row has no phrase to name.
    private func startNaming() {
        guard let row = prompt.selected, row.phrase != nil else {
            NSSound.beep()
            return
        }
        naming = row.id
        shortcutDraft = ""
        shortcutProblem = nil
    }

    /// Takes the shortcut field's new text, clearing a problem with the old one.
    ///
    /// - Parameter text: The text.
    func didTypeShortcut(_ text: String) {
        shortcutDraft = text
        shortcutProblem = nil
    }

    /// Saves the typed shortcut for the row being named, as an alias in the phrases file, for Return.
    func didSubmitShortcut() {
        guard let row = prompt.candidates.first(where: { $0.id == naming }), let phrase = row.phrase else { return }
        let key = shortcutDraft.trimmingCharacters(in: .whitespaces).lowercased()
        if let problem = library.vocabulary.aliasProblem(key) {
            shortcutProblem = problem
            return
        }
        do {
            try library.addAlias(key, for: phrase)
            naming = nil
            focusRequest += 1
        } catch {
            shortcutProblem = "Couldn't save the shortcut: \(error.localizedDescription)"
        }
    }

    /// Stops naming without saving, and gives the keyboard back to the phrase field, for Escape.
    func didCancelShortcut() {
        naming = nil
        focusRequest += 1
    }

    /// Fits the panel to its content after the content's height changes.
    ///
    /// - Parameter height: The content's height.
    func didChangeHeight(_ height: CGFloat) {
        onResize(height)
    }

    /// Opens the file where the highlighted row is defined, or the phrases file when nothing is highlighted,
    /// for ⌘E.
    func didPressEditSource() {
        onClose()
        library.edit(prompt.selected?.location.map { URL(fileURLWithPath: $0.file) })
    }

    /// Matches the vocabulary after the file is saved, keeping what's typed.
    func vocabularyChanged() {
        prompt.use(library.matcher)
    }
}

/// Reads a message's backticks as code, since problems and notes name keys the way the CLI prints them.
///
/// - Parameter message: The message, with keys in backticks.
/// - Returns: The message with each key in code, or as written when it isn't valid Markdown.
private func prose(_ message: String) -> AttributedString {
    let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
    return (try? AttributedString(markdown: message, options: options)) ?? AttributedString(message)
}
