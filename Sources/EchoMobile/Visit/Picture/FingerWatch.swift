#if os(iOS)
  import UIKit
  import UIKit.UIGestureRecognizerSubclass

  /// Watches every finger on the stage from its landing to its lift, and never recognizes, so it takes nothing from
  /// the stage's gestures and none of them waits for it. It tells each finger's landing, how far the fingers' middle
  /// moved in the window, and each lift, with the touches' own times, which is what the fingers' count is kept by
  /// (``FingerGestures``): the stage's gestures each see only their own fingers, and none says when one lifts. It
  /// tells where each finger is as well, which the trackpad's lights follow.
  final class FingerWatch: UIGestureRecognizer {
    /// A finger landed, at this time.
    var landed: (Duration) -> Void = { _ in }
    /// The fingers' middle moved this far in the window, by this time.
    var travelled: (CGPoint, Duration) -> Void = { _, _ in }
    /// A finger lifted, or its touch was cancelled, at this time.
    var lifted: (Duration) -> Void = { _ in }
    /// Where each finger down is now in the watched view, by its touch, told as any lands, moves or lifts while
    /// ``placing`` says.
    var placed: ([ObjectIdentifier: CGPoint]) -> Void = { _ in }
    /// Whether where the fingers are is told, as while the trackpad's lights follow them; nothing is worked out for it
    /// otherwise.
    var placing = false

    // The fingers down.
    private var fingers: Set<UITouch> = []

    /// Whether no finger is down.
    var isEmpty: Bool {
      fingers.isEmpty
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
      for touch in touches {
        guard fingers.insert(touch).inserted else {
          continue
        }
        landed(.seconds(touch.timestamp))
      }
      place()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
      guard !fingers.isEmpty else {
        return
      }
      var moved = CGPoint.zero
      for touch in touches where fingers.contains(touch) {
        let here = touch.location(in: nil)
        let before = touch.previousLocation(in: nil)
        moved = CGPoint(x: moved.x + here.x - before.x, y: moved.y + here.y - before.y)
      }
      let count = CGFloat(fingers.count)
      travelled(CGPoint(x: moved.x / count, y: moved.y / count), .seconds(event.timestamp))
      place()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
      lift(touches, at: event.timestamp)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
      lift(touches, at: event.timestamp)
    }

    // The watch was ended from outside with fingers still down, as when it is turned off: they count as lifted, so
    // the count never stands with fingers that no touch will lift.
    override func reset() {
      super.reset()
      let now = ProcessInfo.processInfo.systemUptime
      let down = fingers.count
      fingers.removeAll()
      for _ in 0..<down {
        lifted(.seconds(now))
      }
      place()
    }

    // Fingers lifted; with none left the watch is over, and is made ready for the next.
    private func lift(_ touches: Set<UITouch>, at time: TimeInterval) {
      for touch in touches where fingers.remove(touch) != nil {
        lifted(.seconds(time))
      }
      place()
      if fingers.isEmpty {
        state = .failed
      }
    }

    /// Tells where the fingers down are again, though none moved, as when what their lights show changes.
    func placeAgain() {
      place()
    }

    // Where the fingers down are now, while anyone asks.
    private func place() {
      guard placing else {
        return
      }
      placed(Dictionary(uniqueKeysWithValues: fingers.map { (ObjectIdentifier($0), $0.location(in: view)) }))
    }
  }
#endif
