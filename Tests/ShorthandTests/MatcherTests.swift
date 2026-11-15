import ShorthandMatch
import Testing

/// Pins the rows the panel lists as a phrase is typed, and their order.
struct MatcherTests {
    /// Checks that with nothing typed, every verb shows in file order.
    @Test func listsEveryVerbWhenEmpty() {
        let keys = Fixture.matcher.candidates(for: "").map(\.key)
        #expect(keys == ["ff", "ch", "g", "ed", "gco", "src"])
    }

    /// Checks that an exact key comes first, then key prefixes, then title words, then scattered letters.
    @Test func ranksExactKeysFirst() {
        let rows = Fixture.matcher.candidates(for: "g")
        #expect(rows.first?.key == "g")
        #expect(rows.map(\.key).starts(with: ["g", "gco"]))
        let byTitle = Fixture.matcher.candidates(for: "eco")
        #expect(byTitle.first?.key == "te")
    }

    /// Checks that a verb with an app opens it, one that needs a target and has no app completes, and one that
    /// needs nothing runs.
    ///
    /// - Throws: When the matcher offers no row, which fails the test.
    @Test func verbRowsCompleteOrRun() throws {
        let firefox = try #require(Fixture.matcher.candidates(for: "ff").first)
        #expect(firefox.outcome == .perform(.launch("Firefox")))
        #expect(firefox.completion == "ff ")
        #expect(Fixture.matcher.candidates(for: "gco").first?.outcome == .complete)
        let src = try #require(Fixture.matcher.candidates(for: "src").first)
        guard case .perform = src.outcome else {
            Issue.record("src doesn't run")
            return
        }
    }

    /// Checks that a command verb or target that needs a query completes on Return instead of running.
    @Test func rowsThatNeedAQueryComplete() {
        let matcher = Matcher(resolver: Resolver(vocabulary: Fixture.read("[verbs.app]\nrun = \"open -a {q}\"\n")))
        #expect(matcher.candidates(for: "app").first?.outcome == .complete)
        #expect(Fixture.matcher.candidates(for: "gco ").first?.outcome == .complete)
    }

    /// Checks that after a verb and a space, the rows are that verb's targets.
    @Test func listsTargetsAfterAVerb() {
        let all = Fixture.matcher.candidates(for: "ff ")
        #expect(all.map(\.key) == ["te", "hn", "yt"])
        #expect(all.first?.completion == "ff te ")
        let some = Fixture.matcher.candidates(for: "ff y")
        #expect(some.first?.key == "yt")
    }

    /// Checks that past its choices, a phrase is one row that previews what runs.
    ///
    /// - Throws: When the matcher offers no row, which fails the test.
    @Test func previewsWholePhrases() throws {
        let row = try #require(Fixture.matcher.candidates(for: "ff te china").first)
        #expect(row.key == "ff te china")
        #expect(row.title == "Firefox · The Economist · china")
        #expect(row.detail == "https://www.economist.com/search?q=china in Firefox")
        let unknown = try #require(Fixture.matcher.candidates(for: "zz top").first)
        #expect(unknown.outcome == .unavailable)
    }

    /// Checks that a target typed on its own shows with its default verb's preview.
    ///
    /// - Throws: When the matcher offers no row, which fails the test.
    @Test func offersDefaultTargets() throws {
        let row = try #require(Fixture.matcher.candidates(for: "te").first)
        #expect(row.title == "The Economist")
        #expect(row.detail == "https://www.economist.com in Firefox")
    }
}
