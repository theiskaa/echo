import SwiftUI

/// The card's page for "Pair…", and for no Mac listed yet: two Macs drawn large, what to do on the other one and Look
/// Again, or while Local Network is off what opens System Settings over it; under them the Macs found nearby, each with
/// Pair; and last Show Code, for an iPhone or iPad. A page taller than the card, as in the smallest window, scrolls
/// rather than being cut off.
struct PairPage: View {
  let page: PairPageState
  let send: (MainWindowEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // VoiceOver goes to the title of a page asked for, as it goes to a sheet's by itself.
  @AccessibilityFocusState private var titleIsRead: Bool

  var body: some View {
    ViewThatFits(in: .vertical) {
      content
      ScrollView {
        content
      }
    }
    // Macs come in under Look Again as they are found, and it gives way to Pair, in one soft step.
    .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: page.nearby)
    // Once the window it came with is in front, which it isn't yet as the page appears.
    .task(id: page.isAsked) {
      if page.isAsked {
        titleIsRead = true
      }
    }
  }

  private var content: some View {
    VStack(spacing: MainLayout.pairPartGap) {
      add
      if let nearby = page.nearby {
        NearbyMacsView(nearby: nearby, send: send)
          .transition(.opacity)
      }
      if let code = page.code {
        FormGroup(look: .card, rowsLead: .device) {
          FormRow(symbol: code.symbol, isDevice: true, title: code.title, detail: code.detail) {
            Button(code.show) { send(.showCode) }
              .buttonStyle(.capsule)
              .disabled(!code.isEnabled)
          }
        }
      }
    }
    .padding(Spacing.xxxl)
    .frame(maxWidth: MainLayout.pairPageWidth)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }

  private var add: some View {
    VStack(spacing: Spacing.xl) {
      HStack(alignment: .bottom, spacing: Spacing.xxl) {
        Image(systemName: "laptopcomputer")
        Image(systemName: "desktopcomputer")
      }
      .font(.system(size: MainLayout.pairDevice, weight: .thin))
      .foregroundStyle(Colors.secondaryLabel)
      .accessibilityHidden(true)
      VStack(spacing: Spacing.s) {
        Text(page.title)
          .font(Typography.introTitle)
          .accessibilityAddTraits(.isHeader)
          .accessibilityFocused($titleIsRead)
        EvenWords(page.line)
          .font(Typography.body)
          .lineSpacing(Typography.bodyLeading)
          .foregroundStyle(Colors.secondaryLabel)
          .fixedSize(horizontal: false, vertical: true)
          .frame(maxWidth: MainLayout.pairLineWidth)
      }
      VStack(spacing: Spacing.m) {
        if let openSettings = page.openSettings {
          Button(openSettings) { send(.openLocalNetwork) }
            .buttonStyle(.capsule(.primary, .page))
        }
        if let look = page.look {
          LookAgainButton(look: look) { send(.main(.lookAgain)) }
        }
      }
    }
    .multilineTextAlignment(.center)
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
