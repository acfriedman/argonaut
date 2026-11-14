/// A line and column in a file being read, counting from 1, so every key and value knows where it is written.
struct Position: Sendable, Hashable {
    /// The line.
    let line: Int

    /// The column, in Unicode scalars.
    let column: Int
}

/// A value read from TOML with where it starts, so a problem with it can point there.
struct TOMLNode {
    /// The value.
    let value: TOMLValue

    /// Where the value starts.
    let position: Position
}

/// The kinds of TOML value Shorthand reads: the ones its files use.
enum TOMLValue {
    /// A string, from any of TOML's four ways of writing one.
    case string(String)

    /// `true` or `false`.
    case boolean(Bool)

    /// An array of values.
    case array([TOMLNode])

    /// A table, from a `[header]`, dotted keys, or `{ inline }`.
    case table(TOMLTable)
}

/// One key of a table and its value, with where the key is written.
struct TOMLEntry {
    /// The key.
    let key: String

    /// Where the key is written.
    let position: Position

    /// The value.
    let node: TOMLNode
}

/// A TOML table, whose keys keep the order they are written in, so a file's order is the order it reads in.
final class TOMLTable {
    /// How a table came to be, which decides whether a later header may define it.
    enum Origin {
        /// A `[header]` names it.
        case header

        /// A deeper header implies it, as `[verbs.ff]` implies `verbs`.
        case implied

        /// A dotted key creates it, as `a.b = 1` creates `a`.
        case dotted

        /// It is written `{ inline }`, which closes it to further keys.
        case inline
    }

    /// How it came to be.
    var origin: Origin

    /// Its keys and values, in the order they are written.
    private(set) var entries: [TOMLEntry] = []

    /// Makes an empty table.
    ///
    /// - Parameter origin: How it came to be.
    init(origin: Origin) {
        self.origin = origin
    }

    /// The entry for a key, if the table has one.
    ///
    /// - Parameter key: The key.
    /// - Returns: The entry, or `nil` when the key is not set.
    func entry(_ key: String) -> TOMLEntry? {
        entries.first { $0.key == key }
    }

    /// Finds or makes the table a header names, creating the tables its path passes through.
    ///
    /// - Parameter path: The header's keys, starting from this table.
    /// - Returns: The table.
    /// - Throws: ``TOMLError`` when the path runs into a value or an inline table, or the table already
    ///   has a header.
    func open(_ path: [TOMLKey]) throws(TOMLError) -> TOMLTable {
        var table = self
        for (index, key) in path.enumerated() {
            let isLast = index == path.count - 1
            guard let existing = table.entry(key.name) else {
                table = table.addTable(at: key, origin: isLast ? .header : .implied)
                continue
            }
            guard case let .table(inner) = existing.node.value, inner.origin != .inline else {
                throw TOMLError(
                    message: "`\(key.name)` holds a value on line \(existing.position.line), so it can't be a table.",
                    position: key.position
                )
            }
            if isLast {
                guard inner.origin != .header else {
                    throw TOMLError(
                        message: "This table is already defined on line \(existing.position.line).",
                        position: key.position
                    )
                }
                inner.origin = .header
            }
            table = inner
        }
        return table
    }

    /// Sets a value at a dotted key, creating the tables the key passes through.
    ///
    /// - Parameters:
    ///   - node: The value.
    ///   - path: The key's parts, starting from this table.
    /// - Throws: ``TOMLError`` when the key is already set, or passes through a value or an inline table.
    func assign(_ node: TOMLNode, to path: [TOMLKey]) throws(TOMLError) {
        guard let last = path.last else { return }
        var current = self
        for key in path.dropLast() {
            guard let existing = current.entry(key.name) else {
                current = current.addTable(at: key, origin: .dotted)
                continue
            }
            guard case let .table(inner) = existing.node.value, inner.origin != .inline else {
                throw TOMLError(
                    message: "`\(key.name)` holds a value on line \(existing.position.line), so it can't hold keys.",
                    position: key.position
                )
            }
            current = inner
        }
        if let existing = current.entry(last.name) {
            throw TOMLError(
                message: "`\(last.name)` is already set on line \(existing.position.line).",
                position: last.position
            )
        }
        current.entries.append(TOMLEntry(key: last.name, position: last.position, node: node))
    }

    /// Adds an empty table under a key.
    ///
    /// - Parameters:
    ///   - key: The key, which this table must not have yet.
    ///   - origin: How the new table came to be.
    /// - Returns: The new table.
    private func addTable(at key: TOMLKey, origin: Origin) -> TOMLTable {
        let inner = TOMLTable(origin: origin)
        let node = TOMLNode(value: .table(inner), position: key.position)
        entries.append(TOMLEntry(key: key.name, position: key.position, node: node))
        return inner
    }
}

/// A key or one part of a dotted key, with where it is written.
struct TOMLKey {
    /// The key.
    let name: String

    /// Where it is written.
    let position: Position
}

/// A mistake in a TOML file, with where it is, so the file stops loading there with a reason.
struct TOMLError: Error {
    /// What is wrong, as a sentence.
    let message: String

    /// Where it is.
    let position: Position
}
