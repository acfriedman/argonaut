/// Turns a parsed file's tables into verbs and targets, checking each against the rules, so every problem
/// is found in one pass with where it is.
///
/// A bad entry is left out and the rest loads, so one typo never empties the vocabulary.
struct VocabularyReader {
    /// The keys a verb may have.
    private static let verbKeys: Set = ["title", "takes", "open", "query", "with", "run", "default"]

    /// The keys a verb may have, as a problem lists them.
    private static let verbKeyList = "title, takes, open, query, with, run, and default"

    /// The path problems name.
    let file: String

    /// The problems found so far.
    private var problems: [Problem] = []

    /// Starts reading a file.
    ///
    /// - Parameter file: The path problems name.
    init(file: String) {
        self.file = file
    }

    /// Reads the root table's verbs and collections.
    ///
    /// - Parameter root: The file's root table.
    /// - Returns: The vocabulary, with every problem found.
    mutating func read(_ root: TOMLTable) -> Vocabulary {
        var collections: [TargetCollection] = []
        var verbsEntry: TOMLEntry?
        for entry in root.entries {
            switch entry.key {
            case "include":
                report(.error, "`include` isn't supported yet; it arrives with sharing.", at: entry.position)
            case "verbs":
                verbsEntry = entry
            default:
                if let collection = readCollection(entry) {
                    collections.append(collection)
                }
            }
        }
        var verbs: [Verb] = []
        if let verbsEntry {
            verbs = readVerbs(verbsEntry, collections: collections)
        }
        check(verbs: verbs, collections: collections)
        return Vocabulary(verbs: verbs, collections: collections, problems: problems, isParsed: true)
    }

    /// Reads a collection of targets.
    ///
    /// - Parameter entry: The collection's entry in the root table.
    /// - Returns: The collection, or `nil` when its name or shape is wrong.
    private mutating func readCollection(_ entry: TOMLEntry) -> TargetCollection? {
        guard case let .table(table) = entry.node.value else {
            report(
                .error,
                "`\(entry.key)` must be a table: `[verbs]`, or targets such as `[sites]`.",
                at: entry.position
            )
            return nil
        }
        guard isKey(entry.key) else {
            report(
                .error,
                "`\(entry.key)` needs a name of lowercase letters, digits, `-`, and `_`.",
                at: entry.position
            )
            return nil
        }
        var targets: [Target] = []
        for targetEntry in table.entries {
            if let target = readTarget(targetEntry, collection: entry.key) {
                targets.append(target)
            }
        }
        return TargetCollection(name: entry.key, targets: targets, location: location(entry.position))
    }

    /// Reads a target and its fields.
    ///
    /// - Parameters:
    ///   - entry: The target's entry in its collection.
    ///   - collection: The collection's name.
    /// - Returns: The target, or `nil` when its key, a field, or a field's template is wrong.
    private mutating func readTarget(_ entry: TOMLEntry, collection: String) -> Target? {
        let key = entry.key
        guard isKey(key) else {
            report(.error, "`\(key)` needs a key of lowercase letters, digits, `-`, and `_`.", at: entry.position)
            return nil
        }
        guard case let .table(table) = entry.node.value else {
            report(.error, "`\(key)` must be a table of fields, as in `\(key) = { url = \"…\" }`.", at: entry.position)
            return nil
        }
        guard let (fields, title) = readFields(of: key, in: table) else { return nil }
        return Target(
            key: key,
            collection: collection,
            title: title ?? key,
            fields: fields,
            location: location(entry.position)
        )
    }

