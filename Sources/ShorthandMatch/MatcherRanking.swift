import ShorthandConfig

extension Matcher {
    /// The row for an alias typed as the first word, which runs its phrase.
    ///
    /// - Parameter alias: The alias.
    /// - Returns: A row named like its phrase and keyed by the alias, or one saying why its phrase can't run.
    func candidate(for alias: Alias) -> Candidate {
        switch resolver.resolve(alias.key) {
        case let .success(resolution):
            row(
                id: "alias:\(alias.key)",
                words: [alias.key],
                resolution: resolution,
                completion: alias.key + " ",
                uses: nil
            )
        case let .failure(unresolved):
            Candidate(
                id: "alias:\(alias.key)",
                key: alias.key,
                title: unresolved.reason,
                detail: "",
                note: nil,
                outcome: .unavailable,
                completion: alias.key + " ",
                location: alias.location,
                phrase: nil,
                uses: nil
            )
        }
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
    func rank(_ word: String, key: String, title: String) -> Int? {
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
    func isSubsequence(_ word: String, of text: String) -> Bool {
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
