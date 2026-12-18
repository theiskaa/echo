#if DEBUG
  import Foundation

  /// A run of refreshes counted for how smooth they were: how many came, how many came late, and the longest gap. A
  /// refresh is late when it came half a refresh or more past the one after the refresh before, by the screen's own
  /// refresh interval as the refresh before showed, which the display link gives as the time between a refresh and the
  /// next: 8.3 ms on a ProMotion screen running at 120 a second, so a refresh missed there counts, as a fixed 60 a
  /// second's interval would not count it, and a screen changing its rate between two refreshes counts none late. Pure.
  nonisolated struct FrameCount: Equatable {
    /// The refreshes counted, after the first, which only starts the count.
    private(set) var frames = 0
    /// Those that came late.
    private(set) var late = 0
    /// The longest gap before one, in seconds.
    private(set) var worst: Double = 0
    // When the refresh before showed, and the screen's refresh interval then, which the gap to the next is judged by.
    private var last: Double?
    private var lastInterval: Double = 0

    // The share of a refresh past which one came after a refresh was missed.
    private static let lateShare = 1.5

    /// Counts the refresh showing at `time`, the screen refreshing every `interval` seconds then.
    ///
    /// - Parameters:
    ///   - time: When it shows, in seconds on the refreshes' clock.
    ///   - interval: The screen's refresh interval then, in seconds.
    /// - Returns: How long it came after the refresh before, in seconds; nil for the first.
    @discardableResult
    mutating func add(at time: Double, interval: Double) -> Double? {
      defer {
        last = time
        lastInterval = interval
      }
      guard let last else {
        return nil
      }
      let took = time - last
      frames += 1
      late += lastInterval > 0 && took > lastInterval * Self.lateShare ? 1 : 0
      worst = max(worst, took)
      return took
    }
  }
#endif
