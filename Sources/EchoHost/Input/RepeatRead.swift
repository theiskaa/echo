import AppKit
import EchoWire

/// How this Mac repeats a held key, as the person set it in System Settings › Keyboard: read through AppKit, which
/// gives the values in effect whether or not they were ever changed, as the preferences hold them only once they are.
enum RepeatRead {
  // A delay or an interval past a minute is the Key Repeat slider's Off, which macOS keeps as a delay far longer than
  // any step a person can pick (each under 2 s). Untouched, AppKit gave 0.5 s and 0.0833 s on macOS 27; what Off
  // reads as is still to be read on a Mac with it set, so any reading that is no time at all is taken as off too.
  private static let off = TimeInterval(KeyRepeatPace.longest) / 1_000_000

  /// This Mac's pace now.
  ///
  /// - Returns: The pace.
  @MainActor
  static func now() -> KeyRepeatPace {
    pace(delay: NSEvent.keyRepeatDelay, interval: NSEvent.keyRepeatInterval)
  }

  /// The pace for a delay and an interval as AppKit gives them: off for one longer than a minute, and for any reading
  /// that is no time at all, none, zero or less, so a setting read wrong never becomes the fastest pace; each held
  /// within what the wire carries otherwise.
  ///
  /// - Parameters:
  ///   - delay: Seconds before the first repeat.
  ///   - interval: Seconds between repeats after it.
  /// - Returns: The pace.
  static func pace(delay: TimeInterval, interval: TimeInterval) -> KeyRepeatPace {
    guard delay.isFinite, interval.isFinite, delay > 0, interval > 0, delay <= off, interval <= off else {
      return .off
    }
    return KeyRepeatPace(delayMicroseconds: microseconds(delay), intervalMicroseconds: microseconds(interval)) ?? .off
  }

  private static func microseconds(_ seconds: TimeInterval) -> UInt32 {
    let scaled = seconds * 1_000_000
    let rounded = scaled.rounded()
    return UInt32(min(max(rounded, Double(KeyRepeatPace.shortest)), Double(KeyRepeatPace.longest)))
  }
}
