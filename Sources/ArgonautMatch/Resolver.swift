import ArgonautConfig
import Foundation

/// What running a phrase does, so the panel can show it before it happens and a launcher can do it.
public enum Action: Sendable, Hashable {
    /// Opens a web URL or a file, in the named app or the system's default.
    case open(URL, app: String?)

    /// Runs a shell command.
    case run(String)

    /// Opens an app on its own, by name or bundle identifier, as a verb with `with` does when typed alone.
    case launch(String)

    /// The action as the panel shows it: what opens and in which app, or the command.
    public var summary: String {
        switch self {
        case let .open(url, app):
            let place = url.isFileURL
                ? (url.path as NSString).abbreviatingWithTildeInPath
                : url.absoluteString.removingPercentEncoding ?? url.absoluteString
            return app.map { "\(place) in \($0)" } ?? place
        case let .run(command):
            return "$ \(command)"
        case let .launch(app):
            return app
        }
    }
}

/// A phrase that resolved, with what it does and what it was made of.
public struct Resolution: Sendable, Hashable {
    /// What running it does.
    public let action: Action

    /// The verb it runs.
    public let verb: Verb

    /// The target it runs on, or `nil` for a verb that takes none.
    public let target: Target?

    /// Something the panel should say about it, such as a query that was left out.
    public let note: String?

    /// What the query's words picked by the start of a name: the folders and file a folder path went through,
    /// or the one app a verb that opens apps found.
    public let steps: [FolderItem]

    /// The alias the phrase started with, or `nil` when it started with a verb or target.
    public let alias: Alias?

    /// Makes a resolution.
    ///
    /// - Parameters:
    ///   - action: What running it does.
    ///   - verb: The verb it runs.
    ///   - target: The target it runs on.
    ///   - remark: Something the panel should say about it.
    ///   - steps: The folders and file the query went through, or the app it found.
    ///   - alias: The alias the phrase started with.
    init(action: Action, verb: Verb, target: Target?, remark: String?, steps: [FolderItem] = [], alias: Alias? = nil) {
        self.action = action
        self.verb = verb
        self.target = target
        note = remark
        self.steps = steps
        self.alias = alias
    }
}

/// Why a phrase didn't resolve, said as a sentence for the panel or the terminal.
public struct Unresolved: Error, Sendable, Hashable {
    /// What is wrong.
    public let reason: String
}

/// Resolves a phrase exactly, word by word, so the same keystrokes always do the same thing.
public struct Resolver: Sendable {
    /// The verbs and targets phrases resolve against.
    public let vocabulary: Vocabulary

    /// The home folder, which a path starting with `~` starts from.
    public let home: String

    /// What folders hold, which a query that is a folder path goes through.
    public let folders: any Folders

    /// The apps on this Mac when the resolver was made, for a verb that opens them; none when no verb does.
    public let apps: [InstalledApp]

    /// Makes a resolver for a vocabulary.
    ///
    /// - Parameters:
    ///   - vocabulary: The verbs and targets phrases resolve against.
    ///   - home: The home folder, which a path starting with `~` starts from.
    ///   - folders: What folders hold, the disk unless a test stands in for it.
    public init(vocabulary: Vocabulary, home: String = NSHomeDirectory(), folders: any Folders = DiskFolders()) {
        self.vocabulary = vocabulary
        self.home = home
        self.folders = folders
        apps = vocabulary.verbs.contains(where: \.opensApps) ? InstalledApp.all(home: home, folders: folders) : []
    }

