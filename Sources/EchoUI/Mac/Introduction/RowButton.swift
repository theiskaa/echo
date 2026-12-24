import SwiftUI

/// A small quiet button at the end of a row of the introduction: the accent's words on a grey capsule, as the one thing
/// to do is the page's main button.
struct RowButton: View {
  let title: String
  let press: () -> Void

  var body: some View {
    Button(action: press) {
      Text(title)
        .font(Typography.headline)
        .foregroundStyle(Colors.introductionLink)
    }
    .buttonStyle(.capsule(.quiet, .large))
    .fixedSize()
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      RowButton(title: PreviewStates.introductionDevices.pair) {}
        .padding()
        .background(Colors.introductionCard)
        .background(Colors.page)
    }
  }
#endif
