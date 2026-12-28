import SwiftUI

/// Which of the Mac's displays shows, as a button that opens the list of them (``DisplayPicker``): in iOS's bar and on
/// the rail beside a sideways picture, only while the Mac has more than one. On a wide bar it says the display's name,
/// as the Mac's card does; where there is less room it is the symbol alone. VoiceOver reads the name either way.
struct DisplayButton: View {
  /// How it shows.
  enum Look {
    /// Its symbol and the display's name, in a capsule of its own.
    case named
    /// Its symbol alone, as the bar draws a button of its own.
    case symbol
    /// Its symbol alone, drawn as the buttons of the group it stands in (``SwiftUI/View/barGlyph()``).
    case grouped
  }

  let state: ViewerChromeState
  /// The name of the display shown.
  let shown: String
  let look: Look
  let send: (MainEvent) -> Void

  var body: some View {
    Menu {
      DisplayPicker(state: state, send: send)
    } label: {
      switch look {
      case .named:
        // Side by side by hand, as the bar draws a label by its symbol alone.
        HStack(spacing: Spacing.s) {
          symbol
          Text(shown)
            .font(Typography.callout)
            .lineLimit(1)
            .frame(maxWidth: ViewerLayout.displayNameWidth)
            .fixedSize()
        }
        .padding(.horizontal, Spacing.xs)
      case .symbol:
        symbol
      case .grouped:
        symbol
          .barGlyph()
      }
    }
    .accessibilityLabel(state.displayMenu)
    .accessibilityValue(shown)
    // By the words on it too, for Voice Control.
    .accessibilityInputLabels([state.displayMenu, shown])
    .accessibilityShowsLargeContentViewer {
      Label(shown, systemImage: Self.symbol)
    }
  }

  // In one ink, as the symbols beside it.
  private var symbol: some View {
    Image(systemName: Self.symbol)
      .symbolRenderingMode(.monochrome)
      .imageScale(.small)
  }

  // Two displays, as it stands only where there is more than one to choose from.
  private static let symbol = "display.2"
}

#if DEBUG
  #Preview("By its name, by its symbol, and in the group of a phone held sideways") {
    let state = PreviewStates.controlling
    if let shown = state.shownDisplayName {
      HStack(spacing: Spacing.l) {
        DisplayButton(state: state, shown: shown, look: .named) { _ in }
        DisplayButton(state: state, shown: shown, look: .symbol) { _ in }
        DisplayButton(state: state, shown: shown, look: .grouped) { _ in }
      }
      .padding()
    }
  }
#endif
