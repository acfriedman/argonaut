/// The keys an include may have, as a problem lists them.
private let includeKeyList = "path and trust"

extension VocabularyReader {
    /// Reads the files the `include` array names.
    ///
    /// - Parameter entry: The `include` entry in the root table.
    /// - Returns: The includes that are well formed, in order.
    mutating func readIncludes(_ entry: TOMLEntry) -> [Include] {
        guard case let .array(items) = entry.node.value else {
            report(
                .error,
                "`include` must be an array of files, as in `include = [{ path = \"team.toml\" }]`.",
                at: entry.position
            )
            return []
        }
        return items.compactMap { readInclude($0) }
    }

    /// Reads one include, a table with a `path` and an optional `trust`.
    ///
    /// - Parameter node: The include's node in the array.
    /// - Returns: The include, or `nil` when its shape is wrong.
    private mutating func readInclude(_ node: TOMLNode) -> Include? {
        guard case let .table(table) = node.value else {
            report(.error, "Each include must be a table, as in `{ path = \"team.toml\" }`.", at: node.position)
            return nil
        }
        var path: String?
        var trust: Trust?
        for field in table.entries {
            switch (field.key, field.node.value) {
            case let ("path", .string(text)) where !text.isEmpty:
                path = text
            case ("path", _):
                report(.error, "An include's `path` must be a file's path.", at: field.position)
                return nil
            case let ("trust", .string(text)) where Trust(rawValue: text) != nil:
                trust = Trust(rawValue: text)
            case ("trust", _):
                report(.error, "An include's `trust` must be `\"web\"` or `\"full\"`.", at: field.position)
                return nil
            default:
                report(
                    .error,
                    "An include has an unknown key `\(field.key)`; an include has \(includeKeyList).",
                    at: field.position
                )
                return nil
            }
        }
        guard let path else {
            report(.error, "An include needs a `path`.", at: node.position)
            return nil
        }
        return Include(path: path, trust: trust, location: location(node.position))
    }
}

/// A file another file includes, as the `include` array names it.
struct Include {
    /// The path as written: absolute, from `~`, or relative to the including file.
    let path: String

    /// The trust asked for, or `nil` when the include doesn't say.
    let trust: Trust?

    /// Where the include is written.
    let location: Location
}
