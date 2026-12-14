import Foundation

/// The Mac's sound for one setup: its encoder made, its capture not yet started.
struct Listening: Sendable {
  /// The bytes the viewer's decoder is told before the first packet.
  let cookie: Data
  /// Starts capturing the sound: whether it started.
  let start: @Sendable () async -> Bool
  /// Stops capturing it, if it started; nothing is handed on after.
  let stop: @Sendable () async -> Void
}
