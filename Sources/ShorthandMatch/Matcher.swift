import ShorthandConfig

/// Turns typed text into the rows the panel lists, following the part of the phrase being typed and
/// leading with what you've run most.
///
/// While the first word is typed, rows are verbs and the targets of collections with a default verb.
/// After a verb that takes a collection, they are its targets. After that, the row is the phrase. Phrases
/// from ``Usage`` that continue the text come next, most used first, and the rest are ordered by how often
/// they led to a run. Then come phrases with a word that starts with each typed word, so `swiftl` finds
/// `ff gh SwiftLucid`, and last the rows that only have the word's letters scattered through them. A row whose key is
/// exactly the word typed, or the phrase as typed, always stays first,
/// so the same keystrokes always do the same thing.
public struct Matcher: Sendable {
    /// The rows from the vocabulary, in the three places they go in the list.
    private struct Matches {
        /// Rows that stay first: a key typed exactly, or the phrase as typed.
        var pinned: [Candidate] = []

        /// Rows whose key or title starts with the word, or every row when the word is empty.
        var strong: [Candidate] = []

        /// Rows that only have the word's letters scattered through them, which go last.
        var weak: [Candidate] = []
    }

    /// One row and what it is sorted by.
    private struct Ranked {
        /// How well the word matched, best first.
        let rank: Int

        /// How many runs began the way the row completes.
        let uses: Int

        /// Verbs before targets.
        let group: Int

        /// File order.
        let order: Int

        /// The row.
        let candidate: Candidate
    }

    /// Resolves phrases and the rows that preview them.
    public let resolver: Resolver

    /// How often each phrase has run.
    public let usage: Usage

    /// The most rows to list, or `nil` for all of them.
    public let limit: Int?

    /// The verbs and targets rows come from.
    public var vocabulary: Vocabulary {
        resolver.vocabulary
    }

    /// Makes a matcher.
    ///
    /// - Parameters:
    ///   - resolver: Resolves phrases and the rows that preview them.
    ///   - usage: How often each phrase has run.
    ///   - limit: The most rows to list, or `nil` for all of them.
    public init(resolver: Resolver, usage: Usage = Usage(), limit: Int? = nil) {
        self.resolver = resolver
        self.usage = usage
        self.limit = limit
    }

    /// The rows for typed text, best first.
    ///
    /// - Parameter text: The text as typed, where a trailing space means the last word is done.
    /// - Returns: The rows, at most ``limit`` of them; with nothing typed, the most used phrases, then the verbs.
    public func candidates(for text: String) -> [Candidate] {
        let rows = matches(for: text)
        var seenIDs: Set<String> = []
        var seenPhrases: Set<String> = []
        var seenPlaces: Set<String> = []
        let continuing = predictions(usage.continuations(of: text))
        let elsewhere = predictions(usage.phrases(containing: text))
        let ordered = rows.pinned + continuing + rows.strong + elsewhere + rows.weak
        let merged = ordered.filter { row in
            guard seenIDs.insert(row.id).inserted else { return false }
            // A row that goes where a row above it goes is noise, whichever app opens it.
            if let place = row.place, !seenPlaces.insert(place).inserted {
                return false
            }
            guard let phrase = row.phrase?.lowercased() else { return true }
            return seenPhrases.insert(phrase).inserted
        }
        return limit.map { Array(merged.prefix($0)) } ?? merged
    }

    /// The rows from the vocabulary alone.
    ///
    /// - Parameter text: The text as typed.
    /// - Returns: The rows, sorted into where they go in the list.
    private func matches(for text: String) -> Matches {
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
        return Matches(pinned: [phrase(text, words: words)], strong: folderRows(words, endsInSpace: endsInSpace))
    }

