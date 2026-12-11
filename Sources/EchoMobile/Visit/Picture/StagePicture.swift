#if os(iOS)
  import SwiftUI

  /// The stage (``StageView``) and the text input beside it (``StageHolder``), in the window's SwiftUI, drawn from its
  /// pane, which outlives them.
  struct StagePicture: UIViewRepresentable {
    /// Where the visit's picture shows.
    weak var pane: StagePane?

    func makeUIView(context: Context) -> StageHolder {
      StageHolder(pane: pane)
    }

    func updateUIView(_ view: StageHolder, context: Context) {
      view.stage.marks.reduceMotion = context.environment.accessibilityReduceMotion
      // What the pane says, read here, is followed: as it changes, SwiftUI updates the view with the window's layout.
      view.stage.update()
    }
  }
#endif
