import ArgonautMatch
import Foundation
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
                + "[aliases]\nws = \"repo website\"\n"
        ),
        home: "/Users/me",
        folders: FakeFolders(tree: [
            "/Users/me/src": [
                FolderItem(name: "website", isFolder: true),
                FolderItem(name: "website-archive", isFolder: true),
                FolderItem(name: "My Notes", isFolder: true),
                FolderItem(name: "Argonaut", isFolder: true)
            ],
            "/Users/me/src/website": [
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
        ("repo website scripts", "/Users/me/src/website/scripts"),
        ("repo web scr", "/Users/me/src/website/scripts"),
        ("repo WEBSITE", "/Users/me/src/website"),
        ("repo website-a", "/Users/me/src/website-archive"),
        ("repo my notes", "/Users/me/src/My Notes"),
        ("repo arg", "/Users/me/src/Argonaut")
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
        guard case let .failure(file) = resolver.resolve("repo website readme more") else {
            Issue.record("`repo website readme more` resolved")
            return
        }
        #expect(file.reason.contains("`README.md` is a file"))
    }

    /// Checks that a row names the folders it went through, and counts as the phrase written with them.
    @Test func rowsUseTheNamesWalkedThrough() {
        let row = matcher.candidates(for: "repo web scr").first
        #expect(row?.title == "Repositories · website · scripts")
        #expect(row?.phrase == "repo website scripts")
    }

    /// Checks that after the verb, and after each folder, the rows are what's inside, filtered as you type.
    @Test func listsWhatsInsideAsYouType() {
        #expect(matcher.candidates(for: "repo ").map(\.key) == ["repo", "repo website", "repo website-archive"])
        #expect(matcher.candidates(for: "repo website ").map(\.key) == [
            "repo website",
            "repo website scripts",
            "repo website README.md"
        ])
        #expect(matcher.candidates(for: "repo web").map(\.key) == ["repo website", "repo website-archive"])
        #expect(matcher.candidates(for: "repo website ").dropFirst().first?.completion == "repo website scripts ")
    }

    /// Checks that Tab on the phrase as typed writes out the names it went through, with a space after a folder.
    @Test func tabCompletesTheNamesReached() {
        var prompt = Prompt(matcher: matcher)
        prompt.type("repo Web")
        prompt.complete()
        #expect(prompt.text == "repo website ")
        prompt.type("repo web read")
        prompt.complete()
        #expect(prompt.text == "repo website README.md")
    }

    /// Checks that a file you've opened outranks the folders beside it, which otherwise come first.
    @Test func useOutranksFoldersFirst() {
        let usage = Usage(counts: ["repo website README.md": 2])
        let rows = Matcher(resolver: resolver, usage: usage).candidates(for: "repo website ")
        #expect(rows.map(\.key) == ["repo website", "repo website README.md", "repo website scripts"])
    }

    /// Checks that an alias for a folder lists what's inside it, keyed by the alias.
    @Test func aliasesListWhatsInside() {
        let rows = matcher.candidates(for: "ws ")
        #expect(rows.map(\.key) == ["ws", "ws scripts", "ws README.md"])
        #expect(rows.first?.title == "Repositories · website")
    }

    /// A matcher for that verb, listing three rows as the panel does.
    private var matcher: Matcher {
        Matcher(resolver: resolver, limit: 3)
    }

    /// Checks that the folders you've opened most come first.
    @Test func listsTheMostUsedFirst() {
        let usage = Usage(counts: ["repo Argonaut": 3])
        let rows = Matcher(resolver: resolver, usage: usage).candidates(for: "repo ")
        #expect(rows.map(\.key).prefix(2) == ["repo", "repo Argonaut"])
    }
}
