/// What a file's verbs and targets may do, so a file someone else edits can open web pages but never run
/// anything on this Mac.
///
/// The personal file always has full trust. An included file has the trust its `include` entry gives it,
/// `web` unless it says `full`, and never more than the file that includes it.
public enum Trust: String, Sendable, Hashable, Comparable, CaseIterable {
    /// Opens `http` and `https` URLs only, in the default browser or an app named in `with`.
    case web

    /// Does anything: opens paths and other URL schemes, and runs commands.
    case full

    /// Whether a trust allows less than another, so an action takes the lowest trust of what it came from.
    ///
    /// - Parameters:
    ///   - lhs: One trust.
    ///   - rhs: The other.
    /// - Returns: `true` when `lhs` is `web` and `rhs` is `full`.
    public static func < (lhs: Trust, rhs: Trust) -> Bool {
        lhs == .web && rhs == .full
    }
}
