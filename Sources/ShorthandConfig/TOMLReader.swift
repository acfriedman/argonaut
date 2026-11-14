/// Reads the parts of TOML that Shorthand's files use, with the position of every key and value, so each
/// problem can name its line and column.
///
/// It reads comments, bare, quoted, and dotted keys, `[table]` headers, strings in all four forms,
/// `true` and `false`, arrays, and inline tables, which may span lines. Numbers, dates, and `[[arrays of
/// tables]]` are errors, since no part of a phrases file uses them.
struct TOMLReader {
    /// The file's text.
    let scalars: [Unicode.Scalar]

    /// The next scalar to read.
    private(set) var offset = 0

    /// The line of the next scalar.
    private var line = 1

    /// The column of the next scalar.
    private var column = 1

    /// Reads a whole file into its root table.
    ///
    /// - Parameter source: The file's text.
    /// - Returns: The root table.
    /// - Throws: ``TOMLError`` at the first mistake.
    static func read(_ source: String) throws(TOMLError) -> TOMLTable {
        var reader = TOMLReader(scalars: Array(source.unicodeScalars))
        return try reader.document()
    }

    /// Reads every line, each a key and value, a table header, a comment, or nothing.
    ///
    /// - Returns: The root table.
    /// - Throws: ``TOMLError`` at the first mistake.
    private mutating func document() throws(TOMLError) -> TOMLTable {
        let root = TOMLTable(origin: .header)
        var current = root
        while true {
            skipSpaces()
            guard let scalar = peek() else { break }
            switch scalar {
            case "#":
                skipComment()
            case "\n", "\r":
                try newline()
            case "[":
                current = try header(in: root)
                try endOfLine()
            default:
                try keyValue(into: current)
                try endOfLine()
            }
        }
        return root
    }

    /// Reads a `[header]` and opens its table.
    ///
    /// - Parameter root: The root table, which the header's path starts from.
    /// - Returns: The table the header names, where the keys that follow go.
    /// - Throws: ``TOMLError`` for an array of tables, a malformed name, or a table defined twice.
    private mutating func header(in root: TOMLTable) throws(TOMLError) -> TOMLTable {
        let start = position
        advance()
        if peek() == "[" {
            throw TOMLError(
                message: "Arrays of tables, `[[…]]`, aren't supported; give each entry its own key.",
                position: start
            )
        }
        let path = try keyPath()
        guard consume("]") else {
            throw TOMLError(message: "Expected `]` to close the table's name.", position: position)
        }
        return try root.open(path)
    }

    /// Reads `key = value` into a table.
    ///
    /// - Parameter table: The table the key goes in.
    /// - Throws: ``TOMLError`` for a malformed key or value, or a key set twice.
    private mutating func keyValue(into table: TOMLTable) throws(TOMLError) {
        let path = try keyPath()
        guard consume("=") else {
            throw TOMLError(message: "Expected `=` after the key.", position: position)
        }
        skipSpaces()
        try table.assign(value(), to: path)
    }

    /// Reads a value.
    ///
    /// - Returns: The value and where it starts.
    /// - Throws: ``TOMLError`` for a malformed value, or a number or date, which Shorthand doesn't read.
    private mutating func value() throws(TOMLError) -> TOMLNode {
        let start = position
        switch peek() {
        case "\"" where lookingAt("\"\"\""):
            return try TOMLNode(value: .string(multilineString(literal: false)), position: start)
        case "\"":
            return try TOMLNode(value: .string(basicString()), position: start)
        case "'" where lookingAt("'''"):
            return try TOMLNode(value: .string(multilineString(literal: true)), position: start)
        case "'":
            return try TOMLNode(value: .string(literalString()), position: start)
        case "[":
            return try array()
        case "{":
            return try inlineTable()
        default:
            return try bareValue(at: start)
        }
    }

