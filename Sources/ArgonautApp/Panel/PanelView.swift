import SwiftUI

/// The panel's content: the phrase field over the rows, and the file's problems under them.
struct PanelView: View {
    /// The panel's width.
    static let width: CGFloat = 680

    /// Each row's height.
    static let rowHeight: CGFloat = 40

    /// How many rows the list shows.
    static let visibleRows = 4

    /// The panel's height with the field and a full list, which it is centered on.
    static var fullHeight: CGFloat {
        58 + 1 + CGFloat(visibleRows) * rowHeight + 12
    }

    /// The panel's behavior, which holds what it shows and decides what each key and click does.
    let viewModel: PanelViewModel

    var body: some View {
        let state = viewModel.state
        return VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.secondary)
                PhraseFieldView(
                    text: state.text,
                    focusRequest: state.focusRequest,
                    onType: { viewModel.didType($0) },
                    onUp: { viewModel.didPressUp() },
                    onDown: { viewModel.didPressDown() },
                    onTab: { viewModel.didPressTab() },
                    onReturn: { viewModel.didPressReturn() },
                    onEscape: { viewModel.didPressEscape() }
                )
                .frame(height: 30)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            if !state.rows.isEmpty {
                Divider()
                rows(state)
            }
            if let problem = state.problem {
                Divider()
                Label {
                    Text(problem)
                } icon: {
                    Image(systemName: "exclamationmark.triangle.fill")
                }
                .font(.callout)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
            }
        }
        .frame(width: Self.width)
        .background {
            ZStack {
                Color(nsColor: .windowBackgroundColor).opacity(0.7)
                Rectangle().fill(.regularMaterial)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12))
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { viewModel.didChangeHeight($0) }
    }

    /// The rows, scrolling once there are more than fit.
    ///
    /// - Parameter state: What the panel shows.
    /// - Returns: The scrolling list of rows.
    private func rows(_ state: PanelViewState) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(state.rows) { row in
                        CandidateRowView(row: row, viewModel: viewModel)
                            .id(row.id)
                            .onTapGesture { viewModel.didTapRow(row.id) }
                    }
                }
                .padding(6)
            }
            .frame(height: CGFloat(min(state.rows.count, Self.visibleRows)) * Self.rowHeight + 12)
            .onChange(of: state.selectedRowID) { _, selected in
                guard let selected else { return }
                proxy.scrollTo(selected)
            }
        }
    }
}

/// One row: its title on the leading side and the keys that run it on the trailing side.
struct CandidateRowView: View {
    /// The row.
    let row: PanelViewState.Row

    /// The panel's behavior, which a shortcut is typed through.
    let viewModel: PanelViewModel

    /// Whether the shortcut field has the keyboard.
    @FocusState private var isShortcutFocused: Bool

    var body: some View {
        // The title leads and the keys trail, like a menu's shortcuts, so a long phrase never moves a title.
        HStack(spacing: 12) {
            if row.isNaming, let problem = viewModel.state.shortcutProblem {
                Text(problem)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.red)
                    .lineLimit(1)
            } else {
                Text(row.title)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
            }
            Spacer(minLength: 12)
            if row.isNaming {
                shortcutField
            } else {
                keys
            }
        }
        .padding(.horizontal, 12)
        .frame(height: PanelView.rowHeight)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(row.isSelected ? Color.accentColor.opacity(0.22) : .clear)
        )
        .opacity(row.isUnavailable ? 0.6 : 1)
        .contentShape(Rectangle())
    }

    /// The field a shortcut is typed into: Return saves it to the phrases file, Escape cancels.
    private var shortcutField: some View {
        TextField(
            "shortcut",
            text: Binding(get: { viewModel.state.shortcutDraft }, set: { viewModel.didTypeShortcut($0) })
        )
        .textFieldStyle(.plain)
        .font(.system(.callout, design: .monospaced).weight(.medium))
        .multilineTextAlignment(.trailing)
        .frame(width: 140)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.accentColor))
        .focused($isShortcutFocused)
        .onSubmit { viewModel.didSubmitShortcut() }
        .onExitCommand { viewModel.didCancelShortcut() }
        .onAppear {
            DispatchQueue.main.async { isShortcutFocused = true }
        }
    }

    /// The phrase that runs the row; a click on it starts giving the row a shortcut, as in Spotlight.
    private var keys: some View {
        Text(row.key)
            .font(.system(.callout, design: .monospaced).weight(.medium))
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .truncationMode(.head)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.08)))
            .layoutPriority(-1)
            .onTapGesture { viewModel.didTapKeys(of: row.id) }
            .help("Click to give this a shortcut")
    }
}
