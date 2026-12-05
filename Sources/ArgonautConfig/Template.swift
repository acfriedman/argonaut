import Foundation

/// A string with placeholders, such as `https://example.com/search?q={q}`, that is filled in when a
/// phrase runs.
public struct Template: Sendable, Hashable {
    /// One piece of a template.
    public enum Part: Sendable, Hashable {
        /// Text kept as written.
        case text(String)

        /// A target's field, written `{name}`.
        case field(String)

        /// The phrase's query, written `{q}`.
        case query
    }

    /// Where a filled-in template lands, which decides how the query is encoded into it.
    public enum Placement: Sendable, Hashable {
        /// A URL with a scheme, where the query is percent-encoded.
        case url

        /// A file or folder path, where the query goes in as typed.
        case path

        /// A shell command, where the query is quoted as one argument.
        case shell
    }

    /// The pieces, in order.
    public let parts: [Part]

    /// The names of the fields the template uses, in order, so a target missing one is found before it runs.
    public var fields: [String] {
        parts.compactMap { part in
            if case let .field(name) = part {
                name
            } else {
                nil
            }
        }
    }

    /// Whether the template uses the query, written `{q}`.
    public var usesQuery: Bool {
        parts.contains(.query)
    }

    /// Makes a template from its pieces, for text such as a title that is never read for placeholders.
    ///
    /// - Parameter parts: The pieces.
    init(parts: [Part]) {
        self.parts = parts
    }

    /// Reads a template, so a mistake in it is found when the file loads rather than when a phrase runs.
    ///
    /// - Parameter text: The template as written, where `{{` and `}}` stand for literal braces.
    /// - Throws: ``TemplateError`` for a brace that is not part of a placeholder, or a placeholder that
    ///   does not name a field.
    public init(_ text: String) throws(TemplateError) {
        var parts: [Part] = []
        var literal = ""
        var index = text.startIndex
        while index < text.endIndex {
            let character = text[index]
            let next = text.index(after: index)
            let doubled = next < text.endIndex && text[next] == character
            switch character {
            case "{" where doubled, "}" where doubled:
                literal.append(character)
                index = text.index(after: next)
            case "{":
                guard let close = text[next...].firstIndex(of: "}") else {
                    throw TemplateError(
                        message: "A `{` starts a placeholder that never closes; write `{{` for a brace."
                    )
                }
                let name = String(text[next ..< close])
                guard isKey(name) else {
                    throw TemplateError(
                        message: "`{\(name)}` isn't a placeholder; name a lowercase field or write `{q}`."
                    )
                }
                if !literal.isEmpty {
                    parts.append(.text(literal))
                    literal = ""
                }
                parts.append(name == "q" ? .query : .field(name))
                index = text.index(after: close)
            case "}":
                throw TemplateError(message: "A `}` closes no placeholder; write `}}` for a brace.")
            default:
                literal.append(character)
                index = next
            }
        }
        if !literal.isEmpty {
            parts.append(.text(literal))
        }
        self.parts = parts
    }

    /// The fields the template uses that a target lacks, so the caller can say which one is missing.
    ///
    /// - Parameter fields: The target's fields.
    /// - Returns: The names used but not given, in order, none when the template can be filled in.
    public func missingFields(in fields: [String: Template]) -> [String] {
        self.fields.filter { fields[$0] == nil }
    }

    /// Fills in the fields and the query, encoding the query for where the result lands.
    ///
    /// - Parameters:
    ///   - fields: The target's fields, each a template that may use the query itself.
    ///   - query: The query, or `nil` when the phrase has none.
    ///   - home: The home folder, which a path starting with `~` starts from.
    ///   - asShell: Whether the result is a shell command rather than something to open.
    /// - Returns: The filled-in text, or `nil` when a field it uses is missing.
    ///
    /// Fields are filled in first and the query after, so a field such as a site's search URL can hold
    /// `{q}` itself. The result is a URL when the text before the query starts with a scheme, such as
    /// `https:`, and a path otherwise.
    public func expand(fields: [String: Template], query: String?, home: String, asShell: Bool) -> Expansion? {
        var pieces: [Part] = []
        for part in parts {
            if case let .field(name) = part {
                guard let field = fields[name] else { return nil }
                pieces += field.parts
            } else {
                pieces.append(part)
            }
        }
        let leading = pieces.prefix { $0 != .query }.compactMap { piece in
            if case let .text(literal) = piece {
                literal
            } else {
                nil
            }
        }.joined()
        let placement: Placement = asShell ? .shell : hasScheme(leading) ? .url : .path
        var text = ""
        for piece in pieces {
            switch piece {
            case let .text(literal): text += literal
            case .query: text += encode(query ?? "", for: placement)
            case .field: break
            }
        }
        if placement == .path {
            text = expandingTilde(text, home: home)
        }
        return Expansion(text: text, placement: placement)
    }
}

/// Whether text starts with a URL scheme, such as `https:`, which makes a template a URL rather than a path.
///
/// - Parameter text: The template's text before its query.
/// - Returns: `true` for a letter, then letters, digits, `+`, `-`, or `.`, then a colon.
private func hasScheme(_ text: String) -> Bool {
    guard let colon = text.firstIndex(of: ":"), colon > text.startIndex else { return false }
    let scheme = text[..<colon]
    guard let first = scheme.first, first.isASCII, first.isLetter else { return false }
    return scheme.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || "+-.".contains($0)) }
}

/// Encodes a query for where it lands, so a search with spaces or accents still reaches the site.
///
/// - Parameters:
///   - query: The query as typed.
///   - placement: Where the filled-in template lands.
/// - Returns: The query percent-encoded as UTF-8 for a URL, as typed for a path, or single-quoted for a shell.
private func encode(_ query: String, for placement: Template.Placement) -> String {
    switch placement {
    case .url: percentEncoded(query)
    case .path: query
    case .shell: "'" + query.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}

/// Percent-encodes every UTF-8 byte except the unreserved ones, so the query is one URL component.
///
/// - Parameter text: The text to encode.
/// - Returns: The text with each byte other than letters, digits, `-`, `.`, `_`, and `~` written `%XX`.
private func percentEncoded(_ text: String) -> String {
    let hex = Array("0123456789ABCDEF")
    var result = ""
    for byte in text.utf8 {
        let scalar = Unicode.Scalar(byte)
        let isUnreserved = ("a" ... "z").contains(scalar) || ("A" ... "Z").contains(scalar)
            || ("0" ... "9").contains(scalar) || "-._~".unicodeScalars.contains(scalar)
        if isUnreserved {
            result.unicodeScalars.append(scalar)
        } else {
            result += "%\(hex[Int(byte >> 4)])\(hex[Int(byte & 0x0F)])"
        }
    }
    return result
}

/// Replaces a leading `~` with the home folder, as a shell would.
///
/// - Parameters:
///   - path: The path as written.
///   - home: The home folder.
/// - Returns: The path starting at the home folder when it started with `~` or `~/`, and unchanged otherwise.
private func expandingTilde(_ path: String, home: String) -> String {
    if path == "~" {
        return home
    }
    guard path.hasPrefix("~/") else { return path }
    return home + path.dropFirst()
}

/// A mistake in a template, said as a sentence, so the problem that reports it can name the template.
public struct TemplateError: Error, Sendable, Hashable {
    /// What is wrong.
    public let message: String
}

/// A filled-in template and where it lands, so the caller knows whether it has a URL, a path, or a command.
public struct Expansion: Sendable, Hashable {
    /// The filled-in text.
    public let text: String

    /// Where it lands.
    public let placement: Template.Placement
}
