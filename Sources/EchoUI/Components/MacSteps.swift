import SwiftUI

/// What to do on the Mac, in order, one group of numbered rows (``MacStep``): on the home while this device knows no
/// Mac, on the page of a Mac that isn't sharing, and on a visit's page once the Mac must forget this device first.
struct MacSteps: View {
  let steps: [AttributedString]
  /// What they stand on; nil for a list's card.
  var ground: Color?
  /// Whether the rows share all the height they are given, as beside a picture taller than they are.
  var fills = false

  var body: some View {
    FormGroup(look: .page, rowsLead: .icon, ground: ground) {
      ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
        MacStep(number: index + 1, text: step, fills: fills)
      }
    }
  }
}

#if DEBUG
  #Preview("Two steps, light and dark") {
    LightAndDark {
      MacSteps(steps: PreviewStates.homeEmpty.steps)
        .padding()
        .frame(width: PreviewStates.phoneWidth)
        .background(Colors.listGround)
    }
  }
#endif
