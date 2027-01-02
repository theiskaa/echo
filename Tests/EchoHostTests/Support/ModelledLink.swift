import Foundation

@testable import EchoHost

/// The schedule run against a modelled link, in host time: captures at 60 Hz, an encoder of fixed speed, a link of
/// fixed rate and one-way delay that sends frames in order, acknowledgements and clock probes coming back over the same
/// path, through a radio that holds them when the link is Wi-Fi. Deterministic, so a tuning change that costs frames or
/// delay fails a test instead of being felt.
struct ModelledLink {
  /// How a run went.
  struct Run {
    /// New pictures that left in the measured window, a second's worth each.
    var framesPerSecond: Double
    /// The median time from capture to arrival, in milliseconds.
    var delay: Double
    /// The median time from capture to arrival over the run's last second, in milliseconds: a queue that keeps growing
    /// shows here above ``delay``.
    var lastDelay: Double
    /// The longest time from capture to arrival, in milliseconds.
    var worstDelay: Double
    /// The median quantizer of new pictures.
    var qp: Int
    /// The median rate the schedule sent at as new pictures left, in bytes a second.
    var rate: Int
    /// The median rate the schedule believed delivered as new pictures left, in bytes a second.
    var delivered: Int
    /// The median number of frames already on their way as a new picture left.
    var ahead: Int
    /// From the end of the scroll until a sharpening step at sharp text arrived, in milliseconds; nil if none did.
    var sharpAfter: Double?
    /// The time from capture to arrival a twentieth of new pictures took longer than, in milliseconds.
    var slowDelay: Double
    /// The median and the p95 time a new picture waited, encoded, for the link to begin taking it, in milliseconds.
    var wait: Double
    var slowWait: Double
    /// The most frames that waited for the link at once.
    var deepest: Int
    /// The longest time between two new pictures arriving, in milliseconds.
    var longestGap: Double
  }

  /// A Wi-Fi radio that holds what crosses it and lets it go in clumps, as a Mac on crowded 2.4 GHz Wi-Fi does: its
  /// least round trip a few milliseconds, its usual one 80–110 ms each way, now and then a few hundred.
  struct Radio {
    /// How long the radio holds traffic between two releases, in milliseconds.
    var holds: ClosedRange<UInt64> = 80...110
    /// One hold in about this many is a long one.
    var longEvery: UInt64 = 25
    /// How long a long hold lasts, in milliseconds.
    var longHolds: ClosedRange<UInt64> = 200...500
    /// Picks the holds, so a run is the same every time.
    var seed: UInt64 = 7

    // The moments the radio lets traffic go, up to `end`, a different run of them for each way.
    func releases(to end: UInt64, way: UInt64) -> [UInt64] {
      var state = seed &* 6_364_136_223_846_793_005 &+ way
      func next(_ range: ClosedRange<UInt64>) -> UInt64 {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return range.lowerBound + (state >> 33) % (range.upperBound - range.lowerBound + 1)
      }
      var moments: [UInt64] = []
      var at: UInt64 = 0
      while at < end {
        let long = next(1...longEvery) == 1
        at += next(long ? longHolds : holds) * 1_000_000
        moments.append(at)
      }
      return moments
    }
  }

  var bytesPerSecond: Double
  var oneWay: UInt64
  var pixels = 3024 * 1964
  /// The radio, both ways, when the link is Wi-Fi.
  var radio: Radio?
  /// The link's rate from this many seconds into the scroll on, as a link that becomes slow or full.
  var slows: (after: UInt64, bytesPerSecond: Double)?
  /// From this many seconds into the scroll on, the rate is back to ``bytesPerSecond``, as a link that recovers.
  var recovers: UInt64?
  /// What the way back takes beyond ``oneWay``, as a path whose return alone is slow.
  var backDelay: UInt64 = 0
  /// The times between captures, in turn, as a video's on a 60 Hz display: 60 a second unless said.
  var captureGaps: [UInt64] = [16_666_667]
  /// How many bytes the link's own send buffer holds beyond what crosses it: handing a frame over waits until it fits,
  /// while the frames after it wait their turn. Nil: the link takes every frame at once.
  var buffer: Int?

  /// Scrolls `changed` pixels every capture for `seconds`, after a still moment, then holds still, and reports the
  /// last part of the scroll and how soon the still picture went sharp.
  ///
  /// - Parameters:
  ///   - changed: The pixels each capture changes.
  ///   - seconds: How long the scroll lasts.
  /// - Returns: The run, measured over the scroll's second half, once the link has been learned.
  func scroll(changed: Int, seconds: UInt64) -> Run {
    var simulation = Simulation(link: self, changed: changed, seconds: seconds)
    return simulation.run()
  }
}
