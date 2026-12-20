import CoreGraphics

/// Which click in a row a press is, as a Mac counts them, for the shared Mac to see a double or triple click: a press
/// soon after the last and near the row's first, of the same button, counts one more; any other starts again at one,
/// so a row never creeps from one target to the next. How near is
/// the input's own: a pointer's drift is less than a finger's. The count goes with the press itself, so nothing waits
/// to see whether another follows.
nonisolated struct ClickCount {
  // macOS's double-click interval with its settings untouched: `HIDClickTime`, 500,000,000 ns, in the I/O Registry.
  static let interval = Duration.milliseconds(500)
  /// How far apart, in points, two clicks of a trackpad or mouse may be: a hand's drift between clicks. Unmeasured.
  static let pointerReach: CGFloat = 4
  /// How far apart, in points, two taps of a finger may be: a fingertip lands less exactly than a pointer.
  static let fingerReach: CGFloat = 20

  private var button: UInt8?
  private var point = CGPoint.zero
  private var time = Duration.zero
  private var count: UInt8 = 1

  /// A button went down: which click in a row it is.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire.
  ///   - point: Where the pointer is, in points.
  ///   - time: When it went down.
  ///   - reach: How far from the row's first a press of it may be, in points: ``pointerReach`` or ``fingerReach``.
  /// - Returns: The count, 1 for a single click.
  mutating func press(_ button: UInt8, at point: CGPoint, time: Duration, reach: CGFloat) -> UInt8 {
    let soon = time - self.time <= Self.interval
    let near = hypot(point.x - self.point.x, point.y - self.point.y) <= reach
    count = button == self.button && soon && near && count < .max ? count + 1 : 1
    self.button = button
    if count == 1 {
      self.point = point
    }
    self.time = time
    return count
  }

  /// A button came up: it counts as the press it ends, as a Mac's mouse up does.
  ///
  /// - Parameter button: The button's number for the wire.
  /// - Returns: The count of its press.
  func release(_ button: UInt8) -> UInt8 {
    button == self.button ? count : 1
  }

  /// The row starts over: the next press counts one, as a drag a tap armed goes down as a single click.
  mutating func reset() {
    button = nil
    count = 1
  }
}
