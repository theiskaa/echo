import Foundation
import GameController

/// Whether a hardware keyboard is attached, followed as GameController tells of keyboards coming and going. It says
/// whether one is as it starts listening, having begun to listen first, so a keyboard found meanwhile isn't missed.
/// One attached says so. One going is read again, as another may stay.
///
/// Glue, not a value: it listens on a notification center and keeps two tasks while its stream is read. The center
/// and the reading of the keyboard are given to it, so its order is tested on a center no system posts to.
enum KeyboardWatch {
  /// Starts following the keyboards, for as long as the stream is read.
  ///
  /// - Parameters:
  ///   - center: Where GameController posts keyboards coming and going.
  ///   - attached: Whether a hardware keyboard is attached now.
  /// - Returns: Whether one is attached as the listening starts, and again each time one is attached or goes.
  static func changes(
    in center: NotificationCenter,
    attached: @escaping @MainActor @Sendable () -> Bool
  ) -> AsyncStream<Bool> {
    AsyncStream { continuation in
      // Unstructured: follows keyboards being attached for as long as the stream is read, first reading whether
      // one is, so a keyboard found before it listens isn't missed.
      let coming = Task { @MainActor in
        let connected = center.notifications(named: .GCKeyboardDidConnect)
        continuation.yield(attached())
        for await _ in connected {
          continuation.yield(true)
        }
      }
      // Unstructured: follows keyboards going for as long as the stream is read.
      let going = Task { @MainActor in
        for await _ in center.notifications(named: .GCKeyboardDidDisconnect) {
          continuation.yield(attached())
        }
      }
      continuation.onTermination = { _ in
        coming.cancel()
        going.cancel()
      }
    }
  }
}