    /// Reads a target's fields, each a template that may use only the query.
    ///
    /// - Parameters:
    ///   - key: The target's key, which problems name.
    ///   - table: The target's table.
    /// - Returns: The fields by name and the title, or `nil` when a field is wrong.
    private mutating func readFields(
        of key: String,
        in table: TOMLTable
    ) -> (fields: [String: Template], title: String?)? {
        var fields: [String: Template] = [:]
        var title: String?
        for field in table.entries {
            guard case let .string(text) = field.node.value else {
                report(.error, "`\(key)`'s `\(field.key)` must be a string.", at: field.position)
                return nil
            }
            guard field.key != "q" else {
                report(
                    .error,
                    "`q` stands for the query, so `\(key)` can't have a field named `q`.",
                    at: field.position
                )
                return nil
            }
            guard isKey(field.key) else {
                report(
                    .error,
                    "`\(key)`'s `\(field.key)` needs a name of lowercase letters, digits, `-`, and `_`.",
                    at: field.position
                )
                return nil
            }
            if field.key == "title" {
                title = text
                fields["title"] = Template(parts: [.text(text)])
                continue
            }
            guard let template = readTemplate(text, named: field.key, of: key, at: field.position) else { return nil }
            guard template.fields.isEmpty else {
                report(
                    .error,
                    "`\(key)`'s `\(field.key)` names `{\(template.fields[0])}`, but a field can use only `{q}`.",
                    at: field.position
                )
                return nil
            }
            fields[field.key] = template
        }
        return (fields, title)
    }

    /// Reads every verb under `[verbs]`.
    ///
    /// - Parameters:
    ///   - entry: The `verbs` entry in the root table.
    ///   - collections: The collections, which verbs take by name.
    /// - Returns: The verbs that loaded, in the order the file writes them.
    private mutating func readVerbs(_ entry: TOMLEntry, collections: [TargetCollection]) -> [Verb] {
        guard case let .table(table) = entry.node.value else {
            report(.error, "`verbs` must be a table, with each verb under it, as in `[verbs.ff]`.", at: entry.position)
            return []
        }
        var verbs: [Verb] = []
        for verbEntry in table.entries {
            if let verb = readVerb(verbEntry, collections: collections, earlier: verbs) {
                verbs.append(verb)
            }
        }
        return verbs
    }

    /// Reads a verb and checks its keys against each other.
    ///
    /// - Parameters:
    ///   - entry: The verb's entry under `verbs`.
    ///   - collections: The collections, which the verb's `takes` must name.
    ///   - earlier: The verbs read before it, which a second `default` for a collection clashes with.
    /// - Returns: The verb, or `nil` when anything about it is wrong.
    private mutating func readVerb(_ entry: TOMLEntry, collections: [TargetCollection], earlier: [Verb]) -> Verb? {
        let key = entry.key
        guard isKey(key) else {
            report(.error, "Verb `\(key)` needs a key of lowercase letters, digits, `-`, and `_`.", at: entry.position)
            return nil
        }
        guard case let .table(table) = entry.node.value else {
            report(.error, "Verb `\(key)` must be a table, as in `[verbs.\(key)]`.", at: entry.position)
            return nil
        }
        guard let settings = readSettings(of: key, in: table) else { return nil }
        var templates: [String: Template] = [:]
        for name in ["open", "query", "run"] {
            guard let text = settings.strings[name], let position = settings.positions[name] else { continue }
            guard let template = readTemplate(text, named: name, of: key, at: position) else { return nil }
            templates[name] = template
        }
        let verb = Verb(
            key: key,
            title: settings.strings["title"] ?? key,
            takes: settings.strings["takes"],
            open: templates["open"],
            query: templates["query"],
            app: settings.strings["with"],
            run: templates["run"],
            isDefault: settings.isDefault,
            location: location(entry.position)
        )
        guard let problem = rule(broken: verb, collections: collections, earlier: earlier) else { return verb }
        report(.error, problem, at: entry.position)
        return nil
    }

    /// Reads a verb's keys, checking each is one a verb has and of the right type.
    ///
    /// - Parameters:
    ///   - key: The verb's key, which problems name.
    ///   - table: The verb's table.
    /// - Returns: The verb's settings, or `nil` when a key is unknown or the wrong type.
    private mutating func readSettings(of key: String, in table: TOMLTable) -> VerbSettings? {
        var settings = VerbSettings()
        for field in table.entries {
            switch (field.key, field.node.value) {
            case let ("default", .boolean(value)):
                settings.isDefault = value
            case ("default", _):
                report(.error, "`\(key)`'s `default` must be `true` or `false`.", at: field.position)
                return nil
            case let (name, .string(text)) where Self.verbKeys.contains(name):
                settings.strings[name] = text
                settings.positions[name] = field.position
            case let (name, _) where Self.verbKeys.contains(name):
                report(.error, "`\(key)`'s `\(name)` must be a string.", at: field.position)
                return nil
            default:
                report(
                    .error,
                    "`\(key)` has an unknown key `\(field.key)`; a verb has \(Self.verbKeyList).",
                    at: field.position
                )
                return nil
            }
        }
        return settings
    }

