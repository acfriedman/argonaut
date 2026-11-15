import Foundation
import ShorthandConfig

/// The verb and target a phrase's first words name, and how many words they take.
private struct Keyed {
    /// The verb.
    let verb: Verb

    /// Its target, or `nil` for a verb that takes none.
    let target: Target?

    /// How many words name them.
    let count: Int

    /// Whether the verb was typed, rather than run as a target's default.
    let typedVerb: Bool
}

extension Matcher {
    /// Rows for the items of the folder a phrase has reached, for a verb whose query is a folder path, so
    /// typing goes through folders the way a shell completes `cd`.
    ///
    /// - Parameters:
    ///   - typed: The phrase's words as typed, which may start with an alias.
    ///   - endsInSpace: Whether the last word is done.
    /// - Returns: A row for each item whose name starts with the word being typed, most used first, then
    ///   folders before files, each in Finder's order; none when the phrase isn't going through folders.
    func folderRows(_ typed: [String], endsInSpace: Bool) -> [Candidate] {
        let alias = typed.first.flatMap { vocabulary.alias($0.lowercased()) }
        let aliasWords = alias.map { $0.phrase.split(whereSeparator: \.isWhitespace).map(String.init) } ?? []
        let words = alias == nil ? typed : aliasWords + typed.dropFirst()
        guard let keyed = keyed(words), let base = resolver.folder(for: keyed.verb, target: keyed.target) else {
            return []
        }
        let query = Array(words.dropFirst(keyed.count))
        let done = endsInSpace ? query : Array(query.dropLast())
        let partial = endsInSpace ? "" : (query.last ?? "").lowercased()
        guard case let .success(steps) = resolver.walk(done, from: base), steps.last?.isFolder ?? true else {
            return []
        }
        let folder = ([base] + steps.map(\.name)).joined(separator: "/")
        let keys = words.prefix(keyed.count).map { $0.lowercased() }
        let names = keyed.typedVerb ? [keyed.verb.title, keyed.target?.title].compactMap(\.self)
            : [keyed.target?.title ?? keyed.verb.title]
        let matching = resolver.folders.items(in: folder)
            .filter { partial.isEmpty || $0.name.lowercased().hasPrefix(partial) }
        // Folders before files, since the listing is mostly for going deeper; use still outranks both.
        let rows = (matching.filter(\.isFolder) + matching.filter { !$0.isFolder })
            .enumerated()
            .map { order, item in
                let walked = steps.map(\.name) + [item.name]
                // A phrase that started with an alias keeps it, as `rl scripts` for `repo lyceum scripts`.
                let written = alias.map { [$0.key] + (keys + walked).dropFirst(aliasWords.count) } ?? keys + walked
                let phrase = written.joined(separator: " ")
                let path = folder + "/" + item.name
                let row = Candidate(
                    id: "folder:\(path)",
                    key: phrase,
                    title: (names + walked).joined(separator: " · "),
                    detail: (path as NSString).abbreviatingWithTildeInPath,
                    note: nil,
                    outcome: .perform(.open(URL(fileURLWithPath: path), app: keyed.verb.app)),
                    completion: phrase + (item.isFolder ? " " : ""),
                    location: keyed.verb.location,
                    phrase: phrase,
                    uses: nil
                )
                return (uses: usage.count(startingWith: written), order: order, row: row)
            }
        return rows.sorted { ($1.uses, $0.order) < ($0.uses, $1.order) }.map(\.row)
    }

    /// The verb and target a phrase's first words name.
    ///
    /// - Parameter words: The phrase's words.
    /// - Returns: The verb, its target, and how many words they take, or `nil` when the words name neither.
    private func keyed(_ words: [String]) -> Keyed? {
        guard let first = words.first?.lowercased() else { return nil }
        if let verb = vocabulary.verb(first) {
            guard let name = verb.takes else {
                return Keyed(verb: verb, target: nil, count: 1, typedVerb: true)
            }
            guard words.count > 1, let target = vocabulary.collection(name)?.target(words[1].lowercased()) else {
                return nil
            }
            return Keyed(verb: verb, target: target, count: 2, typedVerb: true)
        }
        guard let named = vocabulary.defaultTarget(first) else { return nil }
        return Keyed(verb: named.verb, target: named.target, count: 1, typedVerb: false)
    }
}
