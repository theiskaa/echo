import SwiftUI

/// What opens a Mac, on the home's card and on the Mac's page: the button that opens it as the person starts, and
/// beside it, as wide, the quiet one that opens it the other way. Where the two don't fit with their symbols they stand
/// without, and where not even so, or where text is at an accessibility size, one under the other.
struct OpenButtons<Main: View>: View {
  let other: OtherOpenState?
  /// Whether the two share all the width there is, rather than each be as wide as its words.
  let fills: Bool
  let send: (MobileEvent) -> Void
  /// The first button, with its symbol or without.
  @ViewBuilder let main: (_ showsSymbol: Bool) -> Main
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    if textSize.isAccessibilitySize {
      stacked
    } else {
      ViewThatFits(in: .horizontal) {
        beside(showsSymbols: true)
        beside(showsSymbols: false)
        stacked
      }
    }
  }

  private func beside(showsSymbols: Bool) -> some View {
    EqualWidths(spacing: Spacing.s, least: ControlLayout.pageButtonMinWidth, fills: fills) {
      both(showsSymbols: showsSymbols)
    }
  }

  private var stacked: some View {
    VStack(spacing: Spacing.m) {
      both(showsSymbols: true)
    }
  }

  @ViewBuilder private func both(showsSymbols: Bool) -> some View {
    main(showsSymbols)
    if let other {
      Button {
        send(other.event)
      } label: {
        ActionLabel(words: other.title, symbol: showsSymbols ? other.symbol : nil)
      }
      .buttonStyle(.capsule(.secondary, .page, fills: true))
      .accessibilityLabel(other.spoken)
      .transition(.opacity)
    }
  }
}

#if DEBUG
  #Preview("In a phone's width, a sidebar's, and a narrower one, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.xl) {
        ForEach([PreviewStates.phoneWidth, HomeLayout.listColumn, PreviewStates.phoneWidth / 2], id: \.self) { width in
          OpenButtons(other: PreviewStates.lastStudio.other, fills: true) { _ in
          } main: { showsSymbol in
            Button {
            } label: {
              ActionLabel(
                words: PreviewStates.lastStudio.button,
                symbol: showsSymbol ? PreviewStates.lastStudio.buttonSymbol : nil
              )
            }
            .buttonStyle(.capsule(.primary, .page, fills: true))
          }
          .padding(.horizontal)
          .frame(width: width)
        }
      }
      .padding(.vertical)
      .background(Colors.listCard)
    }
  }
#endif
