/// What the panel holds while it is open: the text, its rows, and which row is highlighted, with what
/// each key does to them, so the panel's behavior can be tested without a window.
public struct Prompt: Sendable {
    /// What pressing Return did.
    public enum Submission: Sendable, Hashable {
        /// The highlighted row runs this action; the panel should close and perform it.
        case perform(Action)

        /// The row needed more, so the text was completed instead.
        case completed

        /// Nothing could run.
        case nothing
    }

    /// The text as typed.
    public private(set) var text = ""

    /// The rows for the text, best first.
    public private(set) var candidates: [Candidate]

    /// The index of the highlighted row.
    public private(set) var selection = 0

    /// Turns text into rows.
    public private(set) var matcher: Matcher

    /// The highlighted row, or `nil` when there are no rows.
    public var selected: Candidate? {
        candidates.indices.contains(selection) ? candidates[selection] : nil
    }

    /// Starts with nothing typed.
    ///
    /// - Parameter matcher: Turns text into rows.
    public init(matcher: Matcher) {
        self.matcher = matcher
        candidates = matcher.candidates(for: "")
    }

    /// Replaces the text, as typing does, and highlights the best row.
    ///
    /// - Parameter text: The new text.
    public mutating func type(_ text: String) {
        self.text = text
        candidates = matcher.candidates(for: text)
        selection = 0
    }

    /// Moves the highlight, as the arrow keys do, stopping at the first and last rows.
    ///
    /// - Parameter offset: How many rows to move, down for positive.
    public mutating func move(by offset: Int) {
        guard !candidates.isEmpty else { return }
        selection = min(max(selection + offset, 0), candidates.count - 1)
    }

    /// Highlights a row, as clicking does.
    ///
    /// - Parameter index: The row's index; one past the rows is ignored.
    public mutating func select(_ index: Int) {
        guard candidates.indices.contains(index) else { return }
        selection = index
    }

    /// Completes the text to the highlighted row, as Tab does.
    ///
    /// - Returns: `true` when the text changed.
    @discardableResult
    public mutating func complete() -> Bool {
        guard let selected, selected.completion != text else { return false }
        type(selected.completion)
        return true
    }

    /// Runs the highlighted row, as Return does: its action, or a completion when it needs more.
    ///
    /// - Returns: What happened.
    public mutating func submit() -> Submission {
        guard let selected else { return .nothing }
        switch selected.outcome {
        case let .perform(action):
            return .perform(action)
        case .complete:
            return complete() ? .completed : .nothing
        case .unavailable:
            return .nothing
        }
    }

    /// Clears the text, as Escape does.
    public mutating func clear() {
        type("")
    }

    /// Switches to a new vocabulary's matcher, keeping the text, as when the file is saved.
    ///
    /// - Parameter matcher: The new matcher.
    public mutating func use(_ matcher: Matcher) {
        self.matcher = matcher
        let highlighted = selected?.id
        candidates = matcher.candidates(for: text)
        selection = candidates.firstIndex { $0.id == highlighted } ?? 0
    }
}
