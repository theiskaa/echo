import SwiftUI

/// The button that floats at the foot of the home's list at its trailing side, once this device knows a Mac: a round
/// button of the system's plain glass with scanning's symbol in ink, so the home's one blue button stays the first
/// thing to see. VoiceOver reads it by its words, and a long press shows it larger. It grows with the person's text
/// size as far as the bar's lockup does. With no Mac ``HomeFirstActions`` stands at the foot instead.
struct HomeAddButton: View {
  let add: HomeAction
  let send: (MobileEvent) -> Void
  @ScaledMetric(relativeTo: .title) private var side = HomeLayout.addButton

  var body: some View {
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
  #Preview("Light and dark") {
    LightAndDark {
      if let add = PreviewStates.homeOpen.add {
        HomeAddButton(add: add) { _ in }
          .padding()
      }
    }
  }
#endif
