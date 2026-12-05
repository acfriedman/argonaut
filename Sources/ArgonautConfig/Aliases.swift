import Foundation

public extension Vocabulary {
    /// Adds an alias to a phrases file's text, leaving every other line as it was.
    ///
    /// - Parameters:
    ///   - key: The alias's key, already checked with ``Vocabulary/aliasProblem(_:)``.
    ///   - phrase: The phrase it stands for.
    ///   - source: The file's text.
    /// - Returns: The text with `key = "phrase"` after the last line under `[aliases]`, or with an `[aliases]`
    ///   table added at the end when the file has none.
    static func addingAlias(_ key: String, for phrase: String, to source: String) -> String {
        let quoted = phrase.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
        let line = "\(key) = \"\(quoted)\""
        var lines = source.components(separatedBy: "\n")
        guard let header = lines.firstIndex(where: isAliasesHeader) else {
            var text = source
            if !text.isEmpty, !text.hasSuffix("\n") {
                text += "\n"
            }
            return text + (text.isEmpty ? "" : "\n") + "[aliases]\n" + line + "\n"
        }
        var insertion = header + 1
        var index = header + 1
        while index < lines.count, !lines[index].trimmingCharacters(in: .whitespaces).hasPrefix("[") {
            if !lines[index].trimmingCharacters(in: .whitespaces).isEmpty {
                insertion = index + 1
            }
            index += 1
        }
        lines.insert(line, at: insertion)
        return lines.joined(separator: "\n")
    }
}

/// Whether a line is the `[aliases]` header, perhaps with spaces or a comment.
///
/// - Parameter line: The line.
/// - Returns: `true` when it opens the `aliases` table.
private func isAliasesHeader(_ line: String) -> Bool {
    let code = line.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false).first ?? ""
    let compact = code.filter { !$0.isWhitespace }
    return compact == "[aliases]"
}
