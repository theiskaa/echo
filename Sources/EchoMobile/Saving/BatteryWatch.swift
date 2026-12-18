/// Battery monitoring, which the device's signals turn on while they are read (``DeviceSignals/live(battery:)``): on
/// with the first reader and off only once the last has stopped, as a reader that stops lets go of it a turn later, by
/// when a window's next reader or another window's may already read the battery, and a battery not monitored reads as
/// unplugged. Made once for the app's life and handed to every window's signals.
final class BatteryWatch {
  private let turn: (Bool) -> Void
  // How many readers hold it now.
  private var readers = 0

  /// Creates the watch, turning nothing on.
  ///
  /// - Parameter turn: Turns the system's battery monitoring on or off.
  init(turn: @escaping (Bool) -> Void) {
    self.turn = turn
  }

  /// A reader of the device's signals starts: the first turns monitoring on.
  func hold() {
    readers += 1
    if readers == 1 {
      turn(true)
    }
  }

  /// A reader of the device's signals stops: the last turns monitoring off.
  func release() {
    readers -= 1
    if readers == 0 {
      turn(false)
    }
  }
}
