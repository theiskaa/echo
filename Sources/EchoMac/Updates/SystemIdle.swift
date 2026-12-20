import CoreGraphics

/// How long since anyone last used this Mac's own keyboard, mouse or trackpad: what macOS counts toward the screen
/// saver. Input a session posts isn't counted, as it isn't the person here.
enum SystemIdle {
  /// The time since the last input from this Mac's own devices.
  static func untouchedFor() -> Duration {
    // Every kind of input event: CoreGraphics's kCGAnyInputEventType, ~0, which Swift doesn't import.
    let anyInput = CGEventType(rawValue: UInt32.max) ?? .null
    return .seconds(CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: anyInput))
  }
}
