import Foundation
import ShorthandMatch
import Testing

/// Pins how a verb whose query is a folder path goes one level deeper per word, and lists what's inside.
struct FolderTests {
    /// Folders on a disk that exists only in the test.
    private struct FakeFolders: Folders {
        /// The items in each folder, by the folder's path.
        let tree: [String: [FolderItem]]

        /// The items in a folder.
        ///
        /// - Parameter path: The folder's path.
        /// - Returns: Its items, none for a folder the tree doesn't have.
        func items(in path: String) -> [FolderItem] {
            tree[path] ?? []
        }
    }

    /// A `repo` verb whose query goes into `~/src`.
    private let resolver = Resolver(
        vocabulary: Fixture.read(
            "[verbs.repo]\ntitle = \"Repositories\"\nopen = \"~/src\"\nquery = \"~/src/{q}\"\n"
                + "[aliases]\nly = \"repo lyceum\"\n"
        ),
        home: "/Users/me",
        folders: FakeFolders(tree: [
            "/Users/me/src": [
                FolderItem(name: "lyceum", isFolder: true),
                FolderItem(name: "lyceum-explainers", isFolder: true),
                FolderItem(name: "My Notes", isFolder: true),
                FolderItem(name: "Shorthand", isFolder: true)
            ],
            "/Users/me/src/lyceum": [
                FolderItem(name: "README.md", isFolder: false),
                FolderItem(name: "scripts", isFolder: true)
            ]
        ])
    )

    /// Checks that each word picks an item by its name, or the first that starts with it, ignoring case.
    ///
    /// - Parameters:
    ///   - phrase: The phrase as typed.
    ///   - path: The path it should open.
    @Test(arguments: [
        ("repo lyceum scripts", "/Users/me/src/lyceum/scripts"),
        ("repo lyc scr", "/Users/me/src/lyceum/scripts"),
        ("repo LYCEUM", "/Users/me/src/lyceum"),
        ("repo lyceum-e", "/Users/me/src/lyceum-explainers"),
        ("repo my notes", "/Users/me/src/My Notes"),
        ("repo sh", "/Users/me/src/Shorthand")
    ])
    func goesOneLevelPerWord(phrase: String, path: String) {
        guard case let .success(resolution) = resolver.resolve(phrase),
              case let .open(url, _) = resolution.action else {
            Issue.record("\(phrase) didn't open anything")
            return
        }
        #expect(url.path == path)
    }

    /// Checks why a word that picks nothing, or goes inside a file, does nothing.
    @Test func explainsWordsThatPickNothing() {
        guard case let .failure(missing) = resolver.resolve("repo nope") else {
            Issue.record("`repo nope` resolved")
            return
        }
        #expect(missing.reason == "`src` has nothing named `nope`.")
        guard case let .failure(file) = resolver.resolve("repo lyceum readme more") else {
            Issue.record("`repo lyceum readme more` resolved")
            return
        }
        #expect(file.reason.contains("`README.md` is a file"))
    }

    /// Checks that a row names the folders it went through, and counts as the phrase written with them.
    @Test func rowsUseTheNamesWalkedThrough() {
        let row = matcher.candidates(for: "repo lyc scr").first
        #expect(row?.title == "Repositories · lyceum · scripts")
        #expect(row?.phrase == "repo lyceum scripts")
    }

    /// Checks that after the verb, and after each folder, the rows are what's inside, filtered as you type.
    @Test func listsWhatsInsideAsYouType() {
        #expect(matcher.candidates(for: "repo ").map(\.key) == ["repo", "repo lyceum", "repo lyceum-explainers"])
        #expect(matcher.candidates(for: "repo lyceum ").map(\.key) == [
            "repo lyceum",
            "repo lyceum scripts",
            "repo lyceum README.md"
        ])
        #expect(matcher.candidates(for: "repo lyc").map(\.key) == ["repo lyceum", "repo lyceum-explainers"])
        #expect(matcher.candidates(for: "repo lyceum ").dropFirst().first?.completion == "repo lyceum scripts ")
    }

    /// Checks that Tab on the phrase as typed writes out the names it went through, with a space after a folder.
    @Test func tabCompletesTheNamesReached() {
        var prompt = Prompt(matcher: matcher)
        prompt.type("repo Lyc")
        prompt.complete()
        #expect(prompt.text == "repo lyceum ")
        prompt.type("repo lyc read")
        prompt.complete()
        #expect(prompt.text == "repo lyceum README.md")
    }

    /// Checks that a file you've opened outranks the folders beside it, which otherwise come first.
    @Test func useOutranksFoldersFirst() {
        let usage = Usage(counts: ["repo lyceum README.md": 2])
        let rows = Matcher(resolver: resolver, usage: usage).candidates(for: "repo lyceum ")
        #expect(rows.map(\.key) == ["repo lyceum", "repo lyceum README.md", "repo lyceum scripts"])
    }

    /// Checks that an alias for a folder lists what's inside it, keyed by the alias.
    @Test func aliasesListWhatsInside() {
        let rows = matcher.candidates(for: "ly ")
        #expect(rows.map(\.key) == ["ly", "ly scripts", "ly README.md"])
        #expect(rows.first?.title == "Repositories · lyceum")
    }

    /// A matcher for that verb, listing three rows as the panel does.
    private var matcher: Matcher {
        Matcher(resolver: resolver, limit: 3)
    }

    /// Checks that the folders you've opened most come first.
    @Test func listsTheMostUsedFirst() {
        let usage = Usage(counts: ["repo Shorthand": 3])
        let rows = Matcher(resolver: resolver, usage: usage).candidates(for: "repo ")
        #expect(rows.map(\.key).prefix(2) == ["repo", "repo Shorthand"])
    }
}
