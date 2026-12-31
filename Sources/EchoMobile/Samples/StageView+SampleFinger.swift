#if DEBUG && os(iOS)
  import EchoUI
  import UIKit

  extension StageView {
    /// The live stages in the app's windows now, for a sample that marks them.
    static func shown() -> [StageView] {
      UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .flatMap(\.windows)
        .flatMap { stages(in: $0) }
    }

    /// A finger rests in the middle of the pad, for a sample launched with `-finger`: its mark shows as a real one's
    /// does, in the accent where it drags.
    ///
    /// - Parameter dragging: Whether it drags.
    func restFinger(dragging: Bool) {
      guard let pad else {
        return
      }
      let middle = CGPoint(x: pad.midX, y: pad.midY)
      marks.pad.light([ObjectIdentifier(self): middle], on: pad, dragging: dragging)
    }

    /// The drawn pointer goes under the glass's top left corner, for a sample launched with `-finger corner`.
    func pointInCorner() {
      let inside = TouchLayout.cursor / 2
      let at = convert(CGPoint(x: inside, y: inside), to: canvas)
      pane?.input.pointerGlided(to: at, in: canvas.bounds.size)
      marks.showPointer(at: at)
    }

    // The stages in a view and every view under it.
    private static func stages(in view: UIView) -> [StageView] {
      let under = view.subviews
        .flatMap { stages(in: $0) }
      guard let stage = view as? StageView else {
        return under
      }
      return [stage] + under
    }
  }
#endif
