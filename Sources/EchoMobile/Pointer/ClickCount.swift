import CoreGraphics

/// Which click in a row a press is, as a Mac counts them, for the shared Mac to see a double or triple click: a press
/// soon after the last and near it, of the same button, counts one more; any other starts again at one. The count goes
/// with the press itself, so nothing waits to see whether another follows.
nonisolated struct ClickCount {
  // macOS's double-click interval with its settings untouched: `HIDClickTime`, 500,000,000 ns, in the I/O Registry.
  static let interval = Duration.milliseconds(500)
  // How far apart, in points, two presses of a row may be: a hand's drift between clicks. Unmeasured, until a
  // double-click on the iPad is seen to select a word and a triple-click a line.
  static let distance: CGFloat = 4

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
  /// - Returns: The count, 1 for a single click.
  mutating func press(_ button: UInt8, at point: CGPoint, time: Duration) -> UInt8 {
    let soon = time - self.time <= Self.interval
    let near = hypot(point.x - self.point.x, point.y - self.point.y) <= Self.distance
    count = button == self.button && soon && near && count < .max ? count + 1 : 1
    self.button = button
    self.point = point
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
}
