#if os(iOS)
  import UIKit

  /// What the window's SwiftUI holds of the stage: the stage (``StageView``), and beside it the text input the
  /// on-screen keyboard types into, which VoiceOver reaches only as the stage's sibling, as the stage is one element.
  final class StageHolder: UIView {
    /// The stage.
    let stage: StageView

    /// Creates the stage over its pane, with its text input.
    ///
    /// - Parameter pane: Where the visit's picture shows.
    init(pane: StagePane?) {
      stage = StageView(pane: pane)
      super.init(frame: .zero)
      addSubview(stage)
      addSubview(stage.typer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      nil
    }

    /// It takes a touch only where the stage does, so one over the keys row or the keyboard at the room's foot reaches
    /// them.
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
      stage.point(inside: convert(point, to: stage), with: event)
    }

    override func layoutSubviews() {
      super.layoutSubviews()
      stage.frame = bounds
    }
  }
#endif
