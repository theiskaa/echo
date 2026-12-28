#if os(iOS)
  import UIKit

  /// A touch event with the fingers a test says are on the screen.
  final class StubTouchEvent: UIEvent {
    private let touches: Set<UITouch>

    /// Creates the event.
    ///
    /// - Parameter touches: The fingers on the screen, those that lift with it too.
    init(_ touches: Set<UITouch>) {
      self.touches = touches
      super.init()
    }

    override var allTouches: Set<UITouch>? {
      touches
    }

    override func touches(for gesture: UIGestureRecognizer) -> Set<UITouch>? {
      touches
    }
  }
#endif
