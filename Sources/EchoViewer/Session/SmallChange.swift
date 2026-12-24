/// A frame so small that it is a still screen's own small change, as a caret's blink, a clock's tick or a spinner's
/// turn, rather than the screen changing: it is drawn as any frame, but it doesn't count as the picture moving, so a
/// text field focused on the shared Mac, or a program that works on there, doesn't keep this device's screen lit for
/// good.
enum SmallChange {
  // A frame under this many bytes is a small change. A spinner's frame, in a picture of 0.95 megapixels, is 1.1 KB at
  // the median and 2.5 KB at most. In three visits from an iPhone, 508 s, 345 s held only frames under 3 KB, about 30 a
  // second. A caret's blink is a few hundred bytes. One typed letter, about 2.5 KB at QP 36, is under it too: whoever
  // types here touches this device.
  private static let below = 3_000

  /// Whether a frame of this size keeps the screen lit, as the picture changing does.
  ///
  /// - Parameter bytes: The frame's size.
  /// - Returns: Whether it is more than a small change.
  static func keepsScreenLit(bytes: Int) -> Bool {
    bytes >= below
  }
}
