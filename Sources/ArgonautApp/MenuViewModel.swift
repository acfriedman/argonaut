import Observation

/// The menu bar's behavior: it turns the app's state into what the icon and the menu show, and decides what
/// each item does.
@MainActor
@Observable
final class MenuViewModel {
    /// How many problems the menu lists.
    private static let listedProblems = 5

    /// The app's state.
    private let app: AppModel

    /// Makes the menu bar's behavior for the app.
    ///
    /// - Parameter app: The app's state.
    init(app: AppModel) {
        self.app = app
    }

    /// What the icon and the menu show.
    var state: MenuViewState {
        let problems = app.library.problems
        return MenuViewState(
            iconName: app.library.hasErrors ? "exclamationmark.triangle" : "chevron.right.square",
            openTitle: "Open Argonaut (\(app.hotKey.label))",
            editTitle: "Edit \(app.library.file.lastPathComponent)",
            hotKeyProblem: app.hotKeyProblem,
            problemCount: problems.isEmpty ? nil : counted(problems.count, "problem"),
            problems: problems.prefix(Self.listedProblems).enumerated().map { index, problem in
                MenuViewState.Problem(id: index, title: "Line \(problem.location.line): \(problem.message)")
            },
            launchFailure: app.library.launchFailure
        )
    }

    /// A count with its noun, made plural when it needs to be.
    ///
    /// - Parameters:
    ///   - count: The count.
    ///   - noun: The noun, singular.
    /// - Returns: Such as `1 problem` or `3 problems`.
    private func counted(_ count: Int, _ noun: String) -> String {
        "\(count) \(noun)\(count == 1 ? "" : "s")"
    }

    /// Opens or closes the panel.
    func didTapOpen() {
        app.togglePanel()
    }

    /// Opens the phrases file in its editor.
    func didTapEdit() {
        app.library.edit()
    }

    /// Reads the phrases file again.
    func didTapReload() {
        app.library.reload()
    }

    /// Opens the phrases file, where the problem is.
    ///
    /// - Parameter _: The problem's ID.
    func didTapProblem(_: Int) {
        app.library.edit()
    }
}
