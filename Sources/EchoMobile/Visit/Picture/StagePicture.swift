#if os(iOS)
  import SwiftUI

  /// The stage (``StageView``), in the window's SwiftUI, drawn from its pane, which outlives it.
  struct StagePicture: UIViewRepresentable {
    /// Where the visit's picture shows.
    weak var pane: StagePane?

    func makeUIView(context: Context) -> StageView {
      StageView(pane: pane)
    }

    func updateUIView(_ view: StageView, context: Context) {
      view.marks.reduceMotion = context.environment.accessibilityReduceMotion
      // What the pane says, read here, is followed: as it changes, SwiftUI updates the view with the window's layout.
      view.update()
    }
  }
#endif
