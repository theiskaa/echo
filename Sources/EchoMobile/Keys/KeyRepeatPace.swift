/// How a held key repeats on the Mac: how long before its first repeat, and how long between repeats after it.
/// iPadOS doesn't tell apps the person's own Key Repeat settings, so Echo's Settings offers its own, in steps as a
/// Mac's Keyboard settings does; the standard is macOS's own, as a Mac whose settings are untouched has them in the
/// I/O Registry: 500 ms before the first repeat (`HIDInitialKeyRepeat`), then one every 83 ms, twelve a second
/// (`HIDKeyRepeat`). Pure.
nonisolated struct KeyRepeatPace: Equatable, Sendable {
  /// How long a key is held before it first repeats.
  var delay: Duration
  /// How long between repeats after the first.
  var interval: Duration

  /// macOS's own.
  static let standard = KeyRepeatPace(delay: .milliseconds(500), interval: .nanoseconds(83_333_333))
  /// The delays Settings offers, shortest first, so a step up on its stepper is a longer delay.
  static let delays: [Duration] = [225, 375, 500, 750, 1000, 1400, 1800]
    .map(Duration.milliseconds)
  /// The repeats a second Settings offers, slowest first, so a step up is more of them: two to thirty, twelve macOS's
  /// own.
  static let rates: [Double] = [2, 4, 5.5, 8, 12, 20, 30]
  /// The intervals Settings offers, slowest first, one for each rate, in whole nanoseconds.
  static let intervals: [Duration] = rates.map { .nanoseconds(Int64(1e9 / $0)) }

  /// The step of `steps` nearest `value`.
  ///
  /// - Parameters:
  ///   - value: A delay or an interval.
  ///   - steps: The steps it is among.
  /// - Returns: The step's place, from the first.
  static func step(of value: Duration, in steps: [Duration]) -> Int {
    let gaps = steps.map { abs(($0 - value) / .nanoseconds(1)) }
    return gaps.indices.min { gaps[$0] < gaps[$1] } ?? .zero
  }
}
