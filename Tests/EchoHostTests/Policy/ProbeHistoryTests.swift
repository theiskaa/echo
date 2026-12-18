import Testing

@testable import EchoHost

struct ProbeHistoryTests {
  private static func history(_ kind: ProbeHistory.Kind, _ samples: [UInt64]) -> ProbeHistory {
    var history = ProbeHistory(kind)
    for sample in samples {
      history.add(sample)
    }
    return history
  }

  @Test("four probes are too few for a swing; the fifth gives one, the fifth of the way down from the top")
  func fiveReady() {
    let four = Self.history(.roundTrip, [10, 50, 30, 40])
    #expect(!four.isReady)
    #expect(four.swing == 0)
    let five = Self.history(.roundTrip, [10, 50, 30, 40, 20])
    #expect(five.isReady)
    #expect(five.swing == 30)
  }

  @Test("only the last twenty probes are kept, oldest first")
  func rollover() {
    let spikes = Array(repeating: UInt64(500), count: 5) + Array(repeating: UInt64(10), count: 15)
    #expect(Self.history(.roundTrip, spikes).swing == 490)
    let next = Self.history(.roundTrip, spikes + [10])
    #expect(next.swing == 0)
    #expect(next.samples == Array(spikes.dropFirst()) + [10])
  }

  @Test("rare spikes leave no swing; frequent ones make one")
  func spikes() {
    #expect(Self.history(.roundTrip, [10, 12, 11, 90, 10, 13, 11, 11, 10, 12]).swing == 2)
    #expect(Self.history(.roundTrip, [10, 60, 11, 90, 10, 70, 120, 11, 10, 80]).swing == 70)
  }

  @Test("one-way delays further apart than half the clock's range swing by their whole difference, never trapping")
  func farApart() {
    let (low, high) = (UInt64(1) << 63, (UInt64(1) << 63) - 1)
    #expect(Self.history(.oneWay, [0, low, high, high, high]).swing == UInt64.max)
  }

  @Test("one-way delays that wrap around zero swing as their differences do")
  func wrapped() {
    let below = UInt64.max - 15
    let delays: [UInt64] = [0, 40, 0, 40, 40].map { below &+ $0 }
    #expect(Self.history(.oneWay, delays).swing == 40)
    #expect(Self.history(.oneWay, [0, 40, 0, 40, 40]).swing == 40)
  }
}
