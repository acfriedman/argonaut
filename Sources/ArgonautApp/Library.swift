import AppKit
import ArgonautConfig
import ArgonautMatch
import Observation
import UniformTypeIdentifiers

/// The phrases file the app reads, its vocabulary, and what's wrong with it, kept current as the file is
/// saved, so the menu and the panel show the same state.
@MainActor
@Observable
final class Library {
    /// The defaults key that holds a file chosen in Settings.
    private static let fileKey = "phrasesFile"

    /// The file to read: `ARGONAUT_CONFIG` when set, then the file chosen in Settings, then the standard one.
    static var chosenFile: URL {
        if ProcessInfo.processInfo.environment["ARGONAUT_CONFIG"] != nil {
            return Vocabulary.defaultFile
        }
        if let path = UserDefaults.standard.string(forKey: fileKey) {
            return URL(fileURLWithPath: path)
        }
        return Vocabulary.standardFile
    }

    /// The file being read.
    private(set) var file: URL

    /// The verbs and targets of the last version of the file that parsed.
    private(set) var vocabulary = Vocabulary.empty

    /// Why the last action that ran failed, until the next one succeeds.
    private(set) var launchFailure: String?

    /// How often each phrase has run from the panel.
    private(set) var usage = Usage()

    /// Where the tally is kept: `ARGONAUT_USAGE` when set, and the app's support folder otherwise.
    @ObservationIgnored private let usageFile: URL = {
        if let path = ProcessInfo.processInfo.environment["ARGONAUT_USAGE"], !path.isEmpty {
            return URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
        }
        return URL.applicationSupportDirectory.appendingPathComponent("Argonaut/usage.json")
    }()

    /// Called after every reload, so the panel can match against the new vocabulary.
    @ObservationIgnored var onReload: () -> Void = {}

    /// Watches the file and each file it includes for saves, by file.
    @ObservationIgnored private var watchers: [URL: FileWatcher] = [:]

    /// The file and each file it includes, as the last reload found them, which ``watch()`` watches.
    @ObservationIgnored private var files: [URL] = []

    /// Whether ``watch()`` has started, so a reload that finds a new include watches it too.
    @ObservationIgnored private var isWatching = false

    /// What's wrong with the file as it is now, even when an earlier version is still in use.
    var problems: [Problem] {
        vocabulary.problems
    }

    /// Whether any problem is an error.
    var hasErrors: Bool {
        vocabulary.hasErrors
    }

    /// Makes a matcher for the current vocabulary and tally, listing as many rows as the panel shows.
    var matcher: Matcher {
        Matcher(resolver: Resolver(vocabulary: vocabulary), usage: usage, limit: PanelView.visibleRows)
    }

    /// Starts with a file, read right away.
    ///
    /// - Parameter file: The file.
    init(file: URL) {
        self.file = file
        if let data = try? Data(contentsOf: usageFile), let saved = try? JSONDecoder().decode(Usage.self, from: data) {
            usage = saved
        }
        reload()
    }

    /// Switches to another file, or back to the standard one.
    ///
    /// - Parameter file: The file, or `nil` for the standard one.
    func choose(_ file: URL?) {
        if let file {
            UserDefaults.standard.set(file.path, forKey: Self.fileKey)
        } else {
            UserDefaults.standard.removeObject(forKey: Self.fileKey)
        }
        self.file = file ?? Vocabulary.standardFile
        createStarterIfNeeded()
        reload()
        watch()
    }

    /// Writes the starter file when the standard file doesn't exist yet, so a first launch has phrases to try.
    func createStarterIfNeeded() {
        guard isStandardFile, !FileManager.default.fileExists(atPath: file.path) else { return }
        do {
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try Vocabulary.starter.write(to: file, atomically: true, encoding: .utf8)
        } catch {
            launchFailure = "Couldn't create \(file.path): \(error.localizedDescription)"
        }
        reload()
    }

    /// Whether the file is the standard one rather than one chosen in Settings.
    var isStandardFile: Bool {
        file.standardizedFileURL == Vocabulary.standardFile.standardizedFileURL
    }

    /// Opens a file in its editor, or the default text editor when nothing claims `.toml`.
    ///
    /// - Parameter location: The file, or `nil` for the phrases file.
    func edit(_ location: URL? = nil) {
        let target = location ?? file
        let workspace = NSWorkspace.shared
        if workspace.urlForApplication(toOpen: target) != nil {
            workspace.open(target)
        } else if let editor = workspace.urlForApplication(toOpen: .plainText) {
            workspace.open([target], withApplicationAt: editor, configuration: NSWorkspace.OpenConfiguration())
        }
    }

