import Foundation
import ShorthandMatch
import Testing

/// Pins what the panel's keys do, without a window.
struct PromptTests {
    /// Checks that Tab completes the highlighted row and Return then runs the phrase.
    ///
    /// - Throws: Never; the URL is a literal.
    @Test func tabThenReturnRunsAPhrase() throws {
        var prompt = Prompt(matcher: Fixture.matcher)
        prompt.type("f")
        let completed = prompt.complete()
        #expect(completed)
        #expect(prompt.text == "ff ")
        prompt.type("ff t")
        let submission = prompt.submit()
        #expect(try submission == .perform(.open(#require(URL(string: "https://www.economist.com")), app: "Firefox")))
    }

    /// Checks that Return on a verb that needs a target, and has no app to open, completes it instead.
    @Test func returnCompletesAVerbThatNeedsMore() {
        var prompt = Prompt(matcher: Fixture.matcher)
        prompt.type("gco")
        let submission = prompt.submit()
        #expect(submission == .completed)
        #expect(prompt.text == "gco ")
    }

    /// Checks that Return on a verb with an app opens the app, while Tab still completes to choose a target.
    @Test func returnOpensAVerbsAppAndTabCompletes() {
        var prompt = Prompt(matcher: Fixture.matcher)
        prompt.type("ff")
        let submission = prompt.submit()
        #expect(submission == .perform(.launch("Firefox")))
        prompt.complete()
        #expect(prompt.text == "ff ")
    }

    /// Checks that the arrows move the highlight and stop at the ends.
    @Test func arrowsMoveTheHighlightWithinTheRows() {
        var prompt = Prompt(matcher: Fixture.matcher)
        prompt.type("ff ")
        prompt.move(by: -1)
        #expect(prompt.selection == 0)
        prompt.move(by: 1)
        #expect(prompt.selected?.key == "hn")
        prompt.move(by: 10)
        #expect(prompt.selected?.key == "yt")
    }

    /// Checks that Return on a phrase that can't run does nothing.
    @Test func returnOnAnUnavailablePhraseDoesNothing() {
        var prompt = Prompt(matcher: Fixture.matcher)
        prompt.type("zz top")
        let submission = prompt.submit()
        #expect(submission == .nothing)
    }

    /// Checks that a new vocabulary keeps the text and the highlighted row.
    @Test func newVocabularyKeepsTheTextAndHighlight() {
        var prompt = Prompt(matcher: Fixture.matcher)
        prompt.type("ff ")
        prompt.move(by: 2)
        prompt.use(Fixture.matcher)
        #expect(prompt.text == "ff ")
        #expect(prompt.selected?.key == "yt")
    }
}
