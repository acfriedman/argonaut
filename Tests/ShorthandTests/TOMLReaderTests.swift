@testable import ShorthandConfig
import Testing

/// Pins what the TOML reader accepts and where it says a mistake is.
struct TOMLReaderTests {
    /// Checks that headers, dotted keys, inline tables, arrays, and every string form read as TOML defines them.
    ///
    /// - Throws: ``TOMLError`` when the source doesn't read, which fails the test.
    @Test func readsTheTOMLAPhrasesFileUses() throws {
        let root = try TOMLReader.read(#"""
        # a comment
        name = "basic \"quoted\" \u00E9"
        raw = 'C:\path'
        flag = true  # trailing comment
        list = [ "a", 'b',
          "c", ]
        multi = """
        one \
          two"""
        literal = '''
        kept \n'''

        [verbs.ff]
        a.b = "dotted"
        inline = { x = "1", y = { z = "2" } }
        """#)
        #expect(string(root, "name") == "basic \"quoted\" é")
        #expect(string(root, "raw") == #"C:\path"#)
        #expect(string(root, "multi") == "one two")
        #expect(string(root, "literal") == #"kept \n"#)
        guard case .boolean(true) = root.entry("flag")?.node.value else {
            Issue.record("flag isn't true")
            return
        }
        guard case let .array(items) = root.entry("list")?.node.value else {
            Issue.record("list isn't an array")
            return
        }
        #expect(items.count == 3)
        let firefox = try #require(table(table(root, "verbs"), "ff"))
        #expect(string(table(firefox, "a"), "b") == "dotted")
        #expect(string(table(table(firefox, "inline"), "y"), "z") == "2")
    }

    /// A string value in a table.
    ///
    /// - Parameters:
    ///   - table: The table, or `nil`.
    ///   - key: The key.
    /// - Returns: The string, or `nil` when the key isn't a string.
    private func string(_ table: TOMLTable?, _ key: String) -> String? {
        guard case let .string(text) = table?.entry(key)?.node.value else { return nil }
        return text
    }

    /// Checks that keys keep the order they're written in, which is the order the panel lists them.
    ///
    /// - Throws: ``TOMLError`` when the source doesn't read, which fails the test.
    @Test func keepsKeysInFileOrder() throws {
        let root = try TOMLReader.read("c = 'c'\na = 'a'\nb = 'b'\n")
        #expect(root.entries.map(\.key) == ["c", "a", "b"])
    }

    /// Checks that each key and value knows its line and column.
    ///
    /// - Throws: ``TOMLError`` when the source doesn't read, which fails the test.
    @Test func recordsPositions() throws {
        let root = try TOMLReader.read("\n[sites]\n  te = { url = 'x' }\n")
        let entry = try #require(table(root, "sites")?.entry("te"))
        #expect(entry.position == Position(line: 3, column: 3))
        #expect(entry.node.position == Position(line: 3, column: 8))
    }

    /// A table value in a table.
    ///
    /// - Parameters:
    ///   - table: The table, or `nil`.
    ///   - key: The key.
    /// - Returns: The inner table, or `nil` when the key isn't a table.
    private func table(_ table: TOMLTable?, _ key: String) -> TOMLTable? {
        guard case let .table(inner) = table?.entry(key)?.node.value else { return nil }
        return inner
    }

    /// Checks the mistakes a hand-edited file makes, each with where it is.
    ///
    /// - Parameters:
    ///   - source: The file's text.
    ///   - line: The line the mistake should be reported on.
    ///   - column: The column it should be reported at.
    ///   - message: Part of the message it should give.
    @Test(arguments: [
        ("a = 'x'\na = 'y'\n", 2, 1, "already set on line 1"),
        ("[t]\n[t]\n", 2, 2, "already defined on line 1"),
        ("a = 3\n", 1, 5, "but not `3`"),
        ("a = \"open\n", 1, 5, "end on the line they start"),
        ("a = { b = 'c'\n", 1, 5, "never closes"),
        ("[[t]]\n", 1, 1, "Arrays of tables"),
        ("a = 'x' b = 'y'\n", 1, 9, "Expected a new line"),
        ("a 'x'\n", 1, 3, "Expected `=`"),
        ("t = { a = 'b' }\n[t]\n", 2, 2, "can't be a table")
    ])
    func reportsMistakesWhereTheyAre(source: String, line: Int, column: Int, message: String) {
        do {
            _ = try TOMLReader.read(source)
            Issue.record("\(source.debugDescription) read without an error")
        } catch {
            #expect(error.position == Position(line: line, column: column))
            #expect(error.message.contains(message))
        }
    }
}
