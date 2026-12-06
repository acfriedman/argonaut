@testable import ArgonautConfig
import ArgonautMatch
import Foundation
import Testing

/// Pins how a personal file includes others: the order files merge in, where paths point, and what each
/// file's trust lets its verbs and targets do.
struct IncludeTests {
    /// A team file with a site, a repo path it shouldn't be able to open, and a verb that runs a command.
    static let team = """
    [verbs.ff]
    title   = "Firefox"
    takes   = "sites"
    open    = "{url}"
    with    = "Firefox"
    default = true

    [verbs.deploy]
    title = "Deploy"
    run   = "make deploy"

    [sites]
    dash = { title = "Dashboard", url = "https://dash.example.com" }
    wiki = { title = "Wiki", url = "https://wiki.example.com" }

    [repos]
    api = { title = "API", path = "/Users/me/src/api" }

    [aliases]
    dd = "ff dash"
    """

    /// A personal file that includes the team file, overrides one of its targets, and adds a verb that
    /// opens the team's repos.
    static let personal = """
    include = [{ path = "team/argonaut.toml" }]

    [verbs.ed]
    title = "Edit"
    takes = "repos"
    open  = "{path}"

    [sites]
    wiki = { title = "My wiki", url = "https://wiki.example.com/me" }
    mine = { title = "Mine", url = "https://mine.example.com" }

    [repos]
    web = { title = "Website", path = "/Users/me/src/web" }
    """

    /// The personal file with the team file beside it, which most tests resolve against.
    static let vocabulary = load(["/home/argonaut.toml": personal, "/home/team/argonaut.toml": team])

    /// Checks that included entries load first and the personal file's replace theirs whole, in place.
    @Test func mergesIncludedFilesFirst() {
        let vocabulary = Self.vocabulary
        #expect(vocabulary.problems.filter { $0.severity == .error }.isEmpty, "\(vocabulary.problems)")
        #expect(vocabulary.isParsed)
        #expect(vocabulary.verbs.map(\.key) == ["ff", "deploy", "ed"])
        #expect(vocabulary.collection("sites")?.targets.map(\.key) == ["dash", "wiki", "mine"])
        #expect(vocabulary.collection("sites")?.target("wiki")?.title == "My wiki")
        #expect(vocabulary.collection("repos")?.targets.map(\.key) == ["api", "web"])
        #expect(vocabulary.alias("dd")?.phrase == "ff dash")
        #expect(vocabulary.files.map(\.path) == ["/home/argonaut.toml", "/home/team/argonaut.toml"])
    }

    /// Checks that an include is `web` unless it asks for `full`, and the personal file is always `full`.
    @Test func includesAreWebUnlessTheyAskForFull() {
        #expect(Self.vocabulary.verb("ff")?.trust == .web)
        #expect(Self.vocabulary.verb("ed")?.trust == .full)
        #expect(Self.vocabulary.collection("sites")?.target("wiki")?.trust == .full)
        #expect(Self.vocabulary.collection("sites")?.target("dash")?.trust == .web)
        let trusted = Self.load([
            "/home/argonaut.toml": "include = [{ path = 'team.toml', trust = 'full' }]",
            "/home/team.toml": "[verbs.ls]\nrun = 'ls'"
        ])
        #expect(trusted.verb("ls")?.trust == .full)
        #expect(trusted.problems.isEmpty, "\(trusted.problems)")
    }

    /// Checks that a file can't give a file it includes more trust than it has itself.
    @Test func trustNeverGrowsThroughAnInclude() {
        let vocabulary = Self.load([
            "/home/argonaut.toml": "include = [{ path = 'a.toml' }]",
            "/home/a.toml": "include = [{ path = 'sub/b.toml', trust = 'full' }]",
            "/home/sub/b.toml": "[verbs.g]\nquery = 'https://g.example.com/?q={q}'"
        ])
        #expect(vocabulary.verb("g")?.trust == .web)
        let warning = vocabulary.problems.first
        #expect(warning?.severity == .warning)
        #expect(warning?.location.file == "/home/a.toml")
        #expect(warning?.message.contains("trusted for web pages only") == true)
    }

