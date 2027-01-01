import SwiftUI

/// The Macs found nearby, on the pair page, each with Pair, blue on the first that can be paired with now; Look Again
/// small at the end of their heading, and under them what to do for one that isn't among them.
struct NearbyMacsView: View {
  let nearby: NearbyMacsState
  let footnote: String
  let look: LookAgainState?
  /// Where VoiceOver stands on Look Again.
  let lookIsRead: AccessibilityFocusState<Bool>.Binding
  let send: (MainWindowEvent) -> Void

  var body: some View {
    FormGroup(
      title: nearby.heading,
      footnote: footnote,
      look: .card,
      titleLook: .page,
      action: look.map { look in
        FormAction(title: look.title, isEnabled: !look.isLooking, isRead: lookIsRead) { send(.main(.lookAgain)) }
      },
      rowsLead: .device
    ) {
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
            .buttonStyle(.capsule(mac.id == nearby.main ? .primary : .secondary, .small))
            .disabled(!mac.canPair)
            .accessibilityValue(mac.name)
        }
      }
    }
  }
}

#if DEBUG
  #Preview("Two Macs nearby, light and dark") {
    @Previewable @AccessibilityFocusState var lookIsRead: Bool
    let page = PreviewStates.pairPage
    LightAndDark(alignment: .top) {
      NearbyMacsView(
        nearby: PreviewStates.nearbyMacs,
        footnote: page.line,
        look: page.look,
        lookIsRead: $lookIsRead
      ) { _ in }
      .padding(Spacing.xxl)
      .frame(width: MainLayout.pairPageWidth)
      .background(Colors.card)
    }
  }
#endif
