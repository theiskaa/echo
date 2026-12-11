import SwiftUI

/// A bar's View menu, named by its title beside an ellipsis, as VoiceOver reads it too: the one the picture's controls
/// fold into where the bar has no room for them, and the one the window's own items stand in where no menu bar holds
/// them.
struct ViewMenu<Content: View>: View {
  /// "View".
  let title: String
  @ViewBuilder let content: Content

  var body: some View {
    Menu {
      content
    } label: {
      Label(title, systemImage: "ellipsis")
    }
    .accessibilityLabel(title)
  }
}