    /// Checks that a verb in a web file that runs a command is flagged where it is written.
    @Test func warnsAboutCommandsInWebFiles() {
        let warning = Self.vocabulary.problems.first { $0.message.contains("runs a command") }
        #expect(warning?.severity == .warning)
        #expect(warning?.location.file == "/home/team/argonaut.toml")
    }

    /// Checks that a file including itself, directly or through another, is an error at the include.
    @Test func cyclesAreErrors() {
        let vocabulary = Self.load([
            "/home/argonaut.toml": "include = [{ path = 'a.toml' }]\n[verbs.me]\nopen = 'https://me'",
            "/home/a.toml": "include = [{ path = 'argonaut.toml' }]\n[verbs.a]\nopen = 'https://a'"
        ])
        #expect(vocabulary.verbs.map(\.key) == ["a", "me"])
        let error = vocabulary.problems.first { $0.severity == .error }
        #expect(error?.location.file == "/home/a.toml")
        #expect(error?.message.contains("would never end") == true)
    }

    /// Checks that a missing include is an error at the include, and the rest still loads, so a personal
    /// file works before the team repo is cloned.
    @Test func missingIncludesLeaveTheRest() {
        let vocabulary = Self
            .load(["/home/argonaut.toml": "include = [{ path = '~/nowhere.toml' }]\n[verbs.me]\nopen = 'https://me'"])
        #expect(vocabulary.isParsed)
        #expect(vocabulary.verb("me") != nil)
        let error = vocabulary.problems.first
        #expect(error?.location == Location(file: "/home/argonaut.toml", line: 1, column: 12))
        #expect(error?.message.contains("Couldn't read `~/nowhere.toml`") == true)
        #expect(vocabulary.files.last?.path == NSHomeDirectory() + "/nowhere.toml")
    }

    /// Checks that an include that doesn't parse marks the whole vocabulary, so the app keeps the last one.
    @Test func unparsedIncludeIsMarked() {
        let vocabulary = Self.load([
            "/home/argonaut.toml": "include = [{ path = '/team.toml' }]",
            "/team.toml": "[verbs.ff\n"
        ])
        #expect(!vocabulary.isParsed)
        #expect(vocabulary.problems.first?.location.file == "/team.toml")
    }

    /// Checks that a verb may take a collection another file defines, and that rules needing every file
    /// are checked once they are merged.
    @Test func rulesSpanFiles() {
        let vocabulary = Self.load([
            "/home/argonaut.toml": """
            include = [{ path = 'team.toml' }]
            [verbs.ch]
            takes = 'sites'
            open = '{url}'
            default = true
            [aliases]
            ff = 'ch dash'
            """,
            "/home/team.toml": Self.team
        ])
        let errors = vocabulary.problems.filter { $0.severity == .error }.map(\.message)
        #expect(errors.contains { $0.contains("`ch` and `ff` are both `default`") })
        #expect(errors.contains { $0.contains("Alias `ff`: `ff` is already a verb.") })
        #expect(vocabulary.verb("ch") == nil)
    }

    /// Checks each mistake an `include` can have.
    ///
    /// - Parameters:
    ///   - source: A file whose `include` is wrong.
    ///   - message: Part of the problem it should report.
    @Test(arguments: [
        ("include = 'team.toml'", "must be an array"),
        ("include = ['team.toml']", "must be a table"),
        ("include = [{ trust = 'web' }]", "needs a `path`"),
        ("include = [{ path = '' }]", "must be a file's path"),
        ("include = [{ path = 'a', trust = 'some' }]", "`\"web\"` or `\"full\"`"),
        ("include = [{ path = 'a', trsut = 'web' }]", "unknown key `trsut`")
    ])
    func reportsBrokenIncludes(source: String, message: String) {
        let vocabulary = Self.load(["/home/argonaut.toml": source])
        #expect(vocabulary.problems.count == 1)
        #expect(vocabulary.problems.first?.message.contains(message) == true, "\(vocabulary.problems)")
    }

