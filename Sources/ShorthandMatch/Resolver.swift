import Foundation
import ShorthandConfig

/// What running a phrase does, so the panel can show it before it happens and a launcher can do it.
public enum Action: Sendable, Hashable {
    /// Opens a web URL or a file, in the named app or the system's default.
    case open(URL, app: String?)

    /// Runs a shell command.
    case run(String)

    /// The action as the panel shows it: what opens and in which app, or the command.
    public var summary: String {
        switch self {
        case let .open(url, app):
            let place = url.isFileURL
                ? (url.path as NSString).abbreviatingWithTildeInPath
                : url.absoluteString.removingPercentEncoding ?? url.absoluteString
            return app.map { "\(place) in \($0)" } ?? place
        case let .run(command):
            return "$ \(command)"
        }
    }
}

/// A phrase that resolved, with what it does and what it was made of.
public struct Resolution: Sendable, Hashable {
    /// What running it does.
    public let action: Action

    /// The verb it runs.
    public let verb: Verb

    /// The target it runs on, or `nil` for a verb that takes none.
    public let target: Target?

    /// Something the panel should say about it, such as a query that was left out.
    public let note: String?
}

/// Why a phrase didn't resolve, said as a sentence for the panel or the terminal.
public struct Unresolved: Error, Sendable, Hashable {
    /// What is wrong.
    public let reason: String
}

/// Resolves a phrase exactly, word by word, so the same keystrokes always do the same thing.
public struct Resolver: Sendable {
    /// The verbs and targets phrases resolve against.
    public let vocabulary: Vocabulary

    /// The home folder, which a path starting with `~` starts from.
    public let home: String

    /// Makes a resolver for a vocabulary.
    ///
    /// - Parameters:
    ///   - vocabulary: The verbs and targets phrases resolve against.
    ///   - home: The home folder, which a path starting with `~` starts from.
    public init(vocabulary: Vocabulary, home: String = NSHomeDirectory()) {
        self.vocabulary = vocabulary
        self.home = home
    }

    /// Resolves a whole phrase: a verb, then a target if the verb takes one, then the query.
    ///
    /// - Parameter phrase: The phrase as typed; keys match in any case, and the query keeps its case.
    /// - Returns: What the phrase does, or why it does nothing.
    ///
    /// A first word that is no verb but a target in a collection with a default verb runs that verb.
    public func resolve(_ phrase: String) -> Result<Resolution, Unresolved> {
        let words = phrase.split(whereSeparator: \.isWhitespace).map(String.init)
        guard let first = words.first else {
            return .failure(Unresolved(reason: "Type a phrase."))
        }
        if let verb = vocabulary.verb(first.lowercased()) {
            guard let name = verb.takes else {
                return resolve(verb, target: nil, query: rest(of: words, from: 1))
            }
            guard words.count > 1 else {
                return .failure(Unresolved(reason: "`\(verb.key)` needs a target from `\(name)`."))
            }
            guard let target = vocabulary.collection(name)?.target(words[1].lowercased()) else {
                return .failure(Unresolved(reason: "`\(name)` has no `\(words[1])`."))
            }
            return resolve(verb, target: target, query: rest(of: words, from: 2))
        }
        if let named = vocabulary.defaultTarget(first.lowercased()) {
            return resolve(named.verb, target: named.target, query: rest(of: words, from: 1))
        }
        return .failure(Unresolved(reason: "Nothing is named `\(first)`."))
    }

    /// The words after the first few, as the query.
    ///
    /// - Parameters:
    ///   - words: The phrase's words.
    ///   - index: The index of the query's first word.
    /// - Returns: The query, its words joined by single spaces, or `nil` when there are none.
    private func rest(of words: [String], from index: Int) -> String? {
        words.count > index ? words[index...].joined(separator: " ") : nil
    }

