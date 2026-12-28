/// The average bitrate the HEVC Main encoder last accepted, in bits per second.
struct AverageBitRate {
  private(set) var current = LinkEstimate.starting * 8
  private var refused: Int?

  // Some encoders accept an initial rate but refuse a change. The current session can still
  // encode at its previous rate, so leave it running and only ask again for a different target.
  mutating func adjust(to bytesPerSecond: Int, apply: (Int) -> Bool) {
    guard let target = Self.nextBitRate(bytesPerSecond: bytesPerSecond, current: current), target != refused else {
      return
    }
    guard apply(target) else {
      refused = target
      return
    }
    refused = nil
    current = target
  }

  // The Mac Pro's five 1080p frames had the same sizes at QP 22 and 46, but differed at 4 and 20 Mbit/s.
  // Bound the link estimate before converting to bits, up to the highest rate tested.
  static func nextBitRate(bytesPerSecond: Int, current: Int) -> Int? {
    let target = min(max(bytesPerSecond, LinkEstimate.slowest), 20_000_000 / 8) * 8
    // Follow every cut. Wait for one recovery step of LinkEstimate (5%) before reconfiguring for a rise.
    guard target < current || current <= 0 || (target - current) * 20 >= current else {
      return nil
    }
    return target
  }
}
