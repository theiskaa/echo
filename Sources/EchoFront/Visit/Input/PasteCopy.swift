import EchoLink

/// What one ⌘V sends ahead of it, as its clipboard handed it out: the copy; the number it was handed out by, which a
/// transfer that never landed gives back, so that copy alone goes again (``ClipboardSeam/again``); and what lets go of
/// the copies of files kept for it, once its transfer is over.
package struct PasteCopy: Sendable {
  /// What was copied.
  package var copy: ClipboardCopy
  /// The number its clipboard handed it out by.
  package var number: Int
  /// Lets go of what was kept for it: called once, as its transfer is over or it never goes.
  package var done: @Sendable () -> Void

  /// Creates what a ⌘V sends.
  ///
  /// - Parameters:
  ///   - copy: What was copied.
  ///   - number: The number it was handed out by; 0 where nothing goes again.
  ///   - done: Lets go of what was kept for it; nothing unless said.
  package init(_ copy: ClipboardCopy, number: Int = 0, done: @escaping @Sendable () -> Void = {}) {
    self.copy = copy
    self.number = number
    self.done = done
  }
}
