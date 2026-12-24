import ArgonautConfig
import ArgonautMatch
import Foundation
import Testing

/// Pins how a verb with `apps = true` finds installed apps by name, and lists them as the name is typed.
struct AppTests {
    /// Folders on a disk that exists only in the test, named by path.
    private struct FakeFolders: Folders {
        /// The items in each folder, where a name ending in `/` is a folder to go into.
        let tree: [String: [String]]

        /// The items in a folder.
        ///
        /// - Parameter path: The folder's path.
        /// - Returns: Its items, none for a folder the tree doesn't have.
        func items(in path: String) -> [FolderItem] {
            (tree[path] ?? []).map { name in
                name.hasSuffix("/") ? FolderItem(name: String(name.dropLast()), isFolder: true)
                    : FolderItem(name: name, isFolder: false)
            }
        }
    }

    /// A phrases file with a verb that opens apps, and aliases that start with it.
    private static let phrases = """
    [verbs.app]
    title = "App"
    apps = true
    [aliases]
    a = "app"
    photo = "app photo"
    """

    /// A Mac with a few apps, one of them installed twice.
    private static let folders = FakeFolders(tree: [
        "/Applications": ["Firefox.app", "GitHub Desktop.app", "notes.txt", "Suite/", "Visual Studio Code.app"],
        "/Applications/Suite": ["Suite Writer.app", "Read Me.pdf"],
        "/Users/me/Applications": ["Firefox.app", "Argonaut.app"],
        "/System/Applications": ["Photo Booth.app", "Photos.app", "Utilities/", "VoiceMemos.app"],
        "/System/Applications/Utilities": ["Terminal.app"],
        "/System/Library/CoreServices": ["Finder.app", "Spotlight.app"]
    ])

    /// A resolver for that file on that Mac.
    private let resolver = Resolver(
        vocabulary: Fixture.read(Self.phrases),
        home: "/Users/me",
        folders: Self.folders
    )

    /// Checks that a name is found whole, by its start, or by the start of its words, ignoring case.
    ///
    /// - Parameters:
    ///   - phrase: The phrase as typed.
    ///   - path: The app it should open.
    @Test(arguments: [
        ("app Firefox", "/Applications/Firefox.app"),
        ("app fire", "/Applications/Firefox.app"),
        ("app arg", "/Users/me/Applications/Argonaut.app"),
        ("app visual studio code", "/Applications/Visual Studio Code.app"),
        ("app code", "/Applications/Visual Studio Code.app"),
        ("app vis co", "/Applications/Visual Studio Code.app"),
        ("app term", "/System/Applications/Utilities/Terminal.app"),
        ("app writer", "/Applications/Suite/Suite Writer.app"),
        ("app photos", "/System/Applications/Photos.app"),
        ("app voice memos", "/System/Applications/VoiceMemos.app"),
        ("app fin", "/System/Library/CoreServices/Finder.app"),
        ("app spotlight", "/System/Library/CoreServices/Spotlight.app"),
        ("a fire", "/Applications/Firefox.app"),
        ("photo booth", "/System/Applications/Photo Booth.app")
    ])
    func findsAppsByName(phrase: String, path: String) {
        guard case let .success(resolution) = resolver.resolve(phrase) else {
            Issue.record("\(phrase) didn't resolve")
            return
        }
        #expect(resolution.action == .open(URL(fileURLWithPath: path), app: nil))
    }

    /// Checks why a name that no app has, or no name at all, opens nothing; a helper needs its whole name.
    ///
    /// - Parameters:
    ///   - phrase: The phrase as typed.
    ///   - reason: Why it does nothing.
    @Test(arguments: [
        ("app zz", "No app is named `zz`."),
        ("app code visual", "No app is named `code visual`."),
        ("app spotl", "No app is named `spotl`."),
        ("app", "`app` needs an app's name.")
    ])
    func explainsNamesNoAppHas(phrase: String, reason: String) {
        guard case let .failure(unresolved) = resolver.resolve(phrase) else {
            Issue.record("\(phrase) resolved")
            return
        }
        #expect(unresolved.reason == reason)
    }

    /// Checks that the rows are the apps the name could be, best match first and each app once.
    @Test func listsAppsAsYouType() {
        #expect(keys("app ") == [
            "app Argonaut",
            "app Finder",
            "app Firefox",
            "app GitHub Desktop",
            "app Photo Booth",
            "app Photos",
            "app Suite Writer",
            "app Terminal",
            "app Visual Studio Code",
            "app VoiceMemos"
        ])
        #expect(keys("app f") == ["app Finder", "app Firefox"])
        #expect(keys("app photo") == ["app Photo Booth", "app Photos"])
        #expect(keys("app photos") == ["app Photos"])
        #expect(keys("app d") == ["app GitHub Desktop"])
    }

    /// Checks that a verb typed alone waits for a name, and that Tab then writes out the app's.
    @Test func tabCompletesTheName() {
        var prompt = Prompt(matcher: Matcher(resolver: resolver))
        prompt.type("app")
        #expect(prompt.selected?.detail == "Type an app's name")
        #expect(prompt.submit() == .completed)
        #expect(prompt.text == "app ")
        prompt.type("app vis")
        prompt.complete()
        #expect(prompt.text == "app Visual Studio Code")
        #expect(prompt.selected?.title == "App · Visual Studio Code")
    }

    /// Checks that the apps opened most come first, names with spaces included, but never above the best
    /// match for a name that's been started.
    @Test func listsTheMostUsedFirst() {
        let usage = Usage(counts: ["app Visual Studio Code": 3, "app Photos": 2])
        #expect(keys("app ", usage: usage).prefix(3) == ["app Visual Studio Code", "app Photos", "app Argonaut"])
        #expect(keys("app photo", usage: usage) == ["app Photo Booth", "app Photos"])
    }

    /// Checks that an alias for the verb stands in for it, and that one that starts a name is written out,
    /// since the alias alone would open another app.
    @Test func aliasesNameTheSameApp() {
        #expect(keys("a fire") == ["a Firefox"])
        #expect(keys("a ").first == "a Argonaut")
        #expect(keys("photo") == ["photo"])
        #expect(keys("photo s") == ["app Photos"])
        #expect(keys("photo booth") == ["app Photo Booth"])
    }

    /// The keys of the rows for typed text.
    ///
    /// - Parameters:
    ///   - text: The text as typed.
    ///   - usage: How often each phrase has run.
    /// - Returns: Each row's key, in order.
    private func keys(_ text: String, usage: Usage = Usage()) -> [String] {
        Matcher(resolver: resolver, usage: usage).candidates(for: text).map(\.key)
    }

    /// Checks that a file trusted for web pages only can't open apps this way, or list them, and says so.
    @Test func webFilesCannotOpenApps() {
        let vocabulary = IncludeTests.load([
            "/home/argonaut.toml": "include = [{ path = 'team.toml' }]",
            "/home/team.toml": "[verbs.app]\napps = true"
        ])
        #expect(vocabulary.problems.contains { $0.message.contains("won't open them") })
        let matcher = Matcher(resolver: Resolver(vocabulary: vocabulary, home: "/Users/me", folders: Self.folders))
        let rows = matcher.candidates(for: "app fire")
        #expect(rows.map(\.outcome) == [.unavailable])
        #expect(rows.first?.title.contains("Can't open files") == true)
    }
}
