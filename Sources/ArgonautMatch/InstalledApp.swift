import ArgonautConfig
import Foundation

/// An app on this Mac, which a verb with `apps = true` opens by name.
public struct InstalledApp: Sendable, Hashable {
    /// The app's name, as its file is named, without `.app`.
    public let name: String

    /// Where the app is.
    public let path: String

    /// Whether the app is offered while its name is typed; one that isn't, such as a system helper, opens
    /// only by its whole name.
    public let isListed: Bool

    /// Finds the apps in the folders macOS keeps apps in, and one folder further in, such as `Utilities`.
    ///
    /// - Parameters:
    ///   - home: The home folder, which has an `Applications` folder of its own.
    ///   - folders: What folders hold.
    /// - Returns: The apps by name, in Finder's order; of two with the same name, the one in `/Applications`,
    ///   then the one in the home folder.
    static func all(home: String, folders: any Folders) -> [InstalledApp] {
        var found: [InstalledApp] = []
        for folder in ["/Applications", home + "/Applications", "/System/Applications"] {
            for item in folders.items(in: folder) {
                let path = folder + "/" + item.name
                if let app = InstalledApp(item, in: folder, isListed: true) {
                    found.append(app)
                } else if item.isFolder {
                    found += folders.items(in: path).compactMap { InstalledApp($0, in: path, isListed: true) }
                }
            }
        }
        // Finder lives among about a hundred helpers nobody opens by hand, so only Finder is listed.
        let helpers = "/System/Library/CoreServices"
        found += folders.items(in: helpers).compactMap {
            InstalledApp($0, in: helpers, isListed: $0.name == "Finder.app")
        }
        var seen: Set<String> = []
        return found
            .filter { seen.insert($0.name.lowercased()).inserted }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Makes an app from a folder's item, or fails when the item isn't one.
    ///
    /// - Parameters:
    ///   - item: The item.
    ///   - folder: The folder's path.
    ///   - isListed: Whether the app is offered while its name is typed.
    private init?(_ item: FolderItem, in folder: String, isListed: Bool) {
        guard item.name.lowercased().hasSuffix(".app") else { return nil }
        name = String(item.name.dropLast(4))
        path = folder + "/" + item.name
        self.isListed = isListed
    }

    /// How well typed words match the app's name, ignoring case.
    ///
    /// - Parameter words: The words typed for the name.
    /// - Returns: 0 for the whole name, 1 for the start of the name, 2 when each word starts a word of the
    ///   name, in order, as `code` does for `Visual Studio Code`, or `nil` for no match. Spaces don't count
    ///   in the first two, so `voice memos` is the whole name of `VoiceMemos`.
    func rank(_ words: [String]) -> Int? {
        let typed = words.joined().lowercased()
        let whole = name.lowercased().filter { !$0.isWhitespace }
        if typed == whole {
            return 0
        }
        guard isListed else { return nil }
        if whole.hasPrefix(typed) {
            return 1
        }
        var rest = name.lowercased().split { !$0.isLetter && !$0.isNumber }[...]
        for word in words {
            guard let index = rest.firstIndex(where: { $0.hasPrefix(word.lowercased()) }) else { return nil }
            rest = rest[(index + 1)...]
        }
        return 2
    }
}

extension Resolver {
    /// Resolves a verb that opens apps to the app its query names.
    ///
    /// - Parameters:
    ///   - verb: The verb.
    ///   - query: The app's name, or the start of it or of its words.
    /// - Returns: What opens the best match, or why nothing does.
    func resolveApp(_ verb: Verb, query: String?) -> Result<Resolution, Unresolved> {
        let words = (query ?? "").split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else {
            return .failure(Unresolved(reason: "`\(verb.key)` needs an app's name."))
        }
        guard let app = apps(matching: words).first else {
            return .failure(Unresolved(reason: "No app is named `\(words.joined(separator: " "))`."))
        }
        return .success(Resolution(
            action: .open(URL(fileURLWithPath: app.path), app: nil),
            verb: verb,
            target: nil,
            remark: nil,
            steps: [FolderItem(name: app.name, isFolder: false)]
        ))
    }

    /// The apps typed words could name, best match first.
    ///
    /// - Parameter words: The words typed for the name; none matches every app that's listed.
    /// - Returns: The apps, those that match equally well in Finder's order.
    func apps(matching words: [String]) -> [InstalledApp] {
        apps.enumerated()
            .compactMap { order, app in app.rank(words).map { (rank: $0, order: order, app: app) } }
            .sorted { ($0.rank, $0.order) < ($1.rank, $1.order) }
            .map(\.app)
    }
}

extension Matcher {
    /// Rows for the apps a phrase could open, for a verb that opens apps.
    ///
    /// - Parameter typed: The phrase's words as typed, which may start with an alias.
    /// - Returns: Whether a name has been started, and a row for each app it could be, most used first and
    ///   then best match first; `nil` when the phrase's verb doesn't open apps, or its file may not.
    func appRows(_ typed: [String]) -> (isNaming: Bool, rows: [Candidate])? {
        let alias = typed.first.flatMap { vocabulary.alias($0.lowercased()) }
        let aliasWords = alias.map { $0.phrase.split(whereSeparator: \.isWhitespace).map(String.init) } ?? []
        let words = alias == nil ? typed : aliasWords + typed.dropFirst()
        guard let verb = words.first.flatMap({ vocabulary.verb($0.lowercased()) }), verb.opensApps,
              verb.trust == .full else { return nil }
        // An alias for the verb alone stands in for it; one that names an app too is written out in full.
        let key = aliasWords.count == 1 ? alias?.key ?? verb.key : verb.key
        let rows = resolver.apps(matching: Array(words.dropFirst())).enumerated().map { order, app in
            let phrase = "\(key) \(app.name)"
            let row = Candidate(
                id: "app:\(app.path)",
                key: phrase,
                title: "\(verb.title) · \(app.name)",
                detail: (app.path as NSString).abbreviatingWithTildeInPath,
                note: nil,
                outcome: .perform(.open(URL(fileURLWithPath: app.path), app: nil)),
                completion: phrase,
                location: verb.location,
                phrase: phrase,
                uses: nil
            )
            let uses = usage.count(startingWith: phrase.split(separator: " ").map(String.init))
            return (uses: uses, order: order, row: row)
        }
        return (words.count > 1, rows.sorted { ($1.uses, $0.order) < ($0.uses, $1.order) }.map(\.row))
    }
}
