#if os(iOS)
  import SwiftUI

  /// The stage (``StageView``) and the text input beside it (``StageHolder``), in the window's SwiftUI, drawn from its
  /// pane, which outlives them. The stage spans the picture card's room, and stands the picture where the card says it
  /// is there (``EnvironmentValues/pictureFrame``), moving it as the card moves.
  struct StagePicture: UIViewRepresentable {
    /// Where the visit's picture shows.
    weak var pane: StagePane?

    func makeUIView(context: Context) -> StageHolder {
      StageHolder(pane: pane)
    }

    func updateUIView(_ view: StageHolder, context: Context) {
      view.stage.marks.reduceMotion = context.environment.accessibilityReduceMotion
      let frame = context.environment.pictureFrame
      context.animate {
        view.stage.stand(at: frame)
      }
      // What the pane says, read here, is followed: as it changes, SwiftUI updates the view with the window's layout.
      view.stage.update()
    }
  }
#endif