    /// Reads a template, reporting a mistake in it.
    ///
    /// - Parameters:
    ///   - text: The template as written.
    ///   - name: The key it is the value of.
    ///   - owner: The verb or target it belongs to.
    ///   - position: Where it is written.
    /// - Returns: The template, or `nil` when it has a mistake.
    private mutating func readTemplate(
        _ text: String,
        named name: String,
        of owner: String,
        at position: Position
    ) -> Template? {
        do {
            return try Template(text)
        } catch {
            report(.error, "`\(owner)`'s `\(name)`: \(error.message)", at: position)
            return nil
        }
    }

    /// The first rule a verb breaks, so a verb that can't run is left out with a reason.
    ///
    /// - Parameters:
    ///   - verb: The verb.
    ///   - collections: The collections its `takes` must name.
    ///   - earlier: The verbs before it, which a second `default` for a collection clashes with.
    /// - Returns: The problem, or `nil` when the verb keeps every rule.
    private func rule(broken verb: Verb, collections: [TargetCollection], earlier: [Verb]) -> String? {
        let key = verb.key
        if verb.run != nil, verb.open != nil || verb.query != nil || verb.app != nil {
            return "`\(key)` has `run`, so it can't also have `open`, `query`, or `with`."
        }
        if verb.run == nil, verb.open == nil, verb.query == nil {
            return "`\(key)` needs `open`, `query`, or `run`."
        }
        if verb.open?.usesQuery == true {
            return "`\(key)`'s `open` uses `{q}`, which only `query` gets; move it there."
        }
        if let query = verb.query, !query.usesQuery, query.fields.isEmpty {
            return "`\(key)`'s `query` never uses `{q}`, so the query would be lost."
        }
        guard let takes = verb.takes else {
            let used = [verb.open, verb.query, verb.run].compactMap(\.self).flatMap(\.fields)
            if let field = used.first {
                return "`\(key)` uses `{\(field)}` but takes no collection to fill it from."
            }
            return verb.isDefault ? "`\(key)` is `default` but takes no collection, so nothing can run it." : nil
        }
        guard collections.contains(where: { $0.name == takes }) else {
            return "`\(key)` takes `\(takes)`, but no collection has that name."
        }
        if verb.isDefault, let other = earlier.first(where: { $0.isDefault && $0.takes == takes }) {
            return "`\(key)` and `\(other.key)` are both `default` for `\(takes)`; only one can be."
        }
        return nil
    }
}

extension VocabularyReader {
    /// Warns about what loaded but is probably not what was meant: a collection no verb takes, a target
    /// missing a field a verb opens, and keys typed on their own that mean two things.
    ///
    /// - Parameters:
    ///   - verbs: The verbs that loaded.
    ///   - collections: The collections that loaded.
    private mutating func check(verbs: [Verb], collections: [TargetCollection]) {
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

    /// Records a problem at a position in the file.
    ///
    /// - Parameters:
    ///   - severity: How much it matters.
    ///   - message: What is wrong.
    ///   - position: Where it is.
    private mutating func report(_ severity: Problem.Severity, _ message: String, at position: Position) {
        report(severity, message, at: location(position))
    }

    /// Records a problem at a location.
    ///
    /// - Parameters:
    ///   - severity: How much it matters.
    ///   - message: What is wrong.
    ///   - location: Where it is.
    private mutating func report(_ severity: Problem.Severity, _ message: String, at location: Location) {
        problems.append(Problem(severity: severity, message: message, location: location))
    }

    /// The location of a position in this file.
    ///
    /// - Parameter position: The position.
    /// - Returns: The location, naming the file.
    private func location(_ position: Position) -> Location {
        Location(file: file, line: position.line, column: position.column)
    }
}

/// A verb's keys as written, before their templates are read, so the verb can be checked as a whole.
private struct VerbSettings {
    /// The string keys by name.
    var strings: [String: String] = [:]

    /// Where each string key is written.
    var positions: [String: Position] = [:]

    /// Whether `default = true`.
    var isDefault = false
}
