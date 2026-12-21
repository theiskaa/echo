#if os(iOS)
  import UIKit
  import UIKit.UIGestureRecognizerSubclass

  /// Watches every finger on the stage from its landing to its lift, and never recognizes, so it takes nothing from
  /// the stage's gestures and none of them waits for it. It tells each finger's landing, how far the fingers' middle
  /// moved in the window, and each lift, with the touches' own times, which is what the fingers' count is kept by
  /// (``FingerGestures``): the stage's gestures each see only their own fingers, and none says when one lifts. It
  /// tells each finger's own places with their own times, every coalesced one, and where it lifted, which Trackpad
  /// mode's stroke on the pad is decided by (``OneFinger``), where two fingers alone are, their middle and the spread
  /// between them, which their pinch or scroll is decided by (``TwoFingerPan``), and where each finger is, which the
  /// trackpad's lights follow.
  final class FingerWatch: UIGestureRecognizer {
    /// A finger landed, at this time.
    var landed: (Duration) -> Void = { _ in }
    /// The fingers' middle moved this far in the window, by this time.
    var travelled: (CGPoint, Duration) -> Void = { _, _ in }
    /// A finger lifted, or its touch was cancelled, at this time.
    var lifted: (Duration) -> Void = { _ in }
    /// A finger moved: its touch, and each of its places since the last in the watched view, at their own times.
    var sampled: (ObjectIdentifier, [FingerSample]) -> Void = { _, _ in }
    /// A finger lifted, or its touch was cancelled: its touch, where and when, and whether it was cancelled. Told
    /// before its lift is counted.
    var ended: (ObjectIdentifier, FingerSample, Bool) -> Void = { _, _, _ in }
    /// Two fingers alone are down: their middle in the watched view, the distance between them, and the time, told as
    /// the second lands and as they move.
    var paired: (CGPoint, CGFloat, Duration) -> Void = { _, _, _ in }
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
      pair(at: event.timestamp)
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
        let coalesced = event.coalescedTouches(for: touch) ?? [touch]
        sampled(ObjectIdentifier(touch), coalesced.map(sample))
      }
      let count = CGFloat(fingers.count)
      travelled(CGPoint(x: moved.x / count, y: moved.y / count), .seconds(event.timestamp))
      pair(at: event.timestamp)
      place()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
      lift(touches, at: event.timestamp, cancelled: false)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
      lift(touches, at: event.timestamp, cancelled: true)
    }

    // The watch was ended from outside with fingers still down, as when it is turned off: they count as lifted, so
    // the count never stands with fingers that no touch will lift.
    override func reset() {
      super.reset()
      let now = ProcessInfo.processInfo.systemUptime
      let down = fingers
      fingers.removeAll()
      for touch in down {
        ended(ObjectIdentifier(touch), FingerSample(point: touch.location(in: view), time: .seconds(now)), true)
        lifted(.seconds(now))
      }
      place()
    }

    /// Fingers whose touch ended without the watch hearing it, as when the stage left the window with fingers down,
    /// count as lifted now, cancelled, so the count never stands with fingers that no touch will lift: one marked
    /// ended, or one no longer among the touches on the screen, whatever its phase says. Asked as a finger lands,
    /// before the watch takes it, and as each touch event comes.
    ///
    /// - Parameter down: The touches on the screen now, as an event has them; nil where none is at hand.
    /// - Returns: How many there were.
    @discardableResult
    func dropLifted(down: Set<UITouch>? = nil) -> Int {
      let gone = fingers.filter { finger in
        finger.phase == .ended || finger.phase == .cancelled || down.map { !$0.contains(finger) } == true
      }
      guard !gone.isEmpty else {
        return 0
      }
      lift(gone, at: ProcessInfo.processInfo.systemUptime, cancelled: true, over: false)
      return gone.count
    }

    // Fingers lifted; with none left the watch is over, and is made ready for the next, unless the lift is found as
    // another finger lands, which the watch is to take.
    private func lift(_ touches: Set<UITouch>, at time: TimeInterval, cancelled: Bool, over: Bool = true) {
      for touch in touches where fingers.remove(touch) != nil {
        ended(ObjectIdentifier(touch), FingerSample(point: touch.location(in: view), time: .seconds(time)), cancelled)
        lifted(.seconds(time))
      }
      place()
      if over, fingers.isEmpty {
        state = .failed
      }
    }

    // One place of a finger, in the watched view, at its own time.
    private func sample(_ touch: UITouch) -> FingerSample {
      FingerSample(point: touch.location(in: view), time: .seconds(touch.timestamp))
    }

    // Where two fingers alone are, if they are.
    private func pair(at time: TimeInterval) {
      guard fingers.count == 2 else {
        return
      }
      let points = fingers.map { $0.location(in: view) }
      let middle = CGPoint(x: (points[0].x + points[1].x) / 2, y: (points[0].y + points[1].y) / 2)
      paired(middle, hypot(points[0].x - points[1].x, points[0].y - points[1].y), .seconds(time))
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
