import ShorthandConfig
import Testing

/// Pins how templates read and how the query is encoded for where it lands.
struct TemplateTests {
    /// Checks that placeholders, doubled braces, and text read into parts.
    ///
    /// - Throws: ``TemplateError`` when the template doesn't read, which fails the test.
    @Test func readsPlaceholders() throws {
        let template = try Template("{{x}} {url}/search?q={q}")
        #expect(template.parts == [.text("{x} "), .field("url"), .text("/search?q="), .query])
        #expect(template.fields == ["url"])
        #expect(template.usesQuery)
    }

    /// Checks that a stray brace or a bad name is an error.
    ///
    /// - Parameter text: The template as written.
    @Test(arguments: ["{url", "x}", "{URL}", "{}", "{a b}"])
    func rejectsMalformedPlaceholders(text: String) {
        #expect(throws: TemplateError.self) {
            try Template(text)
        }
    }

    /// Checks that a query in a URL is percent-encoded as UTF-8, so accents and spaces reach the site.
    ///
    /// - Throws: ``TemplateError`` when the template doesn't read, which fails the test.
    @Test func percentEncodesQueriesInURLs() throws {
        let template = try Template("https://example.com/search?q={q}")
        let expansion = template.expand(fields: [:], query: "café & crème/ü", home: "/h", asShell: false)
        #expect(expansion?.text == "https://example.com/search?q=caf%C3%A9%20%26%20cr%C3%A8me%2F%C3%BC")
        #expect(expansion?.placement == .url)
    }

    /// Checks that fields fill in before the query, so a field can hold `{q}` itself.
    ///
    /// - Throws: ``TemplateError`` when a template doesn't read, which fails the test.
    @Test func fillsFieldsBeforeTheQuery() throws {
        let fields = try ["search": Template("https://x.com/?q={q}")]
        let expansion = try Template("{search}").expand(fields: fields, query: "a b", home: "/h", asShell: false)
        #expect(expansion?.text == "https://x.com/?q=a%20b")
    }

    /// Checks that a path starts at the home folder for `~` and takes the query as typed.
    ///
    /// - Throws: ``TemplateError`` when the template doesn't read, which fails the test.
    @Test func expandsTildeInPaths() throws {
        let expansion = try Template("~/notes/{q}.md").expand(
            fields: [:],
            query: "a b",
            home: "/Users/me",
            asShell: false
        )
        #expect(expansion?.text == "/Users/me/notes/a b.md")
        #expect(expansion?.placement == .path)
    }

    /// Checks that a query in a shell command is one quoted argument, even with a quote in it.
    ///
    /// - Throws: ``TemplateError`` when the template doesn't read, which fails the test.
    @Test func quotesQueriesForTheShell() throws {
        let expansion = try Template("echo {q}").expand(fields: [:], query: "it's; rm", home: "/h", asShell: true)
        #expect(expansion?.text == "echo 'it'\\''s; rm'")
    }

    /// Checks that a missing field leaves the template unfilled, and says which.
    ///
    /// - Throws: ``TemplateError`` when the template doesn't read, which fails the test.
    @Test func reportsMissingFields() throws {
        let template = try Template("{url}")
        #expect(template.expand(fields: [:], query: nil, home: "/h", asShell: false) == nil)
        #expect(template.missingFields(in: [:]) == ["url"])
    }
}