    /// Resolves a verb with its target and query.
    ///
    /// - Parameters:
    ///   - verb: The verb.
    ///   - target: Its target, or `nil` for a verb that takes none.
    ///   - query: The query, or `nil` for none.
    /// - Returns: What it does, or why it does nothing.
    ///
    /// With a query, the verb's `query` template is used; when it has none, or the target lacks a field
    /// it needs, `open` is used and the resolution's note says the query was left out.
    public func resolve(_ verb: Verb, target: Target?, query: String?) -> Result<Resolution, Unresolved> {
        let fields = target?.fields ?? [:]
        if let run = verb.run {
            guard !needsQuery(verb, target: target) || !(query ?? "").isEmpty else {
                return .failure(Unresolved(reason: "`\(verb.key)` needs a search."))
            }
            guard let expansion = run.expand(fields: fields, query: query, home: home, asShell: true) else {
                return .failure(missing(run, verb: verb, target: target))
            }
            return .success(Resolution(action: .run(expansion.text), verb: verb, target: target, note: nil))
        }
        var note: String?
        if let query, !query.isEmpty {
            if let template = verb.query {
                let absent = template.missingFields(in: fields)
                if absent.isEmpty {
                    return open(template, verb: verb, target: target, query: query, remark: nil)
                }
                note = "`\(target?.key ?? verb.key)` has no `\(absent[0])`, so the query is left out."
            } else {
                note = "`\(verb.key)` doesn't search, so the query is left out."
            }
        }
        guard let template = verb.open else {
            return .failure(note.map { Unresolved(reason: $0) } ?? Unresolved(reason: "`\(verb.key)` needs a search."))
        }
        return open(template, verb: verb, target: target, query: nil, remark: note)
    }

    /// Fills in a template that opens something, and makes it a URL.
    ///
    /// - Parameters:
    ///   - template: The verb's `open` or `query` template.
    ///   - verb: The verb.
    ///   - target: Its target.
    ///   - query: The query, for a `query` template.
    ///   - remark: What to say about the resolution.
    /// - Returns: The resolution, or why the template can't be filled in or isn't a URL.
    private func open(
        _ template: Template,
        verb: Verb,
        target: Target?,
        query: String?,
        remark: String?
    ) -> Result<Resolution, Unresolved> {
        guard let expansion = template.expand(fields: target?.fields ?? [:], query: query, home: home, asShell: false)
        else {
            return .failure(missing(template, verb: verb, target: target))
        }
        let url: URL
        switch expansion.placement {
        case .url:
            guard let parsed = URL(string: expansion.text) else {
                return .failure(Unresolved(reason: "`\(expansion.text)` isn't a URL."))
            }
            url = parsed
        case .path, .shell:
            url = URL(fileURLWithPath: expansion.text)
        }
        return .success(Resolution(action: .open(url, app: verb.app), verb: verb, target: target, note: remark))
    }

    /// Says which field a template needs that the target lacks.
    ///
    /// - Parameters:
    ///   - template: The template.
    ///   - verb: The verb it belongs to.
    ///   - target: The target that lacks the field.
    /// - Returns: The reason the phrase does nothing.
    private func missing(_ template: Template, verb: Verb, target: Target?) -> Unresolved {
        let field = template.missingFields(in: target?.fields ?? [:]).first ?? "a field"
        return Unresolved(reason: "`\(target?.key ?? verb.key)` has no `\(field)`, which `\(verb.key)` needs.")
    }

    /// Whether a verb can't run without a query: it only searches, or its command uses `{q}`.
    ///
    /// - Parameters:
    ///   - verb: The verb.
    ///   - target: Its target, whose fields may hold `{q}` for the command.
    /// - Returns: `true` when the verb needs a query, so the panel asks for one instead of running it.
    public func needsQuery(_ verb: Verb, target: Target?) -> Bool {
        guard verb.open == nil else { return false }
        guard let run = verb.run else { return true }
        return run.usesQuery || run.fields.contains { target?.fields[$0]?.usesQuery == true }
    }
}
