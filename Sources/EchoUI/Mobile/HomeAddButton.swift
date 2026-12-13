import SwiftUI

/// Add a Mac, floating at the foot of the home's list at its trailing side: a round button of the system's prominent
/// glass, its symbol alone, which VoiceOver reads by its words and a long press shows larger. It grows with the
/// person's text size as far as the bar's lockup does.
struct HomeAddButton: View {
  let add: HomeAction
  let send: (MobileEvent) -> Void
  @ScaledMetric(relativeTo: .title) private var side = HomeLayout.addButton

  var body: some View {
    Button {
      send(add.event)
    } label: {
      label
        .font(Typography.homeAdd)
        .frame(width: side, height: side)
        .contentShape(.circle)
    }
    .buttonStyle(.glassProminent)
    .buttonBorderShape(.circle)
    .accessibilityShowsLargeContentViewer()
  }

  // The symbol alone, named by the words; the words where the button has no symbol.
  @ViewBuilder private var label: some View {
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
