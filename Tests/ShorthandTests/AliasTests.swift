@testable import ShorthandConfig
import ShorthandMatch
import Testing

/// Pins how aliases read, expand, show, and get written into a phrases file.
struct AliasTests {
    /// The fixture with two aliases: one for a site phrase and one for a folder.
    private let resolver = Resolver(
        vocabulary: Fixture.read(Fixture.phrases + """

        [verbs.repo]
        title = "Repositories"
        open  = "~/src"
        query = "~/src/{q}"

        [aliases]
        tc = "ff te china"
        rl = "repo api"
        """),
        home: "/Users/me"
    )

    /// Checks that aliases load, and that one can't take a key a verb, target, or alias already has.
    @Test func readsAliasesAndRejectsTakenKeys() {
        #expect(resolver.vocabulary.aliases.map(\.key) == ["tc", "rl"])
        let clashing = Fixture.read(Fixture.phrases + "\n[aliases]\nff = \"ch te\"\nte = \"ch te\"\nok = \"  \"\n")
        #expect(clashing.aliases.isEmpty)
        let messages = clashing.problems.map(\.message)
        #expect(messages.contains { $0.contains("`ff` is already a verb") })
        #expect(messages.contains { $0.contains("`te` is already a target") })
        #expect(messages.contains { $0.contains("must be a phrase") })
    }

    /// Checks that an alias expands to its phrase, with any words after it following.
    ///
    /// - Throws: ``Unresolved`` when a phrase doesn't resolve, which fails the test.
    @Test func expandsToItsPhrase() throws {
        let alone = try resolver.resolve("tc").get()
        #expect(alone.action.summary == "https://www.economist.com/search?q=china in Firefox")
        #expect(alone.alias?.key == "tc")
        let more = try resolver.resolve("TC trade").get()
        #expect(more.action.summary == "https://www.economist.com/search?q=china trade in Firefox")
    }

    /// Checks that an alias's row is named like its phrase and keyed by the alias, with words after it kept.
    @Test func rowsKeyByTheAlias() {
        let matcher = Matcher(resolver: resolver)
        let row = matcher.candidates(for: "tc").first
        #expect(row?.key == "tc")
        #expect(row?.title == "Firefox · The Economist · china")
        #expect(row?.phrase == "tc")
        #expect(matcher.candidates(for: "tc trade").first?.key == "tc trade")
    }

    /// Checks that a new alias goes under an existing `[aliases]` table, and other lines stay as they were.
    @Test func addsUnderAnExistingTable() {
        let source = "# mine\n[aliases]\nrl = \"repo lyceum\"\n\n[sites]\nte = { url = \"x\" }\n"
        let updated = Vocabulary.addingAlias("spkg", for: "repo SwiftLucid Package.swift", to: source)
        #expect(updated == """
        # mine
        [aliases]
        rl = "repo lyceum"
        spkg = "repo SwiftLucid Package.swift"

        [sites]
        te = { url = "x" }

        """)
    }

    /// Checks that a file without `[aliases]` gets the table at its end, and that the result reads back.
    @Test func addsATableWhenThereIsNone() {
        let updated = Vocabulary.addingAlias("q", for: #"say "hi" \ bye"#, to: "[sites.yt]\nurl = \"y\"")
        #expect(updated == "[sites.yt]\nurl = \"y\"\n\n[aliases]\nq = \"say \\\"hi\\\" \\\\ bye\"\n")
        let alias = Fixture.read("[verbs.go]\ntakes = \"sites\"\nopen = \"{url}\"\n" + updated).alias("q")
        #expect(alias?.phrase == #"say "hi" \ bye"#)
    }
}
