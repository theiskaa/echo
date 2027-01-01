import SwiftUI

/// A small button at the end of a row of the introduction: quiet, the accent's words on a grey capsule, while the one
/// thing to do is the page's main button; else that button itself, on the accent and pressed by Return.
struct RowButton: View {
  let title: String
  /// Whether it is the page's main button.
  var isMain = false
  let press: () -> Void

  var body: some View {
    Button(action: press) {
      Text(title)
        .font(Typography.headline)
        .foregroundStyle(isMain ? Colors.onAccent : Colors.accentInk)
    }
    .buttonStyle(.capsule(isMain ? .primary : .quiet, .large))
    .keyboardShortcut(isMain ? .defaultAction : nil)
    .fixedSize()
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      HStack {
        RowButton(title: PreviewStates.introductionDevices.pair, isMain: true) {}
        RowButton(title: PreviewStates.introductionDevices.pair) {}
      }
      .padding()
      .background(Colors.introductionCard)
      .background(Colors.page)
    }
  }
#endif
