/// Where something is written in a phrases file, so a problem can point at it.
public struct Location: Sendable, Hashable, CustomStringConvertible {
    /// The file's path.
    public let file: String

    /// The line, counting from 1.
    public let line: Int

    /// The column, counting from 1.
    public let column: Int

    /// The location as compilers and editors write it, `file:line:column`.
    public var description: String {
        "\(file):\(line):\(column)"
    }
}

/// Something wrong in a phrases file, at the place it is written, so it can be fixed there.
public struct Problem: Sendable, Hashable, CustomStringConvertible {
    /// How much a problem matters.
    public enum Severity: String, Sendable, Hashable {
        /// Something was left out or could not be read.
        case error

        /// Something loaded but is probably not what was meant.
        case warning
    }

    /// How much it matters.
    public let severity: Severity

    /// What is wrong, as a sentence.
    public let message: String

    /// Where it is written.
    public let location: Location

    /// The problem in compiler format, `file:line:column: error: message`, which editors and CI logs link.
    public var description: String {
        "\(location): \(severity.rawValue): \(message)"
    }
}
