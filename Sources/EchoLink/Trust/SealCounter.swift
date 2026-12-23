/// The newest serial the list of paired Macs was saved under, kept where no other program can lower it, so an older
/// signed copy of the list, such as the one from before a Mac was forgotten, can't be put back.
public struct SealCounter: Sendable {
  /// The newest serial; zero when none was kept yet, nil when the Keychain can't be read now.
  let read: @Sendable () -> UInt64?
  let write: @Sendable (UInt64) -> Void

  /// The same counter for a reader that must change nothing: it reads the newest serial and keeps none.
  var readOnly: SealCounter {
    SealCounter(read: read, write: { _ in })
  }

  /// Creates a counter from how it is read and written.
  ///
  /// - Parameters:
  ///   - read: The newest serial; zero when none was kept yet, nil when the Keychain can't be read now.
  ///   - write: Keeps a newer serial.
  package init(read: @escaping @Sendable () -> UInt64?, write: @escaping @Sendable (UInt64) -> Void) {
    self.read = read
    self.write = write
  }
}
