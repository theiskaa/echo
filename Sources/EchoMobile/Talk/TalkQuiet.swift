import EchoFront
import EchoUI

/// The Mac's sound as it played when a talk quieted it, so it isn't heard as words, and whether it may play again once
/// the person is done. Pure.
nonisolated struct TalkQuiet: Equatable {
  /// Which visit it played on.
  private let serial: Int
  /// How many times this device's sound output had gone away.
  private let losses: UInt64

  /// The Mac's sound as it is now; nil when nothing plays, nor starts to.
  ///
  /// - Parameters:
  ///   - shown: The visit; nil for none.
  ///   - losses: How many times this device's sound output went away under the app.
  init?(_ shown: VisitShown?, losses: UInt64) {
    guard let shown, shown.chrome.sound?.pressHears == false else {
      return nil
    }
    serial = shown.serial
    self.losses = losses
  }

  /// Whether the sound may play again: on the same visit, still muted, and on an output that never went away, as with
  /// headphones taken out it would play to the room.
  ///
  /// - Parameters:
  ///   - shown: The visit now.
  ///   - losses: How many times the output went away until now.
  /// - Returns: Whether it may.
  func returns(to shown: VisitShown?, losses: UInt64) -> Bool {
    shown?.serial == serial && shown?.chrome.sound?.look == .muted && losses == self.losses
  }
}
