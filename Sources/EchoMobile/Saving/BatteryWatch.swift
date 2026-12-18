/// Battery monitoring, which the device's signals turn on while they are read (``DeviceSignals/live(battery:)``): on
/// while any reader holds it and off only once the last has stopped, as a reader that stops lets go of it a turn later,
/// by when a window's next reader or another window's may already read the battery, and a battery not monitored reads
/// as unplugged. Made once for the app's life and handed to every window's signals.
final class BatteryWatch {
  private let set: (Bool) -> Void
  // How many readers hold it now.
  private var readers = 0

  /// Creates the watch, turning nothing on.
  ///
  /// - Parameter set: Sets the system's battery monitoring on or off, as each reader starts or stops; setting it to
  ///   what it already is changes nothing.
  init(set: @escaping (Bool) -> Void) {
    self.set = set
  }

  /// A reader of the device's signals starts.
  func hold() {
    readers += 1
    set(readers > 0)
  }

  /// A reader of the device's signals stops.
  func release() {
    readers -= 1
    set(readers > 0)
  }
}
