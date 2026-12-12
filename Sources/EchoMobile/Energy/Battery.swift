import Foundation

/// The device's battery as the system reads it, apart from UIKit, so what it says is tested without a device: whether
/// the device is on power, and its line in the log.
nonisolated struct Battery: Equatable {
  /// What a battery is doing.
  enum State {
    /// On no charger.
    case unplugged
    /// On a charger, not yet full.
    case charging
    /// On a charger, full.
    case full
    /// The system doesn't say, as while the battery isn't monitored.
    case unknown
  }

  /// What it is doing.
  let state: State
  /// How full it is, from 0 to 1; below zero while the system doesn't say.
  let level: Float

  /// Whether the device is on power: charging, or full on its charger. A battery whose state isn't known counts as
  /// unplugged.
  var onPower: Bool {
    state == .charging || state == .full
  }

  /// Its level and state, as the log says them; the state alone while the level isn't known.
  var line: String {
    let state =
      switch state {
      case .unplugged: "unplugged"
      case .charging: "charging"
      case .full: "full"
      case .unknown: "state unknown"
      }
    guard level >= 0 else {
      return state
    }
    return "\(Double(level).formatted(.percent.precision(.fractionLength(0)))), \(state)"
  }
}
