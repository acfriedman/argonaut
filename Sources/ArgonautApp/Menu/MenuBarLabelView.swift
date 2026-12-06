import SwiftUI

/// The menu bar icon, which turns to a warning when the phrases file has errors.
struct MenuBarLabelView: View {
    /// The menu bar's behavior, which holds what the icon shows.
    let viewModel: MenuViewModel

    var body: some View {
        Image(systemName: viewModel.state.iconName)
    }
}
