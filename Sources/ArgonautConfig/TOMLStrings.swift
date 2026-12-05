extension TOMLReader {
    /// Reads `"text"`, with escapes.
    ///
    /// - Returns: The string.
    /// - Throws: ``TOMLError`` for a string that runs past its line or a malformed escape.
    mutating func basicString() throws(TOMLError) -> String {
        let start = position
        advance()
        var text = ""
        while let scalar = peek() {
            switch scalar {
            case "\"":
                advance()
                return text
            case "\\":
                try text.unicodeScalars.append(escape())
            case "\n", "\r":
                throw TOMLError(
                    message: "Strings end on the line they start; write `\"\"\"` for one that spans lines.",
                    position: start
                )
            default:
                text.unicodeScalars.append(scalar)
                advance()
            }
        }
        throw TOMLError(message: "This string never ends; close it with `\"`.", position: start)
    }

    /// Reads `'text'`, taken as written.
    ///
    /// - Returns: The string.
    /// - Throws: ``TOMLError`` for a string that runs past its line.
    mutating func literalString() throws(TOMLError) -> String {
        let start = position
        advance()
        var text = ""
        while let scalar = peek() {
            switch scalar {
            case "'":
                advance()
                return text
            case "\n", "\r":
                throw TOMLError(
                    message: "Strings end on the line they start; write `'''` for one that spans lines.",
                    position: start
                )
            default:
                text.unicodeScalars.append(scalar)
                advance()
            }
        }
        throw TOMLError(message: "This string never ends; close it with `'`.", position: start)
    }

    /// Reads a string in triple quotes, which may span lines; a newline right after the opening quotes is
    /// left out.
    ///
    /// - Parameter literal: Whether it is `'''literal'''`, taken as written, rather than `"""basic"""`,
    ///   with escapes and line-ending backslashes.
    /// - Returns: The string.
    /// - Throws: ``TOMLError`` for a string that never ends or a malformed escape.
    mutating func multilineString(literal: Bool) throws(TOMLError) -> String {
        let start = position
        let quote: Unicode.Scalar = literal ? "'" : "\""
        let closing = String(repeating: String(quote), count: 3)
        advance(by: 3)
        if consume("\r") || peek() == "\n" {
            _ = consume("\n")
        }
        var text = ""
        while let scalar = peek() {
            if lookingAt(closing) {
                advance(by: 3)
                return text
            }
            if scalar == "\\", !literal {
                if skipLineEndingBackslash() {
                    continue
                }
                try text.unicodeScalars.append(escape())
            } else {
                text.unicodeScalars.append(scalar)
                advance()
            }
        }
        throw TOMLError(message: "This string never ends; close it with `\(closing)`.", position: start)
    }

    /// Skips a backslash that ends a line, and the blank space after it, as TOML asks inside `"""`.
    ///
    /// - Returns: `true` when the backslash ended a line and was skipped; `false` when it starts an
    ///   escape, which is left to read.
    private mutating func skipLineEndingBackslash() -> Bool {
        var lookahead = offset + 1
        while lookahead < scalars.count, scalars[lookahead] == " " || scalars[lookahead] == "\t" {
            lookahead += 1
        }
        guard lookahead < scalars.count, scalars[lookahead] == "\n" || scalars[lookahead] == "\r" else {
            return false
        }
        advance()
        while let scalar = peek(), " \t\r\n".unicodeScalars.contains(scalar) {
            advance()
        }
        return true
    }

    /// Reads an escape after a backslash.
    ///
    /// - Returns: The scalar it stands for.
    /// - Throws: ``TOMLError`` for an escape TOML doesn't define or a `\\u` that names no scalar.
    private mutating func escape() throws(TOMLError) -> Unicode.Scalar {
        let start = position
        advance()
        guard let scalar = advance() else {
            throw TOMLError(message: "Expected an escape after `\\`.", position: start)
        }
        if let simple = simpleEscapes[scalar] {
            return simple
        }
        guard scalar == "u" || scalar == "U" else {
            throw TOMLError(message: "`\\\(scalar)` isn't an escape TOML knows.", position: start)
        }
        let length = scalar == "u" ? 4 : 8
        var digits = ""
        while digits.unicodeScalars.count < length, let digit = peek(), digit.properties.isASCIIHexDigit {
            digits.unicodeScalars.append(digit)
            advance()
        }
        guard digits.unicodeScalars.count == length, let code = UInt32(digits, radix: 16),
              let decoded = Unicode.Scalar(code) else {
            throw TOMLError(message: "`\\\(scalar)` needs \(length) hex digits naming a character.", position: start)
        }
        return decoded
    }
}

/// The escapes that stand for one scalar each, by the letter after the backslash.
private let simpleEscapes: [Unicode.Scalar: Unicode.Scalar] = [
    "b": "\u{08}",
    "t": "\t",
    "n": "\n",
    "f": "\u{0C}",
    "r": "\r",
    "e": "\u{1B}",
    "\"": "\"",
    "\\": "\\"
]
