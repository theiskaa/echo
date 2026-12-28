import SwiftUI

/// What to do on the Mac, in order, one group of numbered rows (``MacStep``): on the home while this device knows no
/// Mac, on the page of a Mac that isn't sharing, and on a visit's page once the Mac must forget this device first.
struct MacSteps: View {
  let steps: [AttributedString]
  /// What the first step's button shares, to open on the Mac; nil for steps with none.
  var link: URL?
  /// What VoiceOver reads for that button.
  var share = ""
  /// What they stand on; nil for a list's card.
  var ground: Color?
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    FormGroup(look: .page, rowsLead: textSize.isAccessibilitySize ? .nothing : .icon, ground: ground) {
      ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
        MacStep(number: index + 1, text: step, link: index == .zero ? link : nil, share: share)
      }
    }
  }
}

#if DEBUG
  #Preview("Three steps, light and dark") {
    LightAndDark {
      MacSteps(steps: PreviewStates.homeEmpty.steps, link: PreviewStates.homeEmpty.link, share: "Share")
        .padding()
        .frame(width: PreviewStates.phoneWidth)
        .background(Colors.listGround)
    }
  }
#endif
