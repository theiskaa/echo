import SwiftUI

/// What to do on the Mac, in order, one group of numbered rows (``HomeStep``): on the home while this device knows no
/// Mac, and on the page of a Mac that isn't sharing.
struct HomeSteps: View {
  let steps: [AttributedString]

  var body: some View {
    FormGroup(look: .page, rowsLead: .icon) {
      ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
        HomeStep(number: index + 1, text: step)
      }
    }
  }
}

#if DEBUG
  #Preview("Two steps, light and dark") {
    LightAndDark {
      HomeSteps(steps: PreviewStates.homeEmpty.steps)
        .padding()
        .frame(width: PreviewStates.phoneWidth)
        .background(Colors.listGround)
    }
  }
#endif
