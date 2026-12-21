import SwiftUI

/// The Macs found nearby, each with Pair, or what stands in their place.
struct NearbyMacsView: View {
  let nearby: NearbyMacsState
  let send: (MainWindowEvent) -> Void

  var body: some View {
    if let note = nearby.note {
      NearbyNote(note: note, send: send)
    } else {
      FormGroup(title: nearby.heading, look: .card) {
        ForEach(nearby.macs) { mac in
          FormRow(symbol: mac.symbol, isDevice: true, title: mac.name, detail: mac.detail, dot: mac.dot?.color) {
            Button(nearby.pair) { send(mac.event) }
              .buttonStyle(.capsule(.quiet, .small))
              .disabled(!mac.canPair)
          }
          .opacity(mac.isDimmed ? MainLayout.dimmed : 1)
        }
      }
    }
  }
}

#if DEBUG
  #Preview("Two Macs nearby, light and dark") {
    LightAndDark(alignment: .top) {
      NearbyMacsView(nearby: PreviewStates.nearbyMacs) { _ in }
        .padding(Spacing.xxl)
        .frame(width: MainLayout.pageWidth)
        .background(Colors.card)
    }
  }
#endif
