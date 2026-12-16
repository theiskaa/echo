import Synchronization

/// Counts, for the app's life, each time this Mac's default output goes away under it: the device that was the default
/// is gone, as headphones taken out are, whether a speaker plays or not. A move to another output while the one before
/// is still there isn't counted, as a speaker playing goes on to it.
final class OutputLosses: Sendable {
  private let current: @Sendable () -> UInt32?
  private let alive: @Sendable (UInt32) -> Bool
  // The default output as last seen, nil once it went; and how many times one went.
  private let state: Mutex<(device: UInt32?, count: UInt64)>

  /// Starts counting from the default output there is now.
  ///
  /// - Parameters:
  ///   - current: The default output's device now; nil when there is none or it can't be read.
  ///   - alive: Whether a device is still there.
  init(current: @escaping @Sendable () -> UInt32?, alive: @escaping @Sendable (UInt32) -> Bool) {
    self.current = current
    self.alive = alive
    state = Mutex((current(), 0))
  }

  /// How many times the default output went away.
  var count: UInt64 {
    state.withLock { $0.count }
  }

  /// The default output, or the devices there are, changed: the one that was the default being gone counts once.
  /// Told one at a time.
  func changed() {
    let was = state.withLock { $0.device }
    let now = current()
    let gone = was.map { !alive($0) } ?? false
    state.withLock { state in
      if gone {
        state.count &+= 1
      }
      // Gone but still read as the default, as before the default moves on: not counted again when it does.
      state.device = gone && now == was ? nil : now
    }
  }
}