    /// Checks what a web file's verbs and targets may open, alone and combined with a personal verb.
    ///
    /// - Parameters:
    ///   - phrase: The phrase.
    ///   - refusal: Part of why it's refused, or `nil` when it resolves.
    @Test(arguments: [
        ("dash", nil),
        ("ff mine", nil),
        ("dd", nil),
        ("ed web", nil),
        ("ed api", "Can't open files"),
        ("deploy", "Can't run commands")
    ])
    func webFilesOpenWebPagesOnly(phrase: String, refusal: String?) {
        let result = Resolver(vocabulary: Self.vocabulary, home: "/Users/me").resolve(phrase)
        switch (result, refusal) {
        case (.success, nil):
            break
        case let (.failure(unresolved), refusal?):
            #expect(unresolved.reason.contains(refusal))
            #expect(unresolved.reason.contains("/home/team/argonaut.toml"))
        default:
            Issue.record("\(phrase) gave \(result)")
        }
    }

    /// Checks that a web file can't open another URL scheme, a file URL, or an app by its path.
    ///
    /// - Parameters:
    ///   - verb: A verb in a web file.
    ///   - refusal: Part of why it's refused.
    @Test(arguments: [
        ("open = 'file:///Applications/Calculator.app'", "Can't open files"),
        ("open = 'x-terminal://run'", "Can't open `x-terminal` links"),
        ("open = 'https://ok'\nwith = '../../src/team/Evil'", "Can't open an app by its path"),
        ("open = '~/bin/thing'", "Can't open files")
    ])
    func webFilesRefuseEverythingElse(verb: String, refusal: String) {
        let vocabulary = Self.load([
            "/home/argonaut.toml": "include = [{ path = 'team.toml' }]",
            "/home/team.toml": "[verbs.x]\n\(verb)"
        ])
        let result = Resolver(vocabulary: vocabulary, home: "/Users/me").resolve("x")
        guard case let .failure(unresolved) = result else {
            Issue.record("`x` resolved to \(result)")
            return
        }
        #expect(unresolved.reason.contains(refusal), "\(unresolved.reason)")
    }

    /// Checks that a web file's verb typed alone still opens its app, as `ff` opens Firefox, and that a
    /// web target's path isn't browsed as a folder.
    ///
    /// - Throws: ``Unresolved`` when `ff` doesn't resolve, or an error when `cd` didn't load, which fails
    ///   the test.
    @Test func webVerbsOpenTheirAppButNoFolders() throws {
        let resolver = Resolver(vocabulary: Self.vocabulary, home: "/Users/me")
        #expect(try resolver.resolve("ff").get().action == .launch("Firefox"))
        let browse = Self.load([
            "/home/argonaut.toml": "include = [{ path = 'team.toml' }]",
            "/home/team.toml": "[verbs.cd]\nquery = '~/src/{q}'"
        ])
        let verb = try #require(browse.verb("cd"))
        #expect(Resolver(vocabulary: browse, home: "/Users/me").folder(for: verb, target: nil) == nil)
    }

    /// Loads a personal file from files held in memory, so includes need no disk.
    ///
    /// - Parameters:
    ///   - files: Each file's text by its path.
    ///   - root: The personal file's path.
    /// - Returns: The merged vocabulary.
    static func load(_ files: [String: String], root: String = "/home/argonaut.toml") -> Vocabulary {
        Vocabulary.load(URL(fileURLWithPath: root), named: root) { url in
            guard let text = files[url.path] else { throw CocoaError(.fileNoSuchFile) }
            return text
        }
    }
}
