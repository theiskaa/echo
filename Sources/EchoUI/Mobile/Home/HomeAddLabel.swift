import SwiftUI

/// What the home's round button for adding a Mac shows, floating at the list's foot or in the bar: its symbol alone,
/// named by its words, or the words where it has no symbol.
struct HomeAddLabel: View {
  let add: HomeAction

  var body: some View {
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
        HomeAddLabel(add: add)
          .padding()
      }
    }
  }
#endif
