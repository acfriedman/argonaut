@testable import ShorthandConfig
import ShorthandMatch

/// A phrases file with a verb of each kind, which most tests resolve against.
enum Fixture {
    /// The file's text.
    static let phrases = """
    [verbs.ff]
    title   = "Firefox"
    takes   = "sites"
    open    = "{url}"
    query   = "{search}"
    with    = "Firefox"
    default = true

    [verbs.ch]
    title = "Chrome"
    takes = "sites"
    open  = "{url}"
    query = "{search}"
    with  = "Google Chrome"

    [verbs.g]
    title = "Google"
    query = "https://www.google.com/search?q={q}"

    [verbs.ed]
    title = "Edit repo"
    takes = "repos"
    open  = "{path}"
    with  = "Visual Studio Code"

    [verbs.gco]
    title = "Check out"
    takes = "repos"
    run   = "cd {path} && git checkout {q}"

    [verbs.src]
    title = "Source folder"
    open  = "~/src"

    [sites.te]
    title  = "The Economist"
    url    = "https://www.economist.com"
    search = "https://www.economist.com/search?q={q}"

    [sites]
    hn = { title = "Hacker News", url = "https://news.ycombinator.com" }
    yt = { title = "YouTube", url = "https://www.youtube.com" }

    [repos]
    api = { title = "API", path = "~/src/api" }
    """

    /// The file's vocabulary.
    static let vocabulary = Vocabulary.read(phrases, file: "fixture.toml")

    /// A resolver for the file, with a fixed home folder.
    static let resolver = Resolver(vocabulary: vocabulary, home: "/Users/me")

    /// A matcher for the file.
    static let matcher = Matcher(resolver: resolver)

    /// Reads a phrases file's text.
    ///
    /// - Parameter text: The text.
    /// - Returns: Its vocabulary.
    static func read(_ text: String) -> Vocabulary {
        Vocabulary.read(text, file: "test.toml")
    }
}
