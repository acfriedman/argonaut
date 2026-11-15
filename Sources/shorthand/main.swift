import Foundation
import ShorthandConfig
import ShorthandLaunch
import ShorthandMatch

/// The version `--version` prints.
let version = "0.1.0"

/// What `shorthand` with no arguments, or `help`, prints.
let usage = """
usage: shorthand <command>

  check [file]        Load a phrases file and print its problems; exits 1 on errors.
  resolve <phrase…>   Print what a phrase opens, without opening it.
  run <phrase…>       Open what a phrase opens.
  list [verb]         Print the verbs, or the targets a verb takes.

The phrases file is $SHORTHAND_CONFIG, or ~/.config/shorthand/shorthand.toml.
"""

/// Writes a line to standard error, where messages that aren't the command's output go.
///
/// - Parameter text: The line.
func complain(_ text: String) {
    FileHandle.standardError.write(Data((text + "\n").utf8))
}

/// Loads the phrases file for a command that isn't `check`, mentioning problems without listing them.
///
/// - Returns: The vocabulary.
func loadVocabulary() -> Vocabulary {
    let file = Vocabulary.defaultFile
    let vocabulary = Vocabulary.load(file)
    let errors = vocabulary.problems.filter { $0.severity == .error }.count
    if errors > 0 {
        complain("shorthand: \(file.path) has \(counted(errors, "error")); run `shorthand check` to see them.")
    }
    return vocabulary
}

/// A count with its noun, made plural when it needs to be.
///
/// - Parameters:
///   - count: The count.
///   - noun: The noun, singular.
/// - Returns: Such as `1 verb` or `3 verbs`.
func counted(_ count: Int, _ noun: String) -> String {
    "\(count) \(noun)\(count == 1 ? "" : "s")"
}

/// Loads a phrases file and prints each problem in compiler format, then a summary.
///
/// - Parameter path: The file, or `nil` for the default one.
/// - Returns: The exit status: 1 when there are errors, 0 otherwise.
func check(_ path: String?) -> Int32 {
    let file = path.map { URL(fileURLWithPath: ($0 as NSString).expandingTildeInPath) } ?? Vocabulary.defaultFile
    let vocabulary = Vocabulary.load(file)
    vocabulary.problems.forEach { print($0) }
    let errors = vocabulary.problems.filter { $0.severity == .error }.count
    let targets = vocabulary.collections.reduce(0) { $0 + $1.targets.count }
    let parts = [
        counted(vocabulary.verbs.count, "verb"),
        counted(targets, "target"),
        counted(errors, "error"),
        counted(vocabulary.problems.count - errors, "warning")
    ]
    print("\(file.path): \(parts.joined(separator: ", "))")
    return errors > 0 ? 1 : 0
}

/// Resolves a phrase from the command line, reporting why when it doesn't.
///
/// - Parameter words: The phrase's words.
/// - Returns: The resolution, or `nil` after saying why there is none.
func resolution(of words: [String]) -> Resolution? {
    guard !words.isEmpty else {
        complain(usage)
        return nil
    }
    switch Resolver(vocabulary: loadVocabulary()).resolve(words.joined(separator: " ")) {
    case let .success(resolution):
        if let note = resolution.note {
            complain("shorthand: \(note)")
        }
        return resolution
    case let .failure(unresolved):
        complain("shorthand: \(unresolved.reason)")
        return nil
    }
}

/// Prints what an action does, as `open <url> with <app>` or `run <command>`.
///
/// - Parameter action: The action.
/// - Returns: The line.
func described(_ action: Action) -> String {
    switch action {
    case let .open(url, app):
        let place = url.isFileURL ? url.path : url.absoluteString
        return "open \(place)" + (app.map { " with \($0)" } ?? "")
    case let .run(command):
        return "run \(command)"
    case let .launch(app):
        return "launch \(app)"
    }
}

/// Prints the verbs, or the targets one verb takes, in aligned columns.
///
/// - Parameter key: A verb's key, or `nil` for every verb.
/// - Returns: The exit status: 1 when the verb doesn't exist or takes no targets, 0 otherwise.
func list(_ key: String?) -> Int32 {
    let vocabulary = loadVocabulary()
    var rows: [[String]]
    if let key {
        guard let verb = vocabulary.verb(key.lowercased()) else {
            complain("shorthand: No verb is named `\(key)`.")
            return 1
        }
        guard let name = verb.takes, let collection = vocabulary.collection(name) else {
            complain("shorthand: `\(verb.key)` takes no targets.")
            return 1
        }
        rows = collection.targets.map { [$0.key, $0.title] }
    } else {
        rows = vocabulary.verbs.map { [$0.key, $0.title, $0.takes ?? ($0.query != nil ? "(search)" : "")] }
    }
    let widths = (0 ..< (rows.first?.count ?? 0)).map { column in rows.map { $0[column].count }.max() ?? 0 }
    for row in rows {
        let cells = zip(row, widths).map { $0.padding(toLength: $1, withPad: " ", startingAt: 0) }
        print(cells.joined(separator: "  ").trimmingCharacters(in: .whitespaces))
    }
    return 0
}

let arguments = Array(CommandLine.arguments.dropFirst())
switch arguments.first {
case "check":
    exit(check(arguments.dropFirst().first))
case "resolve":
    guard let resolution = resolution(of: Array(arguments.dropFirst())) else { exit(1) }
    print(described(resolution.action))
case "run":
    guard let resolution = resolution(of: Array(arguments.dropFirst())) else { exit(1) }
    do {
        try await Launcher().perform(resolution.action)
    } catch {
        complain("shorthand: \(error)")
        exit(1)
    }
case "list":
    exit(list(arguments.dropFirst().first))
case "--version":
    print(version)
case nil, "help", "--help", "-h":
    print(usage)
default:
    complain(usage)
    exit(2)
}
