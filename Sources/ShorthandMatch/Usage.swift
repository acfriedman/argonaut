/// How often each phrase has run, so the panel can offer what you're most likely to type next.
///
/// It's a plain tally kept on this Mac, never in the phrases file, so it orders rows without changing
/// what any phrase does. Phrases that differ only in case count as one, under the spelling used last.
public struct Usage: Sendable, Hashable, Codable {
    /// How many times each phrase has run, keyed by the phrase as the panel ran it.
    public private(set) var counts: [String: Int]

    /// Starts a tally.
    ///
    /// - Parameter counts: How many times each phrase has run.
    public init(counts: [String: Int] = [:]) {
        self.counts = merged(counts)
    }

    /// Reads a saved tally, merging phrases that differ only in case.
    ///
    /// - Parameter decoder: The decoder.
    /// - Throws: `DecodingError` when the saved tally isn't one.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(counts: container.decode([String: Int].self, forKey: .counts))
    }

    /// Counts one more run of a phrase.
    ///
    /// - Parameter phrase: The phrase, its words separated by spaces.
    public mutating func record(_ phrase: String) {
        let words = phrase.split(whereSeparator: \.isWhitespace)
        guard !words.isEmpty else { return }
        let spelling = words.joined(separator: " ")
        let earlier = counts.keys.filter { $0.lowercased() == spelling.lowercased() }
        let total = earlier.reduce(0) { $0 + (counts.removeValue(forKey: $1) ?? 0) }
        counts[spelling] = total + 1
    }

    /// The phrases that continue what's typed, most used first.
    ///
    /// - Parameter text: The text as typed, where a trailing space means the last word is done.
    /// - Returns: Each phrase whose words start with the typed words, the last of which may be partial,
    ///   with its count; ties are alphabetical. With nothing typed, every phrase.
    public func continuations(of text: String) -> [(phrase: String, count: Int)] {
        let words = text.split(whereSeparator: \.isWhitespace).map { $0.lowercased() }
        let endsInSpace = text.last?.isWhitespace ?? true
        let complete = endsInSpace ? words : Array(words.dropLast())
        let partial = endsInSpace ? nil : words.last
        return counts
            .filter { extends($0.key, complete: complete, partial: partial) }
            .map { (phrase: $0.key, count: $0.value) }
            .sorted { ($1.count, $0.phrase) < ($0.count, $1.phrase) }
    }

    /// The phrases with a word starting with each typed word, in order, most used first, which finds
    /// `ff gh SwiftLucid` from `swiftl`.
    ///
    /// - Parameter text: The text as typed.
    /// - Returns: Each such phrase with its count; ties are alphabetical. With nothing typed, none.
    public func phrases(containing text: String) -> [(phrase: String, count: Int)] {
        let typed = text.split(whereSeparator: \.isWhitespace).map { $0.lowercased() }
        guard !typed.isEmpty else { return [] }
        return counts
            .filter { contains($0.key, typed) }
            .map { (phrase: $0.key, count: $0.value) }
            .sorted { ($1.count, $0.phrase) < ($0.count, $1.phrase) }
    }

    /// Whether each typed word starts some word of a phrase, in order.
    ///
    /// - Parameters:
    ///   - phrase: A phrase that has run.
    ///   - typed: The typed words, in lowercase.
    /// - Returns: `true` when they all do, ignoring case.
    private func contains(_ phrase: String, _ typed: [String]) -> Bool {
        var words = phrase.split(whereSeparator: \.isWhitespace).map { $0.lowercased() }[...]
        for word in typed {
            guard let index = words.firstIndex(where: { $0.hasPrefix(word) }) else { return false }
            words = words[(index + 1)...]
        }
        return true
    }

    /// How many runs began with some words, which is how likely a row that completes to them is.
    ///
    /// - Parameter words: The words, such as a verb and target.
    /// - Returns: The total count of phrases that start with them.
    public func count(startingWith words: [String]) -> Int {
        let complete = words.map { $0.lowercased() }
        return counts.filter { extends($0.key, complete: complete, partial: nil) }.values.reduce(0, +)
    }

    /// Whether a phrase starts with the typed words.
    ///
    /// - Parameters:
    ///   - phrase: A phrase that has run.
    ///   - complete: The words typed in full, in lowercase.
    ///   - partial: The word being typed, in lowercase, or `nil`.
    /// - Returns: `true` when the phrase's words match the complete ones and the next starts with the partial
    ///   one, ignoring case.
    private func extends(_ phrase: String, complete: [String], partial: String?) -> Bool {
        let words = phrase.split(whereSeparator: \.isWhitespace).map { $0.lowercased() }
        guard words.count >= complete.count + (partial == nil ? 0 : 1),
              Array(words.prefix(complete.count)) == complete else { return false }
        guard let partial else { return true }
        return words[complete.count].hasPrefix(partial)
    }
}

/// Folds phrases that differ only in case into one, under the spelling that ran most.
///
/// - Parameter counts: The counts, perhaps with such phrases apart.
/// - Returns: The counts with one entry per phrase, ignoring case.
private func merged(_ counts: [String: Int]) -> [String: Int] {
    Dictionary(grouping: counts, by: { $0.key.lowercased() }).values.reduce(into: [:]) { result, spellings in
        guard let kept = spellings.max(by: { ($0.value, $0.key) < ($1.value, $1.key) }) else { return }
        result[kept.key] = spellings.reduce(0) { $0 + $1.value }
    }
}
