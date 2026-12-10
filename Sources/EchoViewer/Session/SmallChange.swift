/// A frame so small that it is a still screen's own small change, as a caret's blink or a clock's tick, rather than
/// the screen changing: it is drawn as any frame, but it doesn't count as the picture moving, so a text field focused
/// on the shared Mac doesn't keep this device's screen lit for good.
enum SmallChange {
  // A frame under this many bytes is a small change. A starting value, not yet measured on a device: above a caret's
  // blink, which the shared Mac sends in a few hundred bytes, and below a typed letter, about 2.5 KB at QP 36.
  private static let below = 1_000

  /// Whether a frame of this size keeps the screen lit, as the picture changing does.
  ///
  /// - Parameter bytes: The frame's size.
  /// - Returns: Whether it is more than a small change.
  static func keepsScreenLit(bytes: Int) -> Bool {
    bytes >= below
  }
}
