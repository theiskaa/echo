import SwiftUI

/// A bar's View menu, named by its title beside an ellipsis, as VoiceOver reads it too: the one the picture's controls
/// fold into where the bar has no room for them, and the one the window's own items stand in where no menu bar holds
/// them.
struct ViewMenu<Content: View>: View {
  /// "View".
  let title: String
  /// Whether it stands in the group a narrow bar ends with, its ellipsis drawn as that group's buttons are
  /// (``SwiftUI/View/barGlyph()``), rather than as the bar draws a button of its own.
  var grouped = false
  @ViewBuilder let content: Content

  var body: some View {
    Menu {
      content
    } label: {
      if grouped {
        Image(systemName: Self.symbol)
          .barGlyph()
      } else {
        Label(title, systemImage: Self.symbol)
      }
    }
    .accessibilityLabel(title)
  }

  private static var symbol: String {
    "ellipsis"
  }
}

#if DEBUG
  #Preview("By its title, and in a narrow bar's group") {
    HStack(spacing: Spacing.l) {
      ForEach([false, true], id: \.self) { grouped in
        ViewMenu(title: PreviewStates.controlling.controlsMenu, grouped: grouped) {
          Button(PreviewStates.showKeys) {}
          Button(PreviewStates.customizeKeys) {}
        }
      }
    }
    .padding()
  }
#endif