    /// Reads `[a, b]`, which may span lines and end in a comma.
    ///
    /// - Returns: The array and where it starts.
    /// - Throws: ``TOMLError`` for a malformed value, a missing `,`, or an array that never closes.
    private mutating func array() throws(TOMLError) -> TOMLNode {
        let start = position
        advance()
        var items: [TOMLNode] = []
        while try !closes("]", openedAt: start, noun: "array") {
            try items.append(value())
            try skipBlanks()
            if consume(",") {
                continue
            }
            guard try closes("]", openedAt: start, noun: "array") else {
                throw TOMLError(message: "Expected `,` or `]` in the array.", position: position)
            }
            break
        }
        return TOMLNode(value: .array(items), position: start)
    }

    /// Reads `{ a = 1, b = 2 }`, which may span lines and end in a comma.
    ///
    /// - Returns: The table and where it starts.
    /// - Throws: ``TOMLError`` for a malformed key or value, a key set twice, a missing `,`, or a table
    ///   that never closes.
    private mutating func inlineTable() throws(TOMLError) -> TOMLNode {
        let start = position
        advance()
        let table = TOMLTable(origin: .inline)
        while try !closes("}", openedAt: start, noun: "inline table") {
            let path = try keyPath()
            guard consume("=") else {
                throw TOMLError(message: "Expected `=` after the key.", position: position)
            }
            skipSpaces()
            try table.assign(value(), to: path)
            try skipBlanks()
            if consume(",") {
                continue
            }
            guard try closes("}", openedAt: start, noun: "inline table") else {
                throw TOMLError(message: "Expected `,` or `}` in the inline table.", position: position)
            }
            break
        }
        return TOMLNode(value: .table(table), position: start)
    }

    /// Skips the blank space inside an array or inline table, then reads its closing bracket if it's next.
    ///
    /// - Parameters:
    ///   - closer: The closing bracket.
    ///   - start: Where the array or table opened, which a missing closer is reported at.
    ///   - noun: What it is, for the problem.
    /// - Returns: `true` when the closer was next, and so was read.
    /// - Throws: ``TOMLError`` when the file ends first.
    private mutating func closes(
        _ closer: Unicode.Scalar,
        openedAt start: Position,
        noun: String
    ) throws(TOMLError) -> Bool {
        try skipBlanks()
        guard peek() != nil else {
            throw TOMLError(message: "This \(noun) never closes; end it with `\(closer)`.", position: start)
        }
        return consume(closer)
    }

    /// Reads a key, dotted or not, and the spaces around it.
    ///
    /// - Returns: The key's parts, at least one.
    /// - Throws: ``TOMLError`` when no key is there.
    private mutating func keyPath() throws(TOMLError) -> [TOMLKey] {
        var path: [TOMLKey] = []
        repeat {
            skipSpaces()
            try path.append(key())
            skipSpaces()
        } while consume(".")
        return path
    }

    /// Reads one part of a key: bare, or quoted like a string.
    ///
    /// - Returns: The key.
    /// - Throws: ``TOMLError`` when no key is there.
    private mutating func key() throws(TOMLError) -> TOMLKey {
        let start = position
        switch peek() {
        case "\"":
            return try TOMLKey(name: basicString(), position: start)
        case "'":
            return try TOMLKey(name: literalString(), position: start)
        default:
            var name = ""
            while let scalar = peek(), isBareKeyScalar(scalar) {
                name.unicodeScalars.append(scalar)
                advance()
            }
            guard !name.isEmpty else {
                throw TOMLError(message: "Expected a key.", position: start)
            }
            return TOMLKey(name: name, position: start)
        }
    }

    /// Where the next scalar is.
    var position: Position {
        Position(line: line, column: column)
    }

    /// Reads `true` or `false`, the only unquoted values Shorthand reads.
    ///
    /// - Parameter start: Where the value starts.
    /// - Returns: The boolean.
    /// - Throws: ``TOMLError`` for anything else, such as a number or a date.
    private mutating func bareValue(at start: Position) throws(TOMLError) -> TOMLNode {
        var word = ""
        while let scalar = peek(), !" \t\r\n,]}#".unicodeScalars.contains(scalar) {
            word.unicodeScalars.append(scalar)
            advance()
        }
        switch word {
        case "true":
            return TOMLNode(value: .boolean(true), position: start)
        case "false":
            return TOMLNode(value: .boolean(false), position: start)
        case "":
            throw TOMLError(message: "Expected a value.", position: start)
        default:
            throw TOMLError(
                message: "Shorthand reads strings, `true`, `false`, arrays, and tables, but not `\(word)`.",
                position: start
            )
        }
    }
}

