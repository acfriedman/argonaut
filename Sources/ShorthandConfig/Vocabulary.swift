import Foundation

/// Every verb and target a phrases file defines, with the problems found reading it, so a phrase can be
/// resolved against one value.
public struct Vocabulary: Sendable, Hashable {
    /// A vocabulary with nothing in it, for before any file is read.
    public static let empty = Vocabulary(verbs: [], collections: [], problems: [], isParsed: true)

    /// The verbs, in the order the file writes them.
    public let verbs: [Verb]

    /// The collections of targets, in the order the file writes them.
    public let collections: [TargetCollection]

    /// The aliases, each a short key for a phrase, in the order the file writes them.
    public let aliases: [Alias]

    /// What is wrong with the file, in the order found.
    public let problems: [Problem]

    /// Whether the file parsed as TOML, so a caller can keep an earlier vocabulary when it did not.
    public let isParsed: Bool

    /// Makes a vocabulary.
    ///
    /// - Parameters:
    ///   - verbs: The verbs.
    ///   - collections: The collections of targets.
    ///   - aliases: The aliases.
    ///   - problems: What is wrong with the file.
    ///   - isParsed: Whether the file parsed as TOML.
    init(verbs: [Verb], collections: [TargetCollection], aliases: [Alias] = [], problems: [Problem], isParsed: Bool) {
        self.verbs = verbs
        self.collections = collections
        self.aliases = aliases
        self.problems = problems
        self.isParsed = isParsed
    }

    /// Whether any problem is an error, as opposed to a warning.
    public var hasErrors: Bool {
        problems.contains { $0.severity == .error }
    }

    /// The verb with a key.
    ///
    /// - Parameter key: The key, in lowercase.
    /// - Returns: The verb, or `nil` when none has the key.
    public func verb(_ key: String) -> Verb? {
        verbs.first { $0.key == key }
    }

    /// The alias with a key.
    ///
    /// - Parameter key: The key, in lowercase.
    /// - Returns: The alias, or `nil` when none has the key.
    public func alias(_ key: String) -> Alias? {
        aliases.first { $0.key == key }
    }

    /// Why a key can't name a new alias, so the panel can say so before writing the file.
    ///
    /// - Parameter key: The key wanted, as typed.
    /// - Returns: The reason, or `nil` when the key is free.
    public func aliasProblem(_ key: String) -> String? {
        let key = key.lowercased()
        if !isKey(key) {
            return "A shortcut is lowercase letters, digits, `-`, and `_`."
        }
        if verb(key) != nil {
            return "`\(key)` is already a verb."
        }
        if let named = defaultTarget(key) {
            return "`\(key)` is already a target in `\(named.target.collection)`."
        }
        if alias(key) != nil {
            return "`\(key)` is already a shortcut."
        }
        return nil
    }

    /// The collection with a name.
    ///
    /// - Parameter name: The collection's name.
    /// - Returns: The collection, or `nil` when none has the name.
    public func collection(_ name: String) -> TargetCollection? {
        collections.first { $0.name == name }
    }

    /// The verb that runs for a collection's targets typed on their own.
    ///
    /// - Parameter collection: The collection's name.
    /// - Returns: The verb marked `default` that takes the collection, or `nil` when none is.
    public func defaultVerb(for collection: String) -> Verb? {
        verbs.first { $0.isDefault && $0.takes == collection }
    }

    /// The target a key typed on its own names, with the verb that runs for it.
    ///
    /// - Parameter key: The key, in lowercase.
    /// - Returns: The first target with the key in a collection that has a default verb, with that verb,
    ///   or `nil` when there is none.
    public func defaultTarget(_ key: String) -> (verb: Verb, target: Target)? {
        for collection in collections {
            guard let verb = defaultVerb(for: collection.name), let target = collection.target(key) else { continue }
            return (verb, target)
        }
        return nil
    }

    /// The same verbs and targets with other problems, so an app can keep a vocabulary that loaded while
    /// it shows why a newer file did not.
    ///
    /// - Parameter problems: The problems to show.
    /// - Returns: The vocabulary with those problems.
    public func withProblems(_ problems: [Problem]) -> Vocabulary {
        Vocabulary(verbs: verbs, collections: collections, aliases: aliases, problems: problems, isParsed: isParsed)
    }
}