    /// Resolves a whole phrase: a verb, then a target if the verb takes one, then the query.
    ///
    /// - Parameter phrase: The phrase as typed; keys match in any case, and the query keeps its case.
    /// - Returns: What the phrase does, or why it does nothing.
    ///
    /// A first word that is no verb but a target in a collection with a default verb runs that verb.
    public func resolve(_ phrase: String) -> Result<Resolution, Unresolved> {
        let words = phrase.split(whereSeparator: \.isWhitespace).map(String.init)
        guard let first = words.first, let alias = vocabulary.alias(first.lowercased()) else {
            return resolveExpanded(phrase)
        }
        // An alias expands once, so one that starts with another alias, or itself, can't loop.
        return resolveExpanded(([alias.phrase] + words.dropFirst()).joined(separator: " ")).map { resolution in
            Resolution(
                action: resolution.action,
                verb: resolution.verb,
                target: resolution.target,
                remark: resolution.note,
                steps: resolution.steps,
                alias: alias
            )
        }
    }

    /// Resolves a phrase whose aliases, if it had any, are expanded.
    ///
    /// - Parameter phrase: The phrase.
    /// - Returns: What the phrase does, or why it does nothing.
    private func resolveExpanded(_ phrase: String) -> Result<Resolution, Unresolved> {
        let words = phrase.split(whereSeparator: \.isWhitespace).map(String.init)
        guard let first = words.first else {
            return .failure(Unresolved(reason: "Type a phrase."))
        }
        if let verb = vocabulary.verb(first.lowercased()) {
            guard let name = verb.takes else {
                return resolve(verb, target: nil, query: rest(of: words, from: 1))
            }
            guard words.count > 1 else {
                // A verb with an app, typed alone, opens the app: `ff` opens Firefox.
                if let app = verb.app, verb.run == nil {
                    if let refusal = refusal(of: .launch(app), verb: verb, target: nil) {
                        return .failure(refusal)
                    }
                    return .success(Resolution(action: .launch(app), verb: verb, target: nil, remark: nil))
                }
                return .failure(Unresolved(reason: "`\(verb.key)` needs a target from `\(name)`."))
            }
            guard let target = vocabulary.collection(name)?.target(words[1].lowercased()) else {
                return .failure(Unresolved(reason: "`\(name)` has no `\(words[1])`."))
            }
            return resolve(verb, target: target, query: rest(of: words, from: 2))
        }
        if let named = vocabulary.defaultTarget(first.lowercased()) {
            return resolve(named.verb, target: named.target, query: rest(of: words, from: 1))
        }
        return .failure(Unresolved(reason: "Nothing is named `\(first)`."))
    }

    /// The words after the first few, as the query.
    ///
    /// - Parameters:
    ///   - words: The phrase's words.
    ///   - index: The index of the query's first word.
    /// - Returns: The query, its words joined by single spaces, or `nil` when there are none.
    private func rest(of words: [String], from index: Int) -> String? {
        words.count > index ? words[index...].joined(separator: " ") : nil
    }

    /// Resolves a verb with its target and query.
    ///
    /// - Parameters:
    ///   - verb: The verb.
    ///   - target: Its target, or `nil` for a verb that takes none.
    ///   - query: The query, or `nil` for none.
    /// - Returns: What it does, or why it does nothing.
    ///
    /// With a query, the verb's `query` template is used; when it has none, or the target lacks a field
    /// it needs, `open` is used and the resolution's note says the query was left out. A verb or target
    /// from a file trusted for web pages only resolves to an `http` or `https` URL or nothing.
    public func resolve(_ verb: Verb, target: Target?, query: String?) -> Result<Resolution, Unresolved> {
        resolveTrusting(verb, target: target, query: query).flatMap { resolution in
            refusal(of: resolution.action, verb: verb, target: target).map { .failure($0) } ?? .success(resolution)
        }
    }

