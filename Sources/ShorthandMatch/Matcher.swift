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
}

/// Turns typed text into the rows the panel lists, following the part of the phrase being typed.
///
/// While the first word is typed, rows are verbs and the targets of collections with a default verb.
/// After a verb that takes a collection, they are its targets. After that, the one row is the phrase.
public struct Matcher: Sendable {
    /// One row and what it is sorted by.
    private struct Ranked {
        /// How well the word matched, best first.
        let rank: Int

        /// Verbs before targets.
        let group: Int

        /// File order.
        let order: Int

        /// The row.
        let candidate: Candidate
    }

    /// Resolves phrases and the rows that preview them.
    public let resolver: Resolver

    /// The verbs and targets rows come from.
    public var vocabulary: Vocabulary {
        resolver.vocabulary
    }

    /// Makes a matcher.
    ///
    /// - Parameter resolver: Resolves phrases and the rows that preview them.
    public init(resolver: Resolver) {
        self.resolver = resolver
    }

    /// The rows for typed text, best first.
    ///
    /// - Parameter text: The text as typed, where a trailing space means the last word is done.
    /// - Returns: The rows; with nothing typed, every verb in file order.
    public func candidates(for text: String) -> [Candidate] {
        let words = text.split(whereSeparator: \.isWhitespace).map(String.init)
        let endsInSpace = text.last?.isWhitespace ?? false
        guard let first = words.first else {
            return firstWords(matching: "")
        }
        if words.count == 1, !endsInSpace {
            return firstWords(matching: first)
        }
        let choosingTarget = words.count == 1 || (words.count == 2 && !endsInSpace)
        if choosingTarget, let verb = vocabulary.verb(first.lowercased()),
           let collection = verb.takes.flatMap(vocabulary.collection) {
            return targets(in: collection, for: verb, matching: words.count == 2 ? words[1] : "")
        }
        return [phrase(text, words: words)]
    }

    /// Rows for the first word: verbs, and targets that run their collection's default verb.
    ///
    /// - Parameter word: The word so far.
    /// - Returns: The matching rows, best first; for an empty word, every verb in file order.
    private func firstWords(matching word: String) -> [Candidate] {
        var ranked: [Ranked] = []
        for (order, verb) in vocabulary.verbs.enumerated() {
            guard let rank = rank(word, key: verb.key, title: verb.title) else { continue }
            ranked.append(Ranked(rank: rank, group: 0, order: order, candidate: candidate(for: verb)))
        }
        if !word.isEmpty {
            var order = 0
            for collection in vocabulary.collections {
                guard let verb = vocabulary.defaultVerb(for: collection.name) else { continue }
                for target in collection.targets {
                    order += 1
                    guard let rank = rank(word, key: target.key, title: target.title) else { continue }
                    let row = candidate(for: target, with: verb, completion: "\(target.key) ")
                    ranked.append(Ranked(rank: rank, group: 1, order: order, candidate: row))
                }
            }
        }
        return sorted(ranked)
    }

    /// The row for a verb typed as the first word.
    ///
    /// - Parameter verb: The verb.
    /// - Returns: A row that completes the verb when it needs a target or a search, and runs it otherwise.
    private func candidate(for verb: Verb) -> Candidate {
        let detail: String
        let outcome: Candidate.Outcome
        if let takes = verb.takes {
            (detail, outcome) = ("Choose from \(takes)", .complete)
        } else if verb.open == nil, verb.run == nil {
            (detail, outcome) = ("Type a search", .complete)
        } else {
            switch resolver.resolve(verb, target: nil, query: nil) {
            case let .success(resolution): (detail, outcome) = (resolution.action.summary, .perform(resolution.action))
            case let .failure(unresolved): (detail, outcome) = (unresolved.reason, .unavailable)
            }
        }
        return Candidate(
            id: "verb:\(verb.key)",
            key: verb.key,
            title: verb.title,
            detail: detail,
            note: nil,
            outcome: outcome,
            completion: "\(verb.key) ",
            location: verb.location
        )
    }