/// Whether text can be a key, a field's name, or a collection's name: lowercase letters, digits, `-`, and `_`.
///
/// - Parameter text: The text.
/// - Returns: `true` when it is one or more of those.
func isKey(_ text: String) -> Bool {
    !text.isEmpty && text.unicodeScalars.allSatisfy { scalar in
        ("a" ... "z").contains(scalar) || ("0" ... "9").contains(scalar) || scalar == "-" || scalar == "_"
    }
}

/// A short key that stands for a phrase: `spkg` for `repo SwiftLucid Package.swift`.
///
/// Typed as a phrase's first word, it expands to its phrase, and any words after it follow, so `rl scripts`
/// with `rl` for `repo lyceum` runs `repo lyceum scripts`.
public struct Alias: Sendable, Hashable {
    /// The key typed for it.
    public let key: String

    /// The phrase it stands for.
    public let phrase: String

    /// Where the file defines it.
    public let location: Location
}

/// How to open something: `ff` opens a site in Firefox, `gr` opens a repo on GitHub.
public struct Verb: Sendable, Hashable {
    /// The key typed for it.
    public let key: String

    /// The name the panel shows.
    public let title: String

    /// The name of the collection whose targets it takes, or `nil` when it takes none.
    public let takes: String?

    /// What it opens without a query.
    public let open: Template?

    /// What it opens with a query.
    public let query: Template?

    /// The app that opens it, by name or bundle identifier, or `nil` for the system's default.
    public let app: String?

    /// The shell command it runs instead of opening anything.
    public let run: Template?

    /// Whether it runs for its collection's targets typed on their own.
    public let isDefault: Bool

    /// Where the file defines it.
    public let location: Location
}

/// What to open, from a collection: `te` in `sites`, `api` in `repos`.
public struct Target: Sendable, Hashable {
    /// The key typed for it.
    public let key: String

    /// The name of the collection it is in.
    public let collection: String

    /// The name the panel shows.
    public let title: String

    /// Its fields by name, each a template that may use the query, which verbs' templates fill in.
    public let fields: [String: Template]

    /// Where the file defines it.
    public let location: Location
}

/// A named group of targets, such as `sites`, which verbs take by name.
public struct TargetCollection: Sendable, Hashable {
    /// The name verbs take it by.
    public let name: String

    /// Its targets, in the order the file writes them.
    public let targets: [Target]

    /// Where the file first names it.
    public let location: Location

    /// The target with a key.
    ///
    /// - Parameter key: The key, in lowercase.
    /// - Returns: The target, or `nil` when none has the key.
    public func target(_ key: String) -> Target? {
        targets.first { $0.key == key }
    }
}

public extension Vocabulary {
    /// Where the phrases file lives when nothing says otherwise, a path a dotfiles repo can link into place.
    static var standardFile: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/shorthand/shorthand.toml")
    }

    /// The phrases file to read: `SHORTHAND_CONFIG` when it is set, and the standard file otherwise.
    static var defaultFile: URL {
        if let path = ProcessInfo.processInfo.environment["SHORTHAND_CONFIG"], !path.isEmpty {
            return URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
        }
        return standardFile
    }

    /// Reads a phrases file from disk.
    ///
    /// - Parameter file: The file.
    /// - Returns: Its vocabulary, or an empty one with a problem when the file can't be read.
    static func load(_ file: URL) -> Vocabulary {
        do {
            return try read(String(contentsOf: file, encoding: .utf8), file: file.path)
        } catch {
            let location = Location(file: file.path, line: 1, column: 1)
            let problem = Problem(
                severity: .error,
                message: "Couldn't read the file: \(error.localizedDescription)",
                location: location
            )
            return Vocabulary(verbs: [], collections: [], problems: [problem], isParsed: false)
        }
    }

    /// Reads a phrases file's text, so a file can be checked without touching the disk.
    ///
    /// - Parameters:
    ///   - source: The file's text.
    ///   - file: The path problems name.
    /// - Returns: The verbs and targets that loaded, and the problems with the rest.
    static func read(_ source: String, file: String) -> Vocabulary {
        let root: TOMLTable
        do {
            root = try TOMLReader.read(source)
        } catch {
            let location = Location(file: file, line: error.position.line, column: error.position.column)
            let problem = Problem(severity: .error, message: error.message, location: location)
            return Vocabulary(verbs: [], collections: [], problems: [problem], isParsed: false)
        }
        var reader = VocabularyReader(file: file)
        return reader.read(root)
    }
}
