@testable import ArgonautConfig
import Testing

/// Pins how a phrases file becomes verbs and targets, and which mistakes leave an entry out.
struct VocabularyTests {
    /// Checks that the fixture loads whole and clean, in file order.
    @Test func readsVerbsAndTargetsInFileOrder() {
        let vocabulary = Fixture.vocabulary
        #expect(vocabulary.problems.isEmpty)
        #expect(vocabulary.verbs.map(\.key) == ["ff", "ch", "g", "ed", "gco", "src"])
        #expect(vocabulary.collections.map(\.name) == ["sites", "repos"])
        #expect(vocabulary.collection("sites")?.targets.map(\.key) == ["te", "hn", "yt"])
        #expect(vocabulary.verb("ff")?.app == "Firefox")
        #expect(vocabulary.defaultVerb(for: "sites")?.key == "ff")
        #expect(vocabulary.defaultTarget("te")?.verb.key == "ff")
        #expect(vocabulary.defaultTarget("api") == nil)
    }

    /// Checks that the file a first launch writes loads with no problems at all.
    @Test func starterFileLoadsCleanly() {
        let vocabulary = Fixture.read(Vocabulary.starter)
        #expect(vocabulary.problems.isEmpty, "\(vocabulary.problems)")
        #expect(vocabulary.collection("sites")?.target("yt")?.title == "YouTube")
    }

    /// Checks that a file that doesn't parse says so, so the app can keep the last one that did.
    @Test func unparsedFileIsMarked() {
        let vocabulary = Fixture.read("[verbs.ff\n")
        #expect(!vocabulary.isParsed)
        #expect(vocabulary.problems.first?.location.line == 1)
    }

    /// Checks each rule a verb or target can break: the entry is left out, the rest loads, and the
    /// problem names the place.
    ///
    /// - Parameters:
    ///   - source: A file with one broken verb, `ff`.
    ///   - message: Part of the problem it should report.
    @Test(arguments: [
        ("[verbs.ff]\ntkaes = 'sites'\nopen = '{url}'\n", "unknown key `tkaes`"),
        ("[verbs.ff]\ntakes = 'sitez'\nopen = '{url}'\n", "no collection has that name"),
        ("[verbs.ff]\ntitle = 'Firefox'\n", "needs `open`, `query`, `run`, or `apps`"),
        ("[verbs.ff]\napps = 'yes'\n", "`apps` must be `true` or `false`"),
        ("[verbs.ff]\napps = true\nwith = 'Finder'\n", "its only other key can be `title`"),
        ("[verbs.ff]\nopen = 'https://x/{q}'\n", "only `query` gets"),
        ("[verbs.ff]\nquery = 'https://x'\n", "never uses `{q}`"),
        ("[verbs.ff]\nopen = '{url}'\n", "takes no collection"),
        ("[verbs.ff]\nrun = 'ls'\nwith = 'Finder'\n", "can't also have"),
        ("[verbs.ff]\nopen = 'https://x/{'\n", "never closes"),
        ("[verbs.FF]\nopen = 'https://x'\n", "lowercase letters"),
        ("[verbs.ff]\nopen = 'https://x'\ndefault = 'yes'\n", "`true` or `false`")
    ])
    func leavesOutBrokenVerbs(source: String, message: String) {
        let vocabulary = Fixture.read(source + "\n[verbs.ok]\nopen = 'https://ok'\n")
        #expect(vocabulary.verb("ff") == nil)
        #expect(vocabulary.verb("ok") != nil)
        let problem = vocabulary.problems.first { $0.severity == .error }
        #expect(problem?.message.contains(message) == true, "\(vocabulary.problems)")
    }

    /// Checks the target rules: fields are strings, `q` is reserved, and fields use only `{q}`.
    ///
    /// - Parameters:
    ///   - target: A line defining one broken target, `te`.
    ///   - message: Part of the problem it should report.
    @Test(arguments: [
        ("te = { url = 3 }", "but not `3`"),
        ("te = { url = true }", "must be a string"),
        ("te = { q = 'x' }", "stands for the query"),
        ("te = { url = '{path}' }", "can use only `{q}`"),
        ("te = 'https://x'", "must be a table of fields")
    ])
    func reportsBrokenTargets(target: String, message: String) {
        let vocabulary = Fixture.read("[verbs.go]\ntakes = 'sites'\nopen = '{url}'\n[sites]\n\(target)\n")
        #expect(vocabulary.collection("sites")?.target("te") == nil)
        #expect(vocabulary.problems.contains { $0.message.contains(message) }, "\(vocabulary.problems)")
    }

    /// Checks that only one verb can be a collection's default.
    @Test func secondDefaultIsLeftOut() {
        let vocabulary = Fixture.read("""
        [verbs.a]
        takes = "s"
        open = "{url}"
        default = true
        [verbs.b]
        takes = "s"
        open = "{url}"
        default = true
        [s]
        x = { url = "https://x" }
        """)
        #expect(vocabulary.verb("a") != nil)
        #expect(vocabulary.verb("b") == nil)
        #expect(vocabulary.problems.first?.message.contains("both `default`") == true)
    }

    /// Checks the warnings for what loads but probably isn't meant: a missing field, a lonely collection,
    /// and a key that means two things.
    @Test func warnsAboutLikelyMistakes() {
        let vocabulary = Fixture.read("""
        [verbs.te]
        open = "https://te"
        [verbs.go]
        takes = "sites"
        open = "{url}"
        default = true
        [sites]
        te = { url = "https://x" }
        hn = { title = "Hacker News" }
        [unused]
        a = { url = "https://a" }
        """)
        let warnings = vocabulary.problems.filter { $0.severity == .warning }.map(\.message)
        #expect(warnings.contains { $0.contains("`hn` has no `url`, which `go` opens") })
        #expect(warnings.contains { $0.contains("No verb takes `unused`") })
        #expect(warnings.contains { $0.contains("`te` is also a target in `sites`") })
        #expect(!vocabulary.hasErrors)
    }

    /// Checks that problems print in compiler format, which editors and CI logs link to the line.
    @Test func problemsPrintInCompilerFormat() {
        let vocabulary = Vocabulary.read("[verbs.ff]\nbad = 'x'\n", file: "/tmp/p.toml")
        #expect(vocabulary.problems.first?.description.hasPrefix("/tmp/p.toml:2:1: error: ") == true)
    }
}
