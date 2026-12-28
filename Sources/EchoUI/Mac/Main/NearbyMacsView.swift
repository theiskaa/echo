import SwiftUI

/// The Macs found nearby, on the pair page, each with Pair.
struct NearbyMacsView: View {
  let nearby: NearbyMacsState
  let send: (MainWindowEvent) -> Void

  var body: some View {
    FormGroup(title: nearby.heading, look: .card, titleLook: .page, rowsLead: .device) {
      ForEach(nearby.macs) { mac in
        FormRow(
          symbol: mac.symbol,
          isDevice: true,
          title: mac.name,
          detail: mac.detail,
          dot: mac.dot?.color,
          isDimmed: mac.isDimmed
        ) {
          Button(nearby.pair) { send(mac.event) }
            .buttonStyle(.capsule)
            .disabled(!mac.canPair)
            .accessibilityValue(mac.name)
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
        .frame(width: MainLayout.pairPageWidth)
        .background(Colors.card)
    }
  }
#endif