    /// Rows for a verb's target.
    ///
    /// - Parameters:
    ///   - collection: The collection the verb takes.
    ///   - verb: The verb.
    ///   - word: The target's word so far.
    /// - Returns: The matching targets, best first; for an empty word, all of them in file order.
    private func targets(in collection: TargetCollection, for verb: Verb, matching word: String) -> [Candidate] {
        var ranked: [Ranked] = []
        for (order, target) in collection.targets.enumerated() {
            guard let rank = rank(word, key: target.key, title: target.title) else { continue }
            let row = candidate(for: target, with: verb, completion: "\(verb.key) \(target.key) ")
            ranked.append(Ranked(rank: rank, group: 0, order: order, candidate: row))
        }
        return sorted(ranked)
    }

    /// How well a word matches a key and title, so exact keys always come first.
    ///
    /// - Parameters:
    ///   - word: The word typed.
    ///   - key: The key.
    ///   - title: The title.
    /// - Returns: 0 for the exact key, 1 for a prefix of the key, 2 for a prefix of a word in the title,
    ///   3 for the word's letters in order anywhere in the key or title, 4 for an empty word, or `nil`
    ///   for no match.
    private func rank(_ word: String, key: String, title: String) -> Int? {
        let word = word.lowercased()
        let title = title.lowercased()
        if word.isEmpty {
            return 4
        }
        if key == word {
            return 0
        }
        if key.hasPrefix(word) {
            return 1
        }
        if title.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).contains(where: { $0.hasPrefix(word) }) {
            return 2
        }
        if isSubsequence(word, of: key) || isSubsequence(word, of: title) {
            return 3
        }
        return nil
    }

    /// Whether every character of a word appears in a text, in order.
    ///
    /// - Parameters:
    ///   - word: The word.
    ///   - text: The text.
    /// - Returns: `true` when they do.
    private func isSubsequence(_ word: String, of text: String) -> Bool {
        var remaining = word[...]
        for character in text where character == remaining.first {
            remaining = remaining.dropFirst()
            if remaining.isEmpty {
                return true
            }
        }
        return remaining.isEmpty
    }

    /// The row for a target, run with a verb.
    ///
    /// - Parameters:
    ///   - target: The target.
    ///   - verb: The verb that runs it.
    ///   - completion: The text Tab completes to.
    /// - Returns: A row that runs the verb on the target, or says why it can't.
    private func candidate(for target: Target, with verb: Verb, completion: String) -> Candidate {
        let detail: String
        let outcome: Candidate.Outcome
        switch resolver.resolve(verb, target: target, query: nil) {
        case let .success(resolution): (detail, outcome) = (resolution.action.summary, .perform(resolution.action))
        case let .failure(unresolved): (detail, outcome) = (unresolved.reason, .unavailable)
        }
        return Candidate(
            id: "target:\(target.collection)/\(target.key)",
            key: target.key,
            title: target.title,
            detail: detail,
            note: nil,
            outcome: outcome,
            completion: completion,
            location: target.location
        )
    }

    /// Orders rows by how well they matched, then verbs before targets, then file order.
    ///
    /// - Parameter ranked: The rows.
    /// - Returns: The rows in that order.
    private func sorted(_ ranked: [Ranked]) -> [Candidate] {
        ranked.sorted { ($0.rank, $0.group, $0.order) < ($1.rank, $1.group, $1.order) }.map(\.candidate)
    }

    /// The one row for a phrase past its choices, which runs it or says why it can't.
    ///
    /// - Parameters:
    ///   - text: The phrase as typed.
    ///   - words: Its words.
    /// - Returns: The row.
    private func phrase(_ text: String, words: [String]) -> Candidate {
        switch resolver.resolve(text) {
        case let .success(resolution):
            let typedVerb = words[0].lowercased() == resolution.verb.key
            let keys = typedVerb ? [resolution.verb.key, resolution.target?.key].compactMap(\.self) : [words[0]]
            let titles = [resolution.verb.title, resolution.target?.title].compactMap(\.self)
            return Candidate(
                id: "phrase",
                key: keys.joined(separator: " "),
                title: titles.joined(separator: " · "),
                detail: resolution.action.summary,
                note: resolution.note,
                outcome: .perform(resolution.action),
                completion: text,
                location: resolution.target?.location ?? resolution.verb.location
            )
        case let .failure(unresolved):
            return Candidate(
                id: "phrase",
                key: words[0],
                title: unresolved.reason,
                detail: "",
                note: nil,
                outcome: .unavailable,
                completion: text,
                location: nil
            )
        }
    }
}
