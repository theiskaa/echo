#if os(iOS)
  import EchoUI
  import SwiftUI

  /// The stage (``StageView``) and the text input beside it (``StageHolder``), in the window's SwiftUI, drawn from its
  /// pane, which outlives them. The stage spans the picture card's room, and stands the picture where the card says it
  /// is there (``EnvironmentValues/pictureFrame``), moving it as the card moves. Its control ring follows the mode the
  /// window shows, in the same transaction that moves the card and the bar, so all of them go, and turn back, as one.
  struct StagePicture: UIViewRepresentable {
    /// Where the visit's picture shows.
    weak var pane: StagePane?
    /// Whether the window shows the visit controlling, which the ring round the picture says.
    var controlling = false

    /// Whether the ring shows for the visit's chrome: as Watch · Control shows the choice, so a pause that brings
    /// control back with the picture keeps the ring rather than turning it off and on again.
    ///
    /// - Parameter chrome: The visit's chrome; nil before it has a picture.
    /// - Returns: Whether the ring shows.
    static func rings(_ chrome: ViewerChromeState?) -> Bool {
      chrome?.chosen == .controlling
    }

    func makeUIView(context: Context) -> StageHolder {
      StageHolder(pane: pane)
    }

    func updateUIView(_ view: StageHolder, context: Context) {
      view.stage.marks.reduceMotion = context.environment.accessibilityReduceMotion
      view.stage.holdMark.reduceMotion = context.environment.accessibilityReduceMotion
      let frame = context.environment.pictureFrame
      context.animate {
        view.stage.stand(at: frame)
      }
      // What the pane says, read here, is followed: as it changes, SwiftUI updates the view with the window's layout.
      view.stage.update()
      let animated = context.transaction.animation != nil
      view.stage.ring.show(
        controlling,
        reduceMotion: context.environment.accessibilityReduceMotion,
        in: animated ? { context.animate(changes: $0) } : nil
      )
    }
  }
#endif
