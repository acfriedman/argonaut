/// How often each phrase has run, so the panel can offer what you're most likely to type next.
///
/// It's a plain tally kept on this Mac, never in the phrases file, so it orders rows without changing
/// what any phrase does.
public struct Usage: Sendable, Hashable, Codable {
    /// How many times each phrase has run, keyed by the phrase as the panel ran it.
    public private(set) var counts: [String: Int]

    /// Starts a tally.
    ///
    /// - Parameter counts: How many times each phrase has run.
    public init(counts: [String: Int] = [:]) {
        self.counts = counts
    }

    /// Counts one more run of a phrase.
    ///
    /// - Parameter phrase: The phrase, its words separated by spaces.
    public mutating func record(_ phrase: String) {
        let words = phrase.split(whereSeparator: \.isWhitespace)
        guard !words.isEmpty else { return }
        counts[words.joined(separator: " "), default: 0] += 1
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
