import Foundation

/// The Mac's sound for one setup: its encoder made, its capture not yet started.
struct Listening: Sendable {
  /// The bytes the viewer's decoder is told before the first packet.
  let cookie: Data
  /// Starts capturing the sound, if the ask still stands once the capture is made: whether it started.
  let start: @Sendable (_ stands: @escaping @Sendable () -> Bool) async -> Bool
  /// Stops capturing it, if it started; nothing is handed on after.
  let stop: @Sendable () async -> Void
}