    /// Rows for the first word: verbs, and targets that run their collection's default verb.
    ///
    /// - Parameter word: The word so far.
    /// - Returns: The matching rows, best first, sorted into where they go in the list.
    private func firstWords(matching word: String) -> Matches {
        var ranked: [Ranked] = []
        for (order, verb) in vocabulary.verbs.enumerated() {
            guard let rank = rank(word, key: verb.key, title: verb.title) else { continue }
            ranked.append(Ranked(
                rank: rank,
                uses: uses(verb.key),
                group: 0,
                order: order,
                candidate: candidate(for: verb)
            ))
        }
        if !word.isEmpty {
            var order = 0
            for collection in vocabulary.collections {
                guard let verb = vocabulary.defaultVerb(for: collection.name) else { continue }
                for target in collection.targets {
                    order += 1
                    guard let rank = rank(word, key: target.key, title: target.title) else { continue }
                    let row = candidate(for: target, with: verb, phrase: target.key)
                    ranked.append(Ranked(rank: rank, uses: uses(target.key), group: 1, order: order, candidate: row))
                }
            }
        }
        return sorted(ranked)
    }

    /// Rows for a verb's target.
    ///
    /// - Parameters:
    ///   - collection: The collection the verb takes.
    ///   - verb: The verb.
    ///   - word: The target's word so far.
    /// - Returns: The matching targets, best first, sorted into where they go in the list.
    private func targets(
        in collection: TargetCollection,
        for verb: Verb,
        matching word: String
    ) -> Matches {
        var ranked: [Ranked] = []
        for (order, target) in collection.targets.enumerated() {
            guard let rank = rank(word, key: target.key, title: target.title) else { continue }
            let phrase = "\(verb.key) \(target.key)"
            let row = candidate(for: target, with: verb, phrase: phrase)
            ranked.append(Ranked(rank: rank, uses: uses(phrase), group: 0, order: order, candidate: row))
        }
        return sorted(ranked)
    }

    /// How many runs began with a phrase's words.
    ///
    /// - Parameter phrase: The words, separated by spaces.
    /// - Returns: The count.
    private func uses(_ phrase: String) -> Int {
        usage.count(startingWith: phrase.split(separator: " ").map(String.init))
    }

    /// Orders rows with exact keys first, then by use, then by how well they matched, verbs before targets,
    /// and file order.
    ///
    /// - Parameter ranked: The rows.
    /// - Returns: The rows in that order, sorted into where they go in the list.
    private func sorted(_ ranked: [Ranked]) -> Matches {
        let rows = ranked.sorted { left, right in
            (left.rank == 0 ? 0 : 1, -left.uses, left.rank, left.group, left.order)
                < (right.rank == 0 ? 0 : 1, -right.uses, right.rank, right.group, right.order)
        }
        return Matches(
            pinned: rows.filter { $0.rank == 0 }.map(\.candidate),
            strong: rows.filter { $0.rank != 0 && $0.rank != 3 }.map(\.candidate),
            weak: rows.filter { $0.rank == 3 }.map(\.candidate)
        )
    }

    /// Rows for phrases that have run before, most used first.
    ///
    /// - Parameter used: The phrases with their counts, in order.
    /// - Returns: A row for each phrase that still resolves, up to ten.
    private func predictions(_ used: [(phrase: String, count: Int)]) -> [Candidate] {
        used.prefix(10).compactMap { used in
            guard case let .success(resolution) = resolver.resolve(used.phrase) else { return nil }
            let words = used.phrase.split(separator: " ").map(String.init)
            return row(
                id: "usage:\(used.phrase)",
                words: words,
                resolution: resolution,
                completion: used.phrase,
                uses: used.count
            )
        }
    }
}

extension Matcher {
    /// The row for a verb typed as the first word.
    ///
    /// - Parameter verb: The verb.
    /// - Returns: A row that opens the verb's app when it has one, completes the verb when it needs a target
    ///   or a search, and runs it otherwise.
    private func candidate(for verb: Verb) -> Candidate {
        let detail: String
        let outcome: Candidate.Outcome
        if let takes = verb.takes, let app = verb.app, verb.run == nil {
            // Return opens the app, as `ff` opens Firefox; Tab still completes to choose a target.
            (detail, outcome) = (app, .perform(.launch(app)))
        } else if let takes = verb.takes {
            (detail, outcome) = ("Choose from \(takes)", .complete)
        } else if resolver.needsQuery(verb, target: nil) {
            (detail, outcome) = ("Type a search", .complete)
        } else {
            switch resolver.resolve(verb, target: nil, query: nil) {
            case let .success(resolution): (detail, outcome) = (resolution.action.summary, .perform(resolution.action))
            case let .failure(unresolved): (detail, outcome) = (unresolved.reason, .unavailable)
            }
        }
        let runs = if case .perform = outcome {
            true
        } else {
            false
        }
        return Candidate(
            id: "verb:\(verb.key)",
            key: verb.key,
            title: verb.title,
            detail: detail,
            note: nil,
            outcome: outcome,
            completion: "\(verb.key) ",
            location: verb.location,
            phrase: runs ? verb.key : nil,
            uses: nil
        )
    }

