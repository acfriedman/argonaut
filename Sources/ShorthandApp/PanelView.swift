import ShorthandConfig
import ShorthandMatch
import SwiftUI

/// The panel's content: the phrase field over the rows, and the file's problems under them.
struct PanelView: View {
    /// The panel's width.
    static let width: CGFloat = 680

    /// Each row's height.
    static let rowHeight: CGFloat = 48

    /// How many rows show before the list scrolls.
    static let visibleRows = 8

    /// The panel's state.
    let model: PanelModel

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.secondary)
                PhraseField(
                    text: model.prompt.text,
                    focusRequest: model.focusRequest,
                    onType: { model.type($0) },
                    onCommand: { model.handle($0) }
                )
                .frame(height: 30)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            if !model.prompt.candidates.isEmpty {
                Divider()
                rows
            }
            if let message = problemMessage {
                Divider()
                Label {
                    Text(prose(message))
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
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { model.onResize($0) }
    }

    /// The rows, scrolling once there are more than fit.
    private var rows: some View {
        let candidates = model.prompt.candidates
        return ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Array(candidates.enumerated()), id: \.element.id) { index, candidate in
                        CandidateRow(candidate: candidate, isSelected: index == model.prompt.selection)
                            .id(candidate.id)
                            .onTapGesture { model.run(at: index) }
                    }
                }
                .padding(6)
            }
            .frame(height: CGFloat(min(candidates.count, Self.visibleRows)) * Self.rowHeight + 12)
            .onChange(of: model.prompt.selection) { _, selection in
                guard candidates.indices.contains(selection) else { return }
                proxy.scrollTo(candidates[selection].id)
            }
        }
    }

    /// The first error in the file, or the last failed run, with how many more errors there are.
    private var problemMessage: String? {
        // Warnings stay in the menu and `shorthand check`, since some, like a key that is both a verb and a
        // target, can be meant.
        let problems = model.library.problems.filter { $0.severity == .error }
        if let first = problems.first {
            let name = URL(fileURLWithPath: first.location.file).lastPathComponent
            let more = problems.count > 1 ? " (and \(problems.count - 1) more)" : ""
            return "\(name):\(first.location.line): \(first.message)\(more)"
        }
        return model.library.launchFailure
    }
}

/// One row: the key, the title, and what Return does.
struct CandidateRow: View {
    /// The row.
    let candidate: Candidate

    /// Whether it's highlighted.
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            Text(candidate.key)
                .font(.system(.body, design: .monospaced).weight(.semibold))
                .lineLimit(1)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.08)))
                .frame(minWidth: 64, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(candidate.outcome == .unavailable ? prose(candidate.title) : AttributedString(candidate.title))
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                if !detail.characters.isEmpty {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
            Spacer(minLength: 0)
            if candidate.outcome == .complete {
                Text("Tab")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: PanelView.rowHeight)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isSelected ? Color.accentColor.opacity(0.22) : .clear)
        )
        .opacity(candidate.outcome == .unavailable ? 0.6 : 1)
        .contentShape(Rectangle())
    }

    /// What Return opens, with the row's note after it.
    private var detail: AttributedString {
        var text = AttributedString(candidate.detail)
        if let note = candidate.note, !note.isEmpty {
            text += AttributedString(text.characters.isEmpty ? "" : " — ") + prose(note)
        }
        return text
    }
}

/// Reads a message's backticks as code, since problems and notes name keys the way the CLI prints them.
///
/// - Parameter message: The message, with keys in backticks.
/// - Returns: The message with each key in code, or as written when it isn't valid Markdown.
func prose(_ message: String) -> AttributedString {
    let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
    return (try? AttributedString(markdown: message, options: options)) ?? AttributedString(message)
}
