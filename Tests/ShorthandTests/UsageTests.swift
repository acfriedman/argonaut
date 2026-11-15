import ShorthandMatch
import Testing

/// Pins the tally of runs and the rows it puts first.
struct UsageTests {
    /// A tally where `ff te` ran most, then `ff te china`, then `src`.
    private let usage = Usage(counts: ["ff te": 5, "ff te china": 3, "src": 2, "ff hn": 1, "g swift": 1])

    /// Checks that a run counts once more, with its spacing tidied.
    @Test func recordsRuns() {
        var usage = Usage()
        usage.record("ff  te")
        usage.record("ff te")
        #expect(usage.counts == ["ff te": 2])
    }

    /// Checks that phrases differing only in case count as one, under the spelling used last.
    @Test func countsPhrasesRegardlessOfCase() {
        var usage = Usage(counts: ["app terminal": 2, "App Terminal": 1])
        #expect(usage.counts == ["app terminal": 3])
        usage.record("app Terminal")
        #expect(usage.counts == ["app Terminal": 4])
    }

    /// Checks that a typed word can start any word of a phrase, with several typed words kept in order.
    @Test func findsPhrasesByAnyWord() {
        #expect(usage.phrases(containing: "chi").map(\.phrase) == ["ff te china"])
        #expect(usage.phrases(containing: "te ch").map(\.phrase) == ["ff te china"])
        #expect(usage.phrases(containing: "ch te").isEmpty)
        #expect(usage.phrases(containing: "").isEmpty)
    }

    /// Checks that a phrase found by a word in its middle is offered when nothing in the vocabulary matches,
    /// and stays below an exact key and the vocabulary's own matches.
    @Test func offersPhrasesFoundByAnyWord() {
        #expect(matcher.candidates(for: "chi").first?.key == "ff te china")
        let rows = matcher.candidates(for: "te")
        #expect(rows.map(\.key).prefix(2) == ["te", "ff te china"])
        #expect(!rows.contains { $0.key == "ff te" }, "`ff te` opens what `te` does")
    }

    /// Checks that continuations match whole typed words and the start of the one being typed, most used first.
    @Test func continuesTypedWords() {
        #expect(usage.continuations(of: "").map(\.phrase) == ["ff te", "ff te china", "src", "ff hn", "g swift"])
        #expect(usage.continuations(of: "ff ").map(\.phrase) == ["ff te", "ff te china", "ff hn"])
        #expect(usage.continuations(of: "ff t").map(\.phrase) == ["ff te", "ff te china"])
        #expect(usage.continuations(of: "FF TE ").map(\.phrase) == ["ff te", "ff te china"])
        #expect(usage.count(startingWith: ["ff"]) == 9)
    }

    /// Checks that opening the panel fresh lists the three most used phrases.
    @Test func freshPanelListsTheMostUsedPhrases() {
        let rows = matcher.candidates(for: "")
        #expect(rows.map(\.key) == ["ff te", "ff te china", "src"])
        #expect(rows.first?.uses == 5)
    }

    /// Checks that after a verb, what ran most after it comes first.
    @Test func predictsWhatFollowsAVerb() {
        #expect(matcher.candidates(for: "ff ").map(\.key) == ["ff te", "ff te china", "ff hn"])
    }

    /// Checks that a typed verb leads a phrase's title and a default verb goes unnamed.
    @Test func namesTypedVerbsOnly() {
        let rows = Matcher(resolver: Fixture.resolver, usage: Usage(counts: ["ff te china": 2, "te": 1]))
            .candidates(for: "")
        #expect(rows.prefix(2).map(\.title) == ["Firefox · The Economist · china", "The Economist"])
    }

    /// Checks that after a verb and target, the queries run with them come after the phrase as typed.
    @Test func predictsQueries() {
        let rows = matcher.candidates(for: "ff te ")
        #expect(rows.map(\.key) == ["ff te", "ff te china"])
        #expect(rows.first?.id == "phrase")
    }

    /// Checks that a key typed exactly stays first however often something else ran.
    @Test func exactKeysStayFirst() {
        let rows = matcher.candidates(for: "g")
        #expect(rows.first?.key == "g")
        #expect(rows.dropFirst().first?.key == "g swift")
    }

    /// A matcher for the fixture with that tally, listing three rows as the panel does.
    private var matcher: Matcher {
        Matcher(resolver: Fixture.resolver, usage: usage, limit: 3)
    }

    /// Checks that unused rows follow the used ones, ordered by how often they led to a run.
    @Test func ordersTheRestByUse() {
        let rows = Matcher(resolver: Fixture.resolver, usage: Usage(counts: ["ff yt": 4])).candidates(for: "ff ")
        #expect(rows.map(\.key) == ["ff yt", "te", "hn"])
    }

    /// Checks that of two rows that open the same page, only the higher one is listed.
    @Test func mergesRowsThatGoToTheSamePlace() {
        let rows = Matcher(resolver: Fixture.resolver, usage: Usage(counts: ["ff te": 2, "ch te": 1]))
            .candidates(for: "")
        #expect(rows.first?.key == "ff te")
        #expect(!rows.contains { $0.key == "ch te" })
    }

    /// Checks that a query the phrase left out isn't counted or shown, so a misfire isn't offered back.
    @Test func dropsQueriesThePhraseLeftOut() {
        #expect(Fixture.matcher.candidates(for: "ff hn rust").first?.phrase == "ff hn")
        let rows = Matcher(resolver: Fixture.resolver, usage: Usage(counts: ["ff hn rust": 3])).candidates(for: "")
        #expect(rows.first?.key == "ff hn")
        #expect(rows.first?.title == "Firefox · Hacker News")
    }

    /// Checks that a phrase that no longer resolves isn't offered.
    @Test func skipsPhrasesThatNoLongerResolve() {
        let rows = Matcher(resolver: Fixture.resolver, usage: Usage(counts: ["ff gone": 9])).candidates(for: "")
        #expect(!rows.contains { $0.key == "ff gone" })
    }
}