    /// The row for a target, run with a verb.
    ///
    /// - Parameters:
    ///   - target: The target.
    ///   - verb: The verb that runs it.
    ///   - phrase: The phrase the row stands for, such as `ff te`, or `te` for a default verb.
    /// - Returns: A row that runs the verb on the target, or says why it can't.
    private func candidate(for target: Target, with verb: Verb, phrase: String) -> Candidate {
        let detail: String
        let outcome: Candidate.Outcome
        switch resolver.resolve(verb, target: target, query: nil) {
        case _ where resolver.needsQuery(verb, target: target): (detail, outcome) = ("Type a search", .complete)
        case let .success(resolution): (detail, outcome) = (resolution.action.summary, .perform(resolution.action))
        case let .failure(unresolved): (detail, outcome) = (unresolved.reason, .unavailable)
        }
        let runs = if case .perform = outcome {
            true
        } else {
            false
        }
        return Candidate(
            id: "target:\(target.collection)/\(target.key)",
            key: target.key,
            title: target.title,
            detail: detail,
            note: nil,
            outcome: outcome,
            completion: phrase + " ",
            location: target.location,
            phrase: runs ? phrase : nil,
            uses: nil
        )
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
            row(id: "phrase", words: words, resolution: resolution, completion: text, uses: nil)
        case let .failure(unresolved):
            Candidate(
                id: "phrase",
                key: words[0],
                title: unresolved.reason,
                detail: "",
                note: nil,
                outcome: .unavailable,
                completion: text,
                location: nil,
                phrase: nil,
                uses: nil
            )
        }
    }

    /// The row for a phrase that resolves, named by the verb when it was typed, the target, and the query.
    ///
    /// - Parameters:
    ///   - id: What tells the row apart from the others.
    ///   - words: The phrase's words.
    ///   - resolution: What the phrase resolves to.
    ///   - completion: The text Tab completes to.
    ///   - uses: How many times the phrase has run, for a row offered because of it.
    /// - Returns: The row, keyed by the phrase as it runs: its keys in lowercase, and its query unless the
    ///   phrase left it out.
    private func row(id: String, words: [String], resolution: Resolution, completion: String, uses: Int?) -> Candidate {
        let typedVerb = words[0].lowercased() == resolution.verb.key
        let keyCount = typedVerb && resolution.target != nil ? 2 : 1
        // A query the phrase left out isn't part of what runs, so the row and the tally drop it too; one that
        // went through folders is written with their names, so `repo lyc` and `repo lyceum` count as one.
        let walked = resolution.steps.map(\.name)
        let queryWords = resolution.note != nil ? [] : walked.isEmpty ? Array(words.dropFirst(keyCount)) : walked
        let query = walked.isEmpty ? [queryWords.joined(separator: " ")].filter { !$0.isEmpty } : walked
        let phrase = (words.prefix(keyCount).map { $0.lowercased() } + queryWords).joined(separator: " ")
        // Tab on a phrase that went through folders writes out the names it reached, ready for the next level.
        let completion = resolution.steps.last.map { phrase + ($0.isFolder ? " " : "") } ?? completion
        // A typed verb leads the title, so `ff gh` and `gh` don't read alike; a default verb stays unnamed.
        let names = typedVerb ? [resolution.verb.title, resolution.target?.title].compactMap(\.self)
            : [resolution.target?.title ?? resolution.verb.title]
        return Candidate(
            id: id,
            key: phrase,
            title: (names + query).joined(separator: " · "),
            detail: resolution.action.summary,
            note: resolution.note,
            outcome: .perform(resolution.action),
            completion: completion,
            location: resolution.target?.location ?? resolution.verb.location,
            phrase: phrase,
            uses: uses
        )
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
}
