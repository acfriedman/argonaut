import Foundation

extension VocabularyReader {
    /// Warns about what loaded but is probably not what was meant: a collection no verb takes, a target
    /// missing a field a verb opens, and keys typed on their own that mean two things.
    ///
    /// - Parameters:
    ///   - verbs: The verbs that loaded.
    ///   - collections: The collections that loaded.
    mutating func check(verbs: [Verb], collections: [TargetCollection]) {
        for collection in collections where !verbs.contains(where: { $0.takes == collection.name }) {
            report(
                .warning,
                "No verb takes `\(collection.name)`, so its targets can't be opened.",
                at: collection.location
            )
        }
        for verb in verbs {
            guard let open = verb.open,
                  let collection = collections.first(where: { $0.name == verb.takes }) else { continue }
            for target in collection.targets {
                guard let missing = open.missingFields(in: target.fields).first else { continue }
                report(.warning, "`\(target.key)` has no `\(missing)`, which `\(verb.key)` opens.", at: target.location)
            }
        }
        let vocabulary = Vocabulary(verbs: verbs, collections: collections, problems: [], isParsed: true)
        for verb in verbs {
            guard let clash = vocabulary.defaultTarget(verb.key) else { continue }
            report(
                .warning,
                "`\(verb.key)` is also a target in `\(clash.target.collection)`; typed on its own, it runs the verb.",
                at: verb.location
            )
        }
        var seen: [String: String] = [:]
        for collection in collections where vocabulary.defaultVerb(for: collection.name) != nil {
            for target in collection.targets {
                guard let first = seen[target.key] else {
                    seen[target.key] = collection.name
                    continue
                }
                report(
                    .warning,
                    "`\(target.key)` is also in `\(first)`, which wins when it is typed on its own.",
                    at: target.location
                )
            }
        }
    }

    /// Reads the aliases under `[aliases]`, each a key and the phrase it stands for.
    ///
    /// - Parameters:
    ///   - entry: The `aliases` entry in the root table.
    ///   - known: The verbs and targets, whose keys an alias can't take.
    /// - Returns: The aliases that loaded, in the order the file writes them.
    mutating func readAliases(_ entry: TOMLEntry, known: Vocabulary) -> [Alias] {
        guard case let .table(table) = entry.node.value else {
            report(.error, "`aliases` must be a table of keys and phrases, as in `[aliases]`.", at: entry.position)
            return []
        }
        var aliases: [Alias] = []
        for alias in table.entries {
            guard case let .string(phrase) = alias.node.value,
                  !phrase.trimmingCharacters(in: .whitespaces).isEmpty else {
                report(
                    .error,
                    "Alias `\(alias.key)` must be a phrase, as in `\(alias.key) = \"repo website\"`.",
                    at: alias.position
                )
                continue
            }
            if let problem = known.aliasProblem(alias.key) {
                report(.error, "Alias `\(alias.key)`: \(problem)", at: alias.position)
                continue
            }
            aliases.append(Alias(key: alias.key, phrase: phrase, location: location(alias.position)))
        }
        return aliases
    }

    /// Records a problem at a position in the file.
    ///
    /// - Parameters:
    ///   - severity: How much it matters.
    ///   - message: What is wrong.
    ///   - position: Where it is.
    mutating func report(_ severity: Problem.Severity, _ message: String, at position: Position) {
        report(severity, message, at: location(position))
    }

    /// Records a problem at a location.
    ///
    /// - Parameters:
    ///   - severity: How much it matters.
    ///   - message: What is wrong.
    ///   - location: Where it is.
    mutating func report(_ severity: Problem.Severity, _ message: String, at location: Location) {
        problems.append(Problem(severity: severity, message: message, location: location))
    }

    /// The location of a position in this file.
    ///
    /// - Parameter position: The position.
    /// - Returns: The location, naming the file.
    func location(_ position: Position) -> Location {
        Location(file: file, line: position.line, column: position.column)
    }
}
