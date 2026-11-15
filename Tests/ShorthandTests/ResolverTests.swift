import Foundation
import ShorthandMatch
import Testing

/// Pins what exact phrases resolve to, since the same keystrokes must always do the same thing.
struct ResolverTests {
    /// Checks every shape of phrase: verb and target, with and without a query, a default verb, a verb
    /// that takes none, and a path.
    ///
    /// - Parameters:
    ///   - phrase: The phrase as typed.
    ///   - url: The URL it should open.
    ///   - app: The app it should open in, or `nil` for the default.
    /// - Throws: ``Unresolved`` when the phrase doesn't resolve, which fails the test.
    @Test(arguments: [
        ("ff te", "https://www.economist.com", "Firefox"),
        ("ff te china trade", "https://www.economist.com/search?q=china%20trade", "Firefox"),
        ("FF TE China", "https://www.economist.com/search?q=China", "Firefox"),
        ("ch te", "https://www.economist.com", "Google Chrome"),
        ("te", "https://www.economist.com", "Firefox"),
        ("te   china   trade", "https://www.economist.com/search?q=china%20trade", "Firefox"),
        ("g swift testing", "https://www.google.com/search?q=swift%20testing", nil),
        ("src", "file:///Users/me/src/", nil),
        ("ed api", "file:///Users/me/src/api", "Visual Studio Code")
    ])
    func resolvesPhrases(phrase: String, url: String, app: String?) throws {
        let resolution = try Fixture.resolver.resolve(phrase).get()
        guard case let .open(opened, openedIn) = resolution.action else {
            Issue.record("\(phrase) doesn't open anything")
            return
        }
        #expect(opened.absoluteString.trimmingCharacters(in: ["/"]) == url.trimmingCharacters(in: ["/"]))
        #expect(openedIn == app)
    }

    /// Checks that a query a target can't search with falls back to `open`, and says so.
    ///
    /// - Throws: ``Unresolved`` when the phrase doesn't resolve, which fails the test.
    @Test func leavesOutQueryATargetCantSearch() throws {
        let resolution = try Fixture.resolver.resolve("ff hn rust").get()
        #expect(try resolution.action == .open(#require(URL(string: "https://news.ycombinator.com")), app: "Firefox"))
        #expect(resolution.note?.contains("`hn` has no `search`") == true)
    }

    /// Checks that a `run` verb fills in its target's fields as written, leaving `~` to the shell, and
    /// quotes the query.
    ///
    /// - Throws: ``Unresolved`` when the phrase doesn't resolve, which fails the test.
    @Test func runsCommands() throws {
        let resolution = try Fixture.resolver.resolve("gco api main").get()
        #expect(resolution.action == .run("cd ~/src/api && git checkout 'main'"))
    }

    /// Checks that a command that uses the query waits for one rather than running with it empty.
    @Test func commandsThatUseTheQueryNeedOne() {
        let resolver = Resolver(vocabulary: Fixture.read("[verbs.app]\nrun = \"open -a {q}\"\n"), home: "/h")
        guard case let .failure(unresolved) = resolver.resolve("app") else {
            Issue.record("`app` ran without a query")
            return
        }
        #expect(unresolved.reason.contains("needs a search"))
        #expect((try? resolver.resolve("app Terminal").get().action) == .run("open -a 'Terminal'"))
    }

    /// Checks why a phrase does nothing, for each way it can fall short.
    ///
    /// - Parameters:
    ///   - phrase: The phrase as typed.
    ///   - reason: Part of the reason it should give.
    @Test(arguments: [
        ("", "Type a phrase"),
        ("gco", "`gco` needs a target from `repos`"),
        ("ff nope", "`sites` has no `nope`"),
        ("g", "`g` needs a search"),
        ("zzz", "Nothing is named `zzz`")
    ])
    func explainsUnresolvedPhrases(phrase: String, reason: String) {
        guard case let .failure(unresolved) = Fixture.resolver.resolve(phrase) else {
            Issue.record("\(phrase) resolved")
            return
        }
        #expect(unresolved.reason.contains(reason))
    }

    /// Checks the summary the panel shows: a decoded URL, or a path from `~`, and the app.
    ///
    /// - Throws: ``Unresolved`` when the phrase doesn't resolve, which fails the test.
    @Test func summarizesActions() throws {
        let web = try Fixture.resolver.resolve("ff te china trade").get().action
        #expect(web.summary == "https://www.economist.com/search?q=china trade in Firefox")
        let home = NSHomeDirectory()
        let file = Action.open(URL(fileURLWithPath: home + "/src/api"), app: nil)
        #expect(file.summary == "~/src/api")
    }
}