    /// Records how the last action went, so a failure shows in the menu and the panel.
    ///
    /// - Parameter failure: Why it failed, or `nil` when it worked.
    func report(_ failure: String?) {
        launchFailure = failure
    }

    /// Adds an alias to the phrases file and reloads it, writing through a link from a dotfiles repo to the
    /// file it points at.
    ///
    /// - Parameters:
    ///   - key: The alias's key, already checked.
    ///   - phrase: The phrase it stands for; one that starts with an alias is written out in full.
    /// - Throws: An error when the file can't be read or written.
    func addAlias(_ key: String, for phrase: String) throws {
        var words = phrase.split(whereSeparator: \.isWhitespace).map(String.init)
        if let first = words.first, let alias = vocabulary.alias(first.lowercased()) {
            words = alias.phrase.split(whereSeparator: \.isWhitespace).map(String.init) + words.dropFirst()
        }
        let target = file.resolvingSymlinksInPath()
        let source = try String(contentsOf: target, encoding: .utf8)
        let updated = Vocabulary.addingAlias(key, for: words.joined(separator: " "), to: source)
        try updated.write(to: target, atomically: true, encoding: .utf8)
        reload()
    }

    /// Reads the file again, keeping the last vocabulary that parsed when this one doesn't.
    func reload() {
        let loaded = Vocabulary.load(file)
        vocabulary = loaded.isParsed || vocabulary.verbs.isEmpty ? loaded : vocabulary.withProblems(loaded.problems)
        files = loaded.files.isEmpty ? [file] : loaded.files
        if isWatching {
            watch()
        }
        onReload()
    }

    /// Starts reloading whenever the file or a file it includes is saved.
    func watch() {
        isWatching = true
        let wanted = Set(files)
        for (watched, watcher) in watchers where !wanted.contains(watched) {
            watcher.stop()
            watchers[watched] = nil
        }
        for read in files where watchers[read] == nil {
            let watcher = FileWatcher(file: read) { [weak self] in
                self?.reload()
            }
            watcher.start()
            watchers[read] = watcher
        }
    }

    /// Counts a run of a phrase and saves the tally, so the panel leads with it next time.
    ///
    /// - Parameter phrase: The phrase that ran.
    func record(_ phrase: String) {
        usage.record(phrase)
        do {
            try FileManager.default.createDirectory(
                at: usageFile.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(usage).write(to: usageFile, options: .atomic)
        } catch {
            launchFailure = "Couldn't save how often phrases run: \(error.localizedDescription)"
        }
    }
}

/// Calls back when a file is written, replaced, or moved, so the library can reload it.
///
/// Editors often save by replacing the file, which ends a watch on the old one, so a replaced file is
/// watched again by its path, which also follows a symbolic link from a dotfiles repo.
@MainActor
final class FileWatcher {
    /// The file.
    private let file: URL

    /// What to call on a change.
    private let onChange: @MainActor () -> Void

    /// The current watch.
    private var source: DispatchSourceFileSystemObject?

    /// Whether the watch was stopped, so a pending retry doesn't restart it.
    private var isStopped = false

    /// Makes a watcher that hasn't started.
    ///
    /// - Parameters:
    ///   - file: The file.
    ///   - onChange: What to call on a change.
    init(file: URL, onChange: @escaping @MainActor () -> Void) {
        self.file = file
        self.onChange = onChange
    }

    /// Starts watching.
    func start() {
        isStopped = false
        arm()
    }

    /// Opens the file and watches it, or tries again shortly when it isn't there.
    private func arm() {
        guard !isStopped else { return }
        let descriptor = Darwin.open(file.path, O_EVTONLY)
        guard descriptor >= 0 else {
            retry()
            return
        }
        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: descriptor,
            eventMask: [.write, .extend, .delete, .rename],
            queue: .main
        )
        source.setEventHandler { [weak self] in
            MainActor.assumeIsolated {
                self?.changed()
            }
        }
        source.setCancelHandler {
            close(descriptor)
        }
        source.resume()
        self.source = source
    }

    /// Reloads after a change, and watches the file again when it was replaced or moved.
    private func changed() {
        guard let events = source?.data else { return }
        if events.contains(.delete) || events.contains(.rename) {
            source?.cancel()
            source = nil
            retry(after: .milliseconds(100))
        }
        onChange()
    }

    /// Arms the watch again after a pause.
    ///
    /// - Parameter delay: How long to wait.
    private func retry(after delay: Duration = .seconds(2)) {
        Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard let self, !self.isStopped else { return }
            arm()
            if source != nil, delay < .seconds(1) {
                onChange()
            }
        }
    }

    /// Stops watching.
    func stop() {
        isStopped = true
        source?.cancel()
        source = nil
    }
}
