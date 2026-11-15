import AppKit
import ShorthandMatch

/// Why an action could not be performed, said as a sentence for the menu bar or the terminal.
public struct LaunchError: Error, Sendable, CustomStringConvertible {
    /// What went wrong.
    public let description: String
}

/// Performs what a phrase resolves to: opens a URL or file in an app, or runs a shell command.
public struct Launcher: Sendable {
    /// The folders searched for an app named in a verb's `with`, after the ones that can open the URL.
    private static let applicationFolders = [
        "/Applications",
        "/Applications/Utilities",
        "/System/Applications",
        "/System/Applications/Utilities",
        "/System/Library/CoreServices",
        "~/Applications"
    ]

    /// Makes a launcher.
    public init() {}

    /// Performs an action.
    ///
    /// - Parameter action: What to do.
    /// - Throws: ``LaunchError`` when the app or file isn't there, the system won't open it, or the
    ///   command fails.
    public func perform(_ action: Action) async throws(LaunchError) {
        switch action {
        case let .open(url, app):
            try await open(url, in: app)
        case let .run(command):
            try await run(command)
        case let .launch(app):
            try await launch(app)
        }
    }

    /// Opens a URL or file in an app, or in the system's default for it.
    ///
    /// - Parameters:
    ///   - url: What to open.
    ///   - app: The app's name or bundle identifier, or `nil` for the default.
    /// - Throws: ``LaunchError`` when the file or app isn't there, or the system won't open it.
    private func open(_ url: URL, in app: String?) async throws(LaunchError) {
        if url.isFileURL, !FileManager.default.fileExists(atPath: url.path) {
            throw LaunchError(description: "Nothing is at \((url.path as NSString).abbreviatingWithTildeInPath).")
        }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        do {
            if let app {
                guard let location = Self.application(named: app, toOpen: url) else {
                    throw LaunchError(description: "No app is named “\(app)”.")
                }
                _ = try await NSWorkspace.shared.open([url], withApplicationAt: location, configuration: configuration)
            } else {
                _ = try await NSWorkspace.shared.open(url, configuration: configuration)
            }
        } catch let error as LaunchError {
            throw error
        } catch {
            throw LaunchError(description: "Couldn't open \(url.absoluteString): \(error.localizedDescription)")
        }
    }

    /// Runs a command in a login `zsh`, so it sees the `PATH` your shell does.
    ///
    /// - Parameter command: The command.
    /// - Throws: ``LaunchError`` when it can't start or exits with a failure, with its output.
    private func run(_ command: String) async throws(LaunchError) {
        let finished = await withCheckedContinuation { continuation in
            DispatchQueue.global().async {
                continuation.resume(returning: Finished(running: command))
            }
        }
        guard finished.status == 0 else {
            let output = finished.output.trimmingCharacters(in: .whitespacesAndNewlines)
            let detail = output.isEmpty ? "" : ": \(output.suffix(300))"
            throw LaunchError(description: "`\(command)` exited with status \(finished.status)\(detail)")
        }
    }

    /// Opens an app on its own.
    ///
    /// - Parameter app: The app's name or bundle identifier.
    /// - Throws: ``LaunchError`` when no app has that name, or the system won't open it.
    private func launch(_ app: String) async throws(LaunchError) {
        guard let location = Self.application(named: app, toOpen: URL(string: "https://example.com")) else {
            throw LaunchError(description: "No app is named “\(app)”.")
        }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        do {
            _ = try await NSWorkspace.shared.openApplication(at: location, configuration: configuration)
        } catch {
            throw LaunchError(description: "Couldn't open \(app): \(error.localizedDescription)")
        }
    }

    /// Finds an app by bundle identifier or name.
    ///
    /// - Parameters:
    ///   - name: A bundle identifier such as `org.mozilla.firefox`, or a name such as `Firefox`.
    ///   - url: What it will open, since the apps that can open it are searched first; `nil` skips that search.
    /// - Returns: The app's location, or `nil` when no app has that identifier or name.
    public static func application(named name: String, toOpen url: URL?) -> URL? {
        let workspace = NSWorkspace.shared
        if let identified = workspace.urlForApplication(withBundleIdentifier: name) {
            return identified
        }
        let bundleName = name.lowercased().hasSuffix(".app") ? name : name + ".app"
        let handler = url.flatMap(workspace.urlsForApplications(toOpen:))?.first {
            $0.lastPathComponent.caseInsensitiveCompare(bundleName) == .orderedSame
        }
        if let handler {
            return handler
        }
        return applicationFolders.lazy
            .map { URL(fileURLWithPath: ($0 as NSString).expandingTildeInPath).appendingPathComponent(bundleName) }
            .first { FileManager.default.fileExists(atPath: $0.path) }
    }
}

/// A command that has run, with how it exited and what it printed.
private struct Finished: Sendable {
    /// The exit status, or -1 when it could not start.
    let status: Int32

    /// What it printed to standard output and standard error.
    let output: String

    /// Runs a command to the end, blocking the calling thread.
    ///
    /// - Parameter command: The command, run by `zsh -lc`.
    init(running command: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-lc", command]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        do {
            try process.run()
        } catch {
            status = -1
            output = error.localizedDescription
            return
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        status = process.terminationStatus
        output = String(bytes: data, encoding: .utf8) ?? ""
    }
}
