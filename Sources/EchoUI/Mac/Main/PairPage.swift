import SwiftUI

/// The card's page for "Pair…", and for no Mac listed yet: two Macs drawn large, what to do on the other one and Look
/// Again, or while Local Network is off what opens System Settings over it; once Macs are found nearby, those in their
/// place, each with Pair, first thing under the title; and last Show Code, for an iPhone or iPad. A page taller than
/// the card, as in the smallest window, scrolls rather than being cut off.
struct PairPage: View {
  let page: PairPageState
  let send: (MainWindowEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // VoiceOver goes to the title of a page asked for, as it goes to a sheet's by itself.
  @AccessibilityFocusState private var titleIsRead: Bool
  // Look Again stands at the end of the heading once Macs are found, and VoiceOver goes there with it.
  @AccessibilityFocusState private var lookIsRead: Bool
  @AccessibilityFocusState private var nearbyLookIsRead: Bool

  var body: some View {
    // One scroll whether or not the page fits, so what stays on it moves as the first Mac is found.
    GeometryReader { room in
      ScrollView {
        content
          .frame(maxWidth: .infinity, minHeight: room.size.height)
      }
      .scrollBounceBehavior(.basedOnSize)
    }
    // With Reduce Motion what stays stands in its new place at once as the first Mac is found, and nothing travels.
    .animation(reduceMotion ? nil : Motion.stateChange, value: page.nearby == nil)
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: page.nearby)
    .onChange(of: page.nearby == nil) { _, none in
      if none, nearbyLookIsRead {
        lookIsRead = true
      } else if !none, lookIsRead {
        nearbyLookIsRead = true
      }
    }
    // Once the window it came with is in front, which it isn't yet as the page appears.
    .task(id: page.isAsked) {
      if page.isAsked {
        titleIsRead = true
      }
    }
  }

  private var content: some View {
    VStack(spacing: page.nearby == nil ? MainLayout.pairPartGap : Spacing.xxl) {
      VStack(spacing: Spacing.xl) {
        if page.nearby == nil {
          devices
            .transition(Motion.cardGives(still: reduceMotion))
        }
        words
        if page.nearby == nil {
          actions
            .transition(Motion.cardGives(still: reduceMotion))
        }
      }
      .multilineTextAlignment(.center)
      if let nearby = page.nearby {
        VStack(spacing: Spacing.m) {
          NearbyMacsView(
            nearby: nearby,
            footnote: page.line,
            look: page.look,
            lookIsRead: $nearbyLookIsRead,
            send: send
          )
          openSettings
        }
        .transition(Motion.cardGives(still: reduceMotion))
      }
      if let code = page.code {
        FormGroup(look: .card, rowsLead: .device) {
          FormRow(symbol: code.symbol, isDevice: true, title: code.title, detail: code.detail) {
            Button(code.show) { send(.showCode) }
              .buttonStyle(.capsule)
              .disabled(!code.isEnabled)
          }
        }
        .geometryGroup()
      }
    }
    .padding(Spacing.xxxl)
    .frame(maxWidth: MainLayout.pairPageWidth)
  }

  private var devices: some View {
    HStack(alignment: .bottom, spacing: Spacing.xxl) {
      Image(systemName: "laptopcomputer")
      Image(systemName: "desktopcomputer")
    }
    .font(.system(size: MainLayout.pairDevice, weight: .thin))
    .foregroundStyle(Colors.secondaryLabel)
    .accessibilityHidden(true)
  }

  // The title, and what to do on the other Mac while none is found.
  private var words: some View {
    VStack(spacing: Spacing.s) {
      Text(page.title)
        .font(Typography.introTitle)
        .accessibilityAddTraits(.isHeader)
        .accessibilityFocused($titleIsRead)
      if page.nearby == nil {
        EvenWords(page.line)
          .font(Typography.body)
          .lineSpacing(Typography.bodyLeading)
          .foregroundStyle(Colors.secondaryLabel)
          .fixedSize(horizontal: false, vertical: true)
          .frame(maxWidth: MainLayout.pairLineWidth)
          .transition(Motion.cardGives(still: reduceMotion))
      }
    }
  }

  private var actions: some View {
    VStack(spacing: Spacing.m) {
      openSettings
      if let look = page.look {
        LookAgainButton(look: look) { send(.main(.lookAgain)) }
          .accessibilityFocused($lookIsRead)
      }
    }
  }

  @ViewBuilder private var openSettings: some View {
    if let open = page.openSettings {
      Button(open) { send(.openLocalNetwork) }
        .buttonStyle(.capsule(page.settingsIsMain ? .primary : .secondary, .page))
    }
  }
}

#if DEBUG
  #Preview("Every state of the page") {
    HStack(spacing: 0) {
      ForEach(PreviewStates.pairPages, id: \.name) { sample in
        PairPage(page: sample.state) { _ in }
      }
    }
    .frame(height: 640)
    .background(Colors.card)
  }

  #Preview("Macs nearby, dark") {
    PairPage(page: PreviewStates.pairPage) { _ in }
      .frame(width: 640, height: 640)
      .background(Colors.card)
      .preferredColorScheme(.dark)
  }
#endif
