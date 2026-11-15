import ShorthandConfig

/// A row the panel offers: what it shows, what Return does, and what Tab completes the text to.
public struct Candidate: Sendable, Hashable, Identifiable {
    /// What pressing Return on the row does.
    public enum Outcome: Sendable, Hashable {
        /// Runs the action.
        case perform(Action)

        /// Completes the text, as Tab does, since the phrase needs more first.
        case complete

        /// Nothing, since the phrase can't run; the row says why.
        case unavailable
    }

    /// What tells the row apart from the others in the list.
    public let id: String

    /// The key the row stands for, as typed.
    public let key: String

    /// The row's name: a verb's or target's title, or why a phrase can't run.
    public let title: String

    /// What Return opens and in which app, or what the phrase needs next.
    public let detail: String

    /// Something more to say, such as a query that was left out.
    public let note: String?

    /// What Return does.
    public let outcome: Outcome

    /// The text Tab completes to.
    public let completion: String

    /// Where the file defines what the row stands for, so it can be opened there.
    public let location: Location?

    /// The phrase Return runs, written out in full, which ``Usage`` counts; `nil` when Return runs nothing.
    public let phrase: String?

    /// How many times the phrase has run, for a row offered because of it; `nil` for the others.
    public let uses: Int?

    /// Where the row goes, so two rows that open the same page or folder count as one.
    ///
    /// It's the URL or path the row opens, or the command it runs, in lowercase; `nil` when it runs nothing.
    var place: String? {
        guard case let .perform(action) = outcome else { return nil }
        switch action {
        case let .open(url, _):
            return (url.isFileURL ? url.standardizedFileURL.path : url.absoluteString).lowercased()
        case let .run(command):
            return command.lowercased()
        case let .launch(app):
            return "app:" + app.lowercased()
        }
    }
}
