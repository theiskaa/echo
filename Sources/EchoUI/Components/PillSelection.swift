import SwiftUI

/// The selection a sidebar row stands on: a raised white capsule with a fine rim in light, a faint fill in dark; or the
/// same in another shape, under a chosen icon. More contrast rings it.
struct PillSelection<Outline: InsettableShape>: View {
  var outline: Outline

  var body: some View {
    outline
      .fill(Colors.selection)
      .overlay {
        outline
          .strokeBorder(Colors.selectionStroke, lineWidth: ControlLayout.hairline)
      }
      .chosenEdge(true, outline: outline)
      .elevation(.selection)
  }
}

extension PillSelection where Outline == Capsule {
  /// A sidebar row's, on a capsule.
  init() {
    self.init(outline: Capsule())
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      PillSelection()
        .frame(width: PreviewStates.rowWidth, height: MainLayout.rowHeight)
        .sampleOver(Colors.groundRecessed)
    }
  }
#endif
