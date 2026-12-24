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
    /// A finger is landing, told before it is counted.
    var landing: (UITouch) -> Void = { _ in }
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
    /// iOS lost a finger: it is gone from the screen with no word of its lift, its phase still down. Told before it
    /// counts as lifted.
    var lost: () -> Void = {}
    /// The fingers were taken while still on the screen, as iOS's swipe back takes them. Told before they count as
    /// lifted.
    var taken: () -> Void = {}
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
      keepOnly(touchesOf: event)
      for touch in touches where !fingers.contains(touch) {
        landing(touch)
        fingers.insert(touch)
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
      end(with: event)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
      lift(touches, at: event.timestamp, cancelled: true)
      end(with: event)
    }

    // The watch was ended from outside with fingers still down, as when iOS's swipe back begins: they count as lifted,
    // so the count never stands with fingers that no touch will lift.
    override func reset() {
      super.reset()
      if !fingers.isEmpty {
        taken()
      }
      lift(fingers, at: ProcessInfo.processInfo.systemUptime, cancelled: true)
    }

    // Only fingers among the event's touches stay counted, as one lands or lifts: one that lifts in the same event
    // lifts now, and one not among them is lost and counts as cancelled. Never asked before the event reaches the
    // gestures: as UIKit asks which take a finger that lands, its event can still lack others that are down.
    private func keepOnly(touchesOf event: UIEvent) {
      guard let touches = event.allTouches else {
        return
      }
      for finger in fingers.intersection(touches) where [.ended, .cancelled].contains(finger.phase) {
        lift([finger], at: finger.timestamp, cancelled: finger.phase == .cancelled)
      }
      let gone = fingers.subtracting(touches)
      guard !gone.isEmpty else {
        return
      }
      Log.stage.notice("Fingers gone from the screen, their lift unseen: \(gone.count, privacy: .public)")
      lost()
      lift(gone, at: ProcessInfo.processInfo.systemUptime, cancelled: true)
    }

    // After a lift: any finger lost meanwhile goes too, and with none left the watch is over, ready for the next.
    private func end(with event: UIEvent) {
      keepOnly(touchesOf: event)
      if fingers.isEmpty {
        state = .failed
      }
    }

    // Fingers lifted, each told.
    private func lift(_ touches: Set<UITouch>, at time: TimeInterval, cancelled: Bool) {
      for touch in touches where fingers.remove(touch) != nil {
        ended(ObjectIdentifier(touch), FingerSample(point: touch.location(in: view), time: .seconds(time)), cancelled)
        lifted(.seconds(time))
      }
      place()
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
