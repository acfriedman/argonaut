import Foundation

/// Reads a phrases file and the files it includes into one vocabulary, so a personal file can build on a
/// team's file and override any entry in it.
///
/// Included files load first, in order, and the including file last. A later verb, target, or alias with
/// the same key replaces the earlier one whole, in the earlier one's place. Rules that need every file,
/// such as a verb's `takes` naming a collection, are checked once all are merged.
struct VocabularyLoader {
    /// Reads a file's text.
    private let text: (URL) throws -> String

    /// The verbs merged so far.
    private var verbs: [Verb] = []

    /// The collections merged so far.
    private var collections: [TargetCollection] = []

    /// The aliases merged so far.
    private var aliases: [Alias] = []

    /// The problems found so far.
    private var problems: [Problem] = []

    /// The files opened so far.
    private var files: [URL] = []

    /// Whether every file read so far parsed.
    private var isParsed = true

    /// Makes a loader.
    ///
    /// - Parameter text: Reads a file's text, throwing when it can't.
    init(reading text: @escaping (URL) throws -> String) {
        self.text = text
    }

    /// Reads a file with full trust, and the files it includes.
    ///
    /// - Parameters:
    ///   - file: The personal file.
    ///   - name: The path its problems name.
    /// - Returns: The merged vocabulary.
    mutating func load(_ file: URL, named name: String) -> Vocabulary {
        read(file, named: name, trust: .full, chain: [], from: nil)
        let known = Vocabulary(verbs: checkedVerbs(), collections: collections, problems: [], isParsed: true)
        check(verbs: known.verbs, collections: known.collections)
        let kept = aliases.filter { alias in
            guard let problem = known.aliasProblem(alias.key) else { return true }
            report(.error, "Alias `\(alias.key)`: \(problem)", at: alias.location)
            return false
        }
        return Vocabulary(
            verbs: known.verbs,
            collections: collections,
            aliases: kept,
            problems: problems,
            isParsed: isParsed,
            files: files
        )
    }

    /// Reads one file, the files it includes, and then merges its own entries over theirs.
    ///
    /// - Parameters:
    ///   - file: The file.
    ///   - name: The path its problems name.
    ///   - trust: What it may do.
    ///   - chain: The files that include it, outermost first, which it can't include again.
    ///   - include: The include that names it, or `nil` for the personal file.
    private mutating func read(_ file: URL, named name: String, trust: Trust, chain: [URL], from include: Include?) {
        files.append(file)
        let source: String
        do {
            source = try text(file)
        } catch {
            guard let include else {
                isParsed = false
                report(.error, "Couldn't read the file: \(error.localizedDescription)", at: start(of: name))
                return
            }
            report(.error, "Couldn't read `\(include.path)`: \(error.localizedDescription)", at: include.location)
            return
        }
        let root: TOMLTable
        do {
            root = try TOMLReader.read(source)
        } catch {
            isParsed = false
            let location = Location(file: name, line: error.position.line, column: error.position.column)
            problems.append(Problem(severity: .error, message: error.message, location: location))
            return
        }
        var reader = VocabularyReader(file: name, trust: trust)
        let contents = reader.read(root)
        problems += reader.problems
        let chain = chain + [Self.identity(of: file)]
        for included in contents.includes {
            let url = Self.resolve(included.path, from: file)
            guard !chain.contains(Self.identity(of: url)) else {
                report(
                    .error,
                    "`\(included.path)` includes this file again, which would never end.",
                    at: included.location
                )
                continue
            }
            let asked = included.trust ?? .web
            if asked > trust {
                report(
                    .warning,
                    "This file is trusted for web pages only, so `\(included.path)` is too.",
                    at: included.location
                )
            }
            read(url, named: url.path, trust: min(asked, trust), chain: chain, from: included)
        }
        merge(contents)
    }

    /// The start of a file, where a problem with the whole file points.
    ///
    /// - Parameter name: The path problems name.
    /// - Returns: Line 1, column 1.
    private func start(of name: String) -> Location {
        Location(file: name, line: 1, column: 1)
    }

    /// The file a URL names once links are followed, so a cycle through a link is still caught.
    ///
    /// - Parameter file: The file.
    /// - Returns: Its path with links resolved.
    private static func identity(of file: URL) -> URL {
        file.standardizedFileURL.resolvingSymlinksInPath()
    }

    /// Where an include points: an absolute path, a path from `~`, or one relative to the including file's
    /// folder.
    ///
    /// - Parameters:
    ///   - path: The path as written.
    ///   - file: The including file.
    /// - Returns: The included file.
    private static func resolve(_ path: String, from file: URL) -> URL {
        let expanded = (path as NSString).expandingTildeInPath
        guard !expanded.hasPrefix("/") else {
            return URL(fileURLWithPath: expanded).standardizedFileURL
        }
        return file.deletingLastPathComponent().appendingPathComponent(expanded).standardizedFileURL
    }

    /// Merges a file's entries over those merged before, each replacing the one with its key in place.
    ///
    /// - Parameter contents: What the file defines.
    private mutating func merge(_ contents: FileContents) {
        verbs = Self.replacing(verbs, with: contents.verbs, by: \.key)
        aliases = Self.replacing(aliases, with: contents.aliases, by: \.key)
        for collection in contents.collections {
            guard let index = collections.firstIndex(where: { $0.name == collection.name }) else {
                collections.append(collection)
                continue
            }
            let earlier = collections[index]
            collections[index] = TargetCollection(
                name: earlier.name,
                targets: Self.replacing(earlier.targets, with: collection.targets, by: \.key),
                location: earlier.location
            )
        }
    }

    /// Entries with later ones merged in: each replaces the earlier one with its key in place, and the rest
    /// go at the end.
    ///
    /// - Parameters:
    ///   - earlier: The entries so far.
    ///   - later: The entries to merge in.
    ///   - key: Each entry's key.
    /// - Returns: The merged entries.
    private static func replacing<Entry>(
        _ earlier: [Entry],
        with later: [Entry],
        by key: KeyPath<Entry, String>
    ) -> [Entry] {
        var merged = earlier
        for entry in later {
            if let index = merged.firstIndex(where: { $0[keyPath: key] == entry[keyPath: key] }) {
                merged[index] = entry
            } else {
                merged.append(entry)
            }
        }
        return merged
    }

    /// The merged verbs that keep the rules needing every file, reporting the rest.
    ///
    /// - Returns: The verbs whose `takes` names a collection, with at most one `default` per collection.
    private mutating func checkedVerbs() -> [Verb] {
        var kept: [Verb] = []
        for verb in verbs {
            if let problem = rule(broken: verb, earlier: kept) {
                report(.error, problem, at: verb.location)
            } else {
                kept.append(verb)
            }
        }
        return kept
    }

    /// The first rule a verb breaks against the merged files.
    ///
    /// - Parameters:
    ///   - verb: The verb.
    ///   - earlier: The verbs kept before it, which a second `default` for a collection clashes with.
    /// - Returns: The problem, or `nil` when the verb keeps every rule.
    private func rule(broken verb: Verb, earlier: [Verb]) -> String? {
        guard let takes = verb.takes else { return nil }
        guard collections.contains(where: { $0.name == takes }) else {
            return "`\(verb.key)` takes `\(takes)`, but no collection has that name."
        }
        if verb.isDefault, let other = earlier.first(where: { $0.isDefault && $0.takes == takes }) {
            return "`\(verb.key)` and `\(other.key)` are both `default` for `\(takes)`; only one can be."
        }
        return nil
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
}