    /// Resolves a verb with its target and query, before the files' trust is checked.
    ///
    /// - Parameters:
    ///   - verb: The verb.
    ///   - target: Its target, or `nil` for a verb that takes none.
    ///   - query: The query, or `nil` for none.
    /// - Returns: What it does, or why it does nothing.
    private func resolveTrusting(_ verb: Verb, target: Target?, query: String?) -> Result<Resolution, Unresolved> {
        if verb.opensApps {
            return resolveApp(verb, query: query)
        }
        let fields = target?.fields ?? [:]
        if let run = verb.run {
            guard !needsQuery(verb, target: target) || !(query ?? "").isEmpty else {
                return .failure(Unresolved(reason: "`\(verb.key)` needs a search."))
            }
            guard let expansion = run.expand(fields: fields, query: query, home: home, asShell: true) else {
                return .failure(missing(run, verb: verb, target: target))
            }
            return .success(Resolution(action: .run(expansion.text), verb: verb, target: target, remark: nil))
        }
        var note: String?
        if let query, !query.isEmpty {
            if let template = verb.query {
                let absent = template.missingFields(in: fields)
                if absent.isEmpty, let base = folder(for: verb, target: target) {
                    let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
                    return walk(words, from: base).map { steps in
                        let path = ([base] + steps.map(\.name)).joined(separator: "/")
                        let action = Action.open(URL(fileURLWithPath: path), app: verb.app)
                        return Resolution(action: action, verb: verb, target: target, remark: nil, steps: steps)
                    }
                }
                if absent.isEmpty {
                    return open(template, verb: verb, target: target, query: query, remark: nil)
                }
                note = "`\(target?.key ?? verb.key)` has no `\(absent[0])`, so the query is left out."
            } else {
                note = "`\(verb.key)` doesn't search, so the query is left out."
            }
        }
        guard let template = verb.open else {
            return .failure(note.map { Unresolved(reason: $0) } ?? Unresolved(reason: "`\(verb.key)` needs a search."))
        }
        return open(template, verb: verb, target: target, query: nil, remark: note)
    }

    /// Fills in a template that opens something, and makes it a URL.
    ///
    /// - Parameters:
    ///   - template: The verb's `open` or `query` template.
    ///   - verb: The verb.
    ///   - target: Its target.
    ///   - query: The query, for a `query` template.
    ///   - remark: What to say about the resolution.
    /// - Returns: The resolution, or why the template can't be filled in or isn't a URL.
    private func open(
        _ template: Template,
        verb: Verb,
        target: Target?,
        query: String?,
        remark: String?
    ) -> Result<Resolution, Unresolved> {
        guard let expansion = template.expand(fields: target?.fields ?? [:], query: query, home: home, asShell: false)
        else {
            return .failure(missing(template, verb: verb, target: target))
        }
        let url: URL
        switch expansion.placement {
        case .url:
            guard let parsed = URL(string: expansion.text) else {
                return .failure(Unresolved(reason: "`\(expansion.text)` isn't a URL."))
            }
            url = parsed
        case .path, .shell:
            url = URL(fileURLWithPath: expansion.text)
        }
        return .success(Resolution(action: .open(url, app: verb.app), verb: verb, target: target, remark: remark))
    }

    /// Says which field a template needs that the target lacks.
    ///
    /// - Parameters:
    ///   - template: The template.
    ///   - verb: The verb it belongs to.
    ///   - target: The target that lacks the field.
    /// - Returns: The reason the phrase does nothing.
    private func missing(_ template: Template, verb: Verb, target: Target?) -> Unresolved {
        let field = template.missingFields(in: target?.fields ?? [:]).first ?? "a field"
        return Unresolved(reason: "`\(target?.key ?? verb.key)` has no `\(field)`, which `\(verb.key)` needs.")
    }

    /// Why an action is more than the files it came from may do, so a file someone else edits can't make
    /// this Mac open a path, drive another app through its URL scheme, or run a command.
    ///
    /// - Parameters:
    ///   - action: What the phrase would do.
    ///   - verb: The verb it came from.
    ///   - target: The target it came from, if any.
    /// - Returns: The reason, or `nil` when the action is allowed.
    public func refusal(of action: Action, verb: Verb, target: Target?) -> Unresolved? {
        let source: Location
        if verb.trust == .web {
            source = verb.location
        } else if let target, target.trust == .web {
            source = target.location
        } else {
            return nil
        }
        let what: String? = switch action {
        case let .open(url, _) where url.isFileURL:
            "open files"
        case let .open(url, _) where !["http", "https"].contains(url.scheme?.lowercased() ?? ""):
            "open `\(url.scheme ?? "")` links"
        case let .open(_, app):
            app.flatMap(Self.appProblem)
        case let .launch(app):
            Self.appProblem(app)
        case .run:
            "run commands"
        }
        let file = (source.file as NSString).abbreviatingWithTildeInPath
        return what.map { Unresolved(reason: "Can't \($0): `\(file)` is trusted for web pages only.") }
    }

