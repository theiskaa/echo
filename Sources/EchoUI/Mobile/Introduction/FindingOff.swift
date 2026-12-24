import SwiftUI

/// Why the page that finds a Mac can't look, on iOS: a card that says Local Network is off for Echo, with Open Settings
/// under its words, the one blue button, as it is the next thing to do.
struct FindingOff: View {
  let off: FindingOffState
  let press: (MainEvent) -> Void

  var body: some View {
    IntroductionList {
      VStack(spacing: 0) {
        IntroductionRow(symbol: off.symbol, title: off.title, detail: off.detail)
        Button(off.openSettings) { press(.introduction(.openSystemSettings)) }
          .buttonStyle(.capsule(.primary, .large, fills: true))
          .padding(IntroductionLayout.offButton)
      }
    }
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      FindingOff(off: PreviewStates.introductionOff) { _ in }
        .frame(width: PreviewStates.phoneWidth)
        .padding()
        .background(Colors.page)
    }
  }
#endif
