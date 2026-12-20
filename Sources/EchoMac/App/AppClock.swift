import Foundation

/// The time, and waits on it, for the parts of the app that read the one or wait on the other. The tests hand in
/// their own.
struct AppClock {
  /// The time now.
  let now: () -> Date
  /// Waits for a while, or throws once cancelled.
  let pause: (Duration) async throws -> Void

  /// The wall clock.
  static var live: Self {
    Self(now: { .now }, pause: { try await Task.sleep(for: $0) })
  }
}
