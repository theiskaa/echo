import SwiftUI

/// The button that floats at the foot of the home's list at its trailing side. With a Mac it is a round button of the
/// system's plain glass with scanning's symbol in ink, so the home's one blue button stays the first thing to see; on
/// the home with no Mac, where it is the one thing to do, it grows into a capsule of the system's prominent glass that
/// says what it does, "Scan Code" or "Add a Mac". VoiceOver reads it by its words, and a long press shows it larger. It
/// grows with the person's text size as far as the bar's lockup does.
struct HomeAddButton: View {
  let add: HomeAction
  /// Whether it shows its words, blue, as the one thing to do.
  let labelled: Bool
  let send: (MobileEvent) -> Void
  @ScaledMetric(relativeTo: .title) private var side = HomeLayout.addButton

  var body: some View {
    if labelled {
      Button {
        send(add.event)
      } label: {
        words
          .font(Typography.homeAddWords)
          .padding(.horizontal, HomeLayout.addWordsInset)
          .frame(minWidth: side, minHeight: side)
          .contentShape(.capsule)
      }
      .buttonStyle(.glassProminent)
      .buttonBorderShape(.capsule)
      .accessibilityShowsLargeContentViewer()
    } else {
      Button {
        send(add.event)
      } label: {
        symbol
          .font(Typography.homeAdd)
          // The colour itself, as a button's label draws the primary style in its tint.
          .foregroundStyle(Color.primary)
          .frame(width: side, height: side)
          .contentShape(.circle)
      }
      .buttonStyle(.glass)
      .buttonBorderShape(.circle)
      .accessibilityShowsLargeContentViewer()
    }
  }

  // The symbol before the words where it has one.
  @ViewBuilder private var words: some View {
    if let symbol = add.symbol {
      Label(add.title, systemImage: symbol)
    } else {
      Text(add.title)
    }
  }

  // The symbol alone, named by the words; the words where the button has no symbol.
  @ViewBuilder private var symbol: some View {
    if let symbol = add.symbol {
      Label(add.title, systemImage: symbol)
        .labelStyle(.iconOnly)
    } else {
      Text(add.title)
    }
  }
}

#if DEBUG
  #Preview("With a Mac and with none, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        if let add = PreviewStates.homeOpen.add {
          HomeAddButton(add: add, labelled: false) { _ in }
        }
        HomeAddButton(add: PreviewStates.homeScanCode, labelled: true) { _ in }
      }
      .padding()
    }
  }
#endif
