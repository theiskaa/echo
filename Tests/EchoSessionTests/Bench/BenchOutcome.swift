#if DEBUG
  import Foundation

  /// What one bench run measured, from its ledger: the glass time of moving pictures (capture to shown), the longest
  /// gap between pictures shown while the screen moved, how long a stopped scroll took to show sharp text, each typed
  /// key's echo (sent to its letter shown), and what crossed the link.
  struct BenchOutcome {
    let encoded: [UInt64: BenchLedger.Encoded]
    let shown: [BenchLedger.Shown]
    let keysSent: [UInt64]
    let keysPosted: [UInt64]
    let asks: [UInt64]
    let askedOrigins: [CGPoint]
    let phases: [(BenchScene.Phase, UInt64)]
    let encoders: Int
    let end: UInt64

    private static let millisecond = 1_000_000.0
    // QP 22 is sharp text, as the Mac's sharpening says.
    private static let sharp: UInt8 = 22
    // A moving phase's first moments are left out of its gaps: the link is still learning the new load.
    private static let settle: UInt64 = 300_000_000

    private func entry(_ shown: BenchLedger.Shown) -> BenchLedger.Encoded? {
      encoded[UInt64(shown.generation) << 32 | UInt64(shown.frame)]
    }

    private func span(of phase: BenchScene.Phase) -> [(from: UInt64, to: UInt64)] {
      phases.indices.compactMap { index in
        guard phases[index].0 == phase else {
          return nil
        }
        let to = index + 1 < phases.count ? phases[index + 1].1 : end
        return (phases[index].1, to)
      }
    }

    private func moving() -> [(from: UInt64, to: UInt64)] {
      span(of: .scroll) + span(of: .video)
    }

    /// Capture to shown for new pictures captured while the screen moved, in ms: median and p95.
    var glass: (p50: Double, p95: Double, count: Int) {
      let spans = moving()
      let values = shown.compactMap { shown -> Double? in
        guard !shown.sharpening, let entry = entry(shown),
          spans.contains(where: { entry.capturedAt >= $0.from && entry.capturedAt < $0.to })
        else {
          return nil
        }
        return Double(shown.presented - min(shown.presented, entry.capturedAt)) / Self.millisecond
      }
      return (Self.nearestRank(values, 0.5), Self.nearestRank(values, 0.95), values.count)
    }

    /// The longest time between two new pictures shown while the screen moved, past its first moments, in ms; and how
    /// many gaps passed 100 ms.
    var gaps: (longest: Double, over100: Int) {
      var longest = 0.0
      var over = 0
      for span in moving() {
        let times = shown.filter { !$0.sharpening && $0.presented >= span.from + Self.settle && $0.presented < span.to }
          .map(\.presented)
        for (earlier, later) in zip(times, times.dropFirst()) {
          let gap = Double(later - earlier) / Self.millisecond
          longest = max(longest, gap)
          over += gap > 100 ? 1 : 0
        }
      }
      return (longest, over)
    }

    /// From each still phase after a scroll beginning, to the picture shown going sharp for good within it, in ms; nil
    /// for one that never did. And the finest QP shown by its end.
    var sharpAfterScroll: [(after: Double?, finest: UInt8)] {
      phases.indices.compactMap { index -> (Double?, UInt8)? in
        guard index > 0, phases[index - 1].0 == .scroll, phases[index].0 == .still else {
          return nil
        }
        let from = phases[index].1
        let to = index + 1 < phases.count ? phases[index + 1].1 : end
        // The picture shown at each moment is the last one shown: sharp for good once none after is coarser.
        let within = shown.filter { $0.presented >= from && $0.presented < to }
        let lastCoarse = within.lastIndex { $0.qp > Self.sharp }
        let before = shown.last { $0.presented < from }
        let quantizers = within.map(\.qp)
        let finest = quantizers.min() ?? before?.qp ?? 51
        guard let lastCoarse else {
          let alreadySharp = (before?.qp ?? 51) <= Self.sharp
          return (alreadySharp ? 0 : nil, finest)
        }
        guard lastCoarse + 1 < within.count else {
          return (nil, finest)
        }
        return (Double(within[lastCoarse + 1].presented - from) / Self.millisecond, finest)
      }
    }

    /// Each key's echo: from being sent to the first new picture captured after it was posted being shown, in ms.
    var echoes: [Double] {
      echoed.map(\.after)
    }

    /// How sharp typed letters showed: the median QP of the pictures that echoed them, and the QP of the picture shown
    /// as typing ended.
    var typed: (echo: UInt8, end: UInt8)? {
      let quantizers = echoed.map(\.qp)
        .sorted()
      guard !quantizers.isEmpty, let typing = span(of: .keys).first else {
        return nil
      }
      let last = shown.last { $0.presented < typing.to }
      return (quantizers[quantizers.count / 2], last?.qp ?? 51)
    }

    // Each key's echo and the QP of the picture that showed it.
    private var echoed: [(after: Double, qp: UInt8)] {
      let pairs = zip(keysSent, keysPosted)
      return pairs.compactMap { sent, posted in
        let echo = shown.first { shown in
          guard !shown.sharpening, let entry = entry(shown) else {
            return false
          }
          return entry.capturedAt >= posted
        }
        return echo.map { (Double($0.presented - sent) / Self.millisecond, $0.qp) }
      }
    }

    /// For a run that moved the part shown: how many generations reached the screen, and from the last viewport told to
    /// the last generation's first picture shown and to its picture shown sharp, in ms.
    var crops: (shown: Int, first: Double, sharp: Double)? {
      guard let asked = asks.last, let last = shown.last else {
        return nil
      }
      let generations = Set(shown.map(\.generation))
      let final = shown.filter { $0.generation == last.generation && $0.presented >= asked }
      let first = final.first.map { Double($0.presented - asked) / Self.millisecond } ?? .nan
      let sharp = final.first { $0.qp <= Self.sharp }
        .map { Double($0.presented - asked) / Self.millisecond }
      return (generations.count, first, sharp ?? .nan)
    }

    /// For a run that moved the part shown, each part asked after the first, in order: from the viewport told to the
    /// first picture of it shown and to the first shown at QP 22 or finer, in ms; how long the encoder took over the
    /// first frame encoded for it, in ms; and whether that first frame was drawn of another part, a late picture taken
    /// for it.
    var parts: [(first: Double, sharp: Double, keyEncode: Double, stale: Bool)] {
      let generations = Set(encoded.keys.map { UInt32($0 >> 32) })
        .sorted()
        .dropFirst()
      return generations.compactMap { generation in
        let frames = encoded.filter { $0.key >> 32 == generation }
          .sorted { $0.key < $1.key }
          .map(\.value)
        guard let first = frames.first, let index = asks.lastIndex(where: { $0 <= first.submittedAt }) else {
          return nil
        }
        let asked = asks[index]
        let pictures = shown.filter { $0.generation == generation && $0.presented >= asked }
        let since = { (time: UInt64) in Double(time - min(time, asked)) / Self.millisecond }
        let firstShown = pictures.first.map { since($0.presented) } ?? .nan
        let sharp = pictures.first { $0.qp <= Self.sharp }
          .map { since($0.presented) }
        let encode =
          first.encodedAt > first.submittedAt ? Double(first.encodedAt - first.submittedAt) / Self.millisecond : .nan
        return (firstShown, sharp ?? .nan, encode, first.origin != askedOrigins[index])
      }
    }

    /// Bytes the Mac encoded, in KB, and frames shown.
    var traffic: (kilobytes: Int, frames: Int, shown: Int) {
      (encoded.values.reduce(0) { $0 + $1.bytes } / 1_000, encoded.count, shown.count)
    }

    /// The value at a share of the way up, by nearest rank: the smallest value with at least that share of the
    /// values at or below it, as the link log's reader takes them. Of 1...20 the median is 10 and the 95th percentile
    /// 19, where the overlay's upper rank gives 11 and 20, so the bench's numbers compare only with the bench's and
    /// the reader's.
    ///
    /// - Parameters:
    ///   - values: The values, in any order.
    ///   - share: The share, 0 to 1.
    /// - Returns: The value, or NaN for no values.
    static func nearestRank(_ values: [Double], _ share: Double) -> Double {
      let sorted = values.sorted()
      guard !sorted.isEmpty else {
        return .nan
      }
      let rank = ceil(share * Double(sorted.count))
      return sorted[min(sorted.count - 1, max(0, Int(rank) - 1))]
    }
  }
#endif