/// Whether a scalar can be part of a bare key: a letter, digit, `_`, or `-`, as TOML defines.
///
/// - Parameter scalar: The scalar.
/// - Returns: `true` when it can.
private func isBareKeyScalar(_ scalar: Unicode.Scalar) -> Bool {
    ("a" ... "z").contains(scalar) || ("A" ... "Z").contains(scalar) || ("0" ... "9").contains(scalar)
        || scalar == "_" || scalar == "-"
}

extension TOMLReader {
    /// Ends a line after a value or header: spaces, an optional comment, then a newline or the end.
    ///
    /// - Throws: ``TOMLError`` when anything else follows.
    private mutating func endOfLine() throws(TOMLError) {
        skipSpaces()
        if peek() == "#" {
            skipComment()
        }
        guard peek() != nil else { return }
        guard peek() == "\n" || peek() == "\r" else {
            throw TOMLError(message: "Expected a new line here.", position: position)
        }
        try newline()
    }

    /// Skips spaces and tabs.
    private mutating func skipSpaces() {
        while peek() == " " || peek() == "\t" {
            advance()
        }
    }

    /// Skips spaces, newlines, and comments, as arrays and inline tables allow between their values.
    ///
    /// - Throws: ``TOMLError`` for a `\r` on its own.
    private mutating func skipBlanks() throws(TOMLError) {
        while let scalar = peek() {
            switch scalar {
            case " ", "\t": advance()
            case "#": skipComment()
            case "\n", "\r": try newline()
            default: return
            }
        }
    }

    /// Skips a comment, up to its newline.
    private mutating func skipComment() {
        while let scalar = peek(), scalar != "\n", scalar != "\r" {
            advance()
        }
    }

    /// Reads a newline, `\n` or `\r\n`.
    ///
    /// - Throws: ``TOMLError`` for a `\r` on its own.
    private mutating func newline() throws(TOMLError) {
        if consume("\r"), peek() != "\n" {
            throw TOMLError(message: "A carriage return must be followed by a newline.", position: position)
        }
        _ = consume("\n")
    }

    /// Reads one scalar when it is the one given.
    ///
    /// - Parameter scalar: The scalar wanted.
    /// - Returns: `true` when it was next, and so was read.
    mutating func consume(_ scalar: Unicode.Scalar) -> Bool {
        guard peek() == scalar else { return false }
        advance()
        return true
    }

    /// Whether the text ahead starts with a string.
    ///
    /// - Parameter text: The string.
    /// - Returns: `true` when the next scalars are the string's.
    func lookingAt(_ text: String) -> Bool {
        let wanted = Array(text.unicodeScalars)
        guard offset + wanted.count <= scalars.count else { return false }
        return Array(scalars[offset ..< offset + wanted.count]) == wanted
    }

    /// Reads several scalars.
    ///
    /// - Parameter count: How many.
    mutating func advance(by count: Int) {
        for _ in 0 ..< count {
            advance()
        }
    }

    /// Reads one scalar, keeping the line and column up to date.
    ///
    /// - Returns: The scalar, or `nil` at the end of the file.
    @discardableResult
    mutating func advance() -> Unicode.Scalar? {
        guard let scalar = peek() else { return nil }
        offset += 1
        if scalar == "\n" {
            line += 1
            column = 1
        } else {
            column += 1
        }
        return scalar
    }

    /// The next scalar, without reading it.
    ///
    /// - Returns: The scalar, or `nil` at the end of the file.
    func peek() -> Unicode.Scalar? {
        offset < scalars.count ? scalars[offset] : nil
    }
}
