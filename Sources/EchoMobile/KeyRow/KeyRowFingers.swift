#if os(iOS)
  import EchoUI
  import UIKit
  import UIKit.UIGestureRecognizerSubclass

  /// The watch of every finger on the window that lands on a key of the keys row (``KeyRowPressFeed``): it tells the
  /// feed each finger's landing, moves and lift as they come, and recognizes nothing, so it runs beside every gesture
  /// and holds no touch back. Only iOS's swipe back takes its fingers, whose keys come up as cancelled. Only a finger
  /// on the window's own page counts, never one on a sheet over the row.
  final class KeyRowFingers: UIGestureRecognizer {
    private let feed: KeyRowPressFeed
    // The fingers down on a key.
    private var fingers: Set<UITouch> = []

    init(feed: KeyRowPressFeed) {
      self.feed = feed
      super.init(target: nil, action: nil)
      cancelsTouchesInView = false
      delaysTouchesBegan = false
      delaysTouchesEnded = false
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
      // On the window itself, which has no window of its own.
      let window = (view as? UIWindow) ?? view?.window
      let page = window?.rootViewController?.view
      for touch in touches {
        let point = touch.location(in: nil)
        // iOS names no view for a second finger on one that takes a finger at a time, as the page the keys are drawn on
        // does, so it is looked up.
        let hit = touch.view ?? window?.hitTest(point, with: nil)
        guard let page, hit?.isDescendant(of: page) == true, feed.takes(point) else {
          continue
        }
        fingers.insert(touch)
        feed.land(ObjectIdentifier(touch), at: point)
      }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
      for touch in touches where fingers.contains(touch) {
        feed.move(ObjectIdentifier(touch), to: touch.location(in: nil))
      }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
      for touch in touches where fingers.remove(touch) != nil {
        feed.lift(ObjectIdentifier(touch))
      }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
      for touch in touches where fingers.remove(touch) != nil {
        feed.take(ObjectIdentifier(touch))
      }
    }

    // Ended from outside with fingers still down, as iOS's swipe back begins.
    override func reset() {
      super.reset()
      for touch in fingers {
        feed.take(ObjectIdentifier(touch))
      }
      fingers = []
    }

    override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool {
      false
    }

    override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool {
      preventingGestureRecognizer.swipesBack
    }
  }
#endif