    /// Why a web-only file can't name an app, which it may do only by name or bundle identifier, never by a
    /// path that could point into a checkout.
    ///
    /// - Parameter app: The app as `with` names it.
    /// - Returns: What the file can't do, or `nil` when the name is plain.
    private static func appProblem(_ app: String) -> String? {
        app.contains("/") ? "open an app by its path" : nil
    }

    /// The folder a verb's query goes into, one word per level, when its `query` is a path ending in `/{q}`.
    ///
    /// - Parameters:
    ///   - verb: The verb.
    ///   - target: Its target, whose fields the path may use.
    /// - Returns: The folder's path, or `nil` when the verb's query isn't a folder path, or the verb or
    ///   target comes from a file that may not open paths.
    public func folder(for verb: Verb, target: Target?) -> String? {
        guard verb.trust == .full, target?.trust ?? .full == .full, verb.run == nil, let template = verb.query,
              template.parts.last == .query,
              let expansion = template.expand(fields: target?.fields ?? [:], query: "", home: home, asShell: false),
              expansion.placement == .path, expansion.text.hasSuffix("/") else { return nil }
        return String(expansion.text.dropLast())
    }

    /// Goes down from a folder one level per word, each word picking the item named it, or else the first
    /// item whose name starts with it, ignoring case; several words can name an item with spaces in it.
    ///
    /// - Parameters:
    ///   - words: The words, one per level.
    ///   - base: The folder to start from.
    /// - Returns: The item each word picked, or why a word picks nothing.
    public func walk(_ words: [String], from base: String) -> Result<[FolderItem], Unresolved> {
        var path = base
        var steps: [FolderItem] = []
        var index = 0
        while index < words.count {
            if let last = steps.last, !last.isFolder {
                return .failure(Unresolved(reason: "`\(last.name)` is a file, so nothing is inside it."))
            }
            let items = folders.items(in: path)
            // The longest run of words that names an item exactly wins, so a name with spaces, such as
            // `Application Support`, takes all its words; otherwise one word picks by the start of a name.
            let exact = stride(from: words.count - index, through: 1, by: -1).lazy.compactMap { length in
                let name = words[index ..< index + length].joined(separator: " ").lowercased()
                return items.first { $0.name.lowercased() == name }.map { (item: $0, length: length) }
            }.first
            let wanted = words[index].lowercased()
            guard let pick = exact ?? items.first(where: { $0.name.lowercased().hasPrefix(wanted) }).map({ (
                item: $0,
                length: 1
            ) })
            else {
                let folder = (path as NSString).lastPathComponent
                return .failure(Unresolved(reason: "`\(folder)` has nothing named `\(words[index])`."))
            }
            steps.append(pick.item)
            path += "/" + pick.item.name
            index += pick.length
        }
        return .success(steps)
    }

    /// Whether a verb can't run without a query: it only searches, or its command uses `{q}`.
    ///
    /// - Parameters:
    ///   - verb: The verb.
    ///   - target: Its target, whose fields may hold `{q}` for the command.
    /// - Returns: `true` when the verb needs a query, so the panel asks for one instead of running it.
    public func needsQuery(_ verb: Verb, target: Target?) -> Bool {
        guard verb.open == nil else { return false }
        guard let run = verb.run else { return true }
        return run.usesQuery || run.fields.contains { target?.fields[$0]?.usesQuery == true }
    }
}
