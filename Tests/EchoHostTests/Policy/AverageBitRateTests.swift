import Testing

@testable import EchoHost

struct AverageBitRateTests {
  @Test("the average bit rate follows the link in bits, bounded before multiplication even on a very fast link")
  func boundedRate() {
    let current = LinkEstimate.starting * 8
    #expect(AverageBitRate.nextBitRate(bytesPerSecond: .min, current: current) == LinkEstimate.slowest * 8)
    #expect(AverageBitRate.nextBitRate(bytesPerSecond: 500_000, current: current) == 4_000_000)
    #expect(AverageBitRate.nextBitRate(bytesPerSecond: .max, current: current) == 20_000_000)
    #expect(AverageBitRate.nextBitRate(bytesPerSecond: .max, current: 20_000_000) == nil)
  }

  @Test("refusing an adjustment keeps the old rate until another target succeeds")
  func refusedAdjustment() {
    var rate = AverageBitRate()
    var tried: [Int] = []
    for _ in 0..<2 {
      rate.adjust(to: 500_000) { target in
        tried.append(target)
        return false
      }
    }
    #expect(rate.current == LinkEstimate.starting * 8)
    #expect(tried == [4_000_000])
    rate.adjust(to: 250_000) { _ in true }
    #expect(rate.current == 2_000_000)
    rate.adjust(to: 500_000) { _ in true }
    #expect(rate.current == 4_000_000)
  }

  @Test("the encoder takes a cut at once and waits for a five percent rise before asking for more")
  func adjustsToLink() {
    let current = 8_000_000
    #expect(AverageBitRate.nextBitRate(bytesPerSecond: 999_999, current: current) == 7_999_992)
    #expect(AverageBitRate.nextBitRate(bytesPerSecond: 1_000_000, current: current) == nil)
    #expect(AverageBitRate.nextBitRate(bytesPerSecond: 1_049_999, current: current) == nil)
    #expect(AverageBitRate.nextBitRate(bytesPerSecond: 1_050_000, current: current) == 8_400_000)
  }
}
