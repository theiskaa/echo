import Testing

@testable import EchoHost

struct CaptureCadenceTests {
  private static let refresh = CaptureCadence.quickest

  // Captures after one another, these times apart, over and over.
  private static func learned(_ gaps: [UInt64], count: Int = 40) -> CaptureCadence {
    var cadence = CaptureCadence()
    var at: UInt64 = 1_000_000_000
    cadence.captured(at: at)
    for turn in 0..<count {
      at += gaps[turn % gaps.count]
      cadence.captured(at: at)
    }
    return cadence
  }

  @Test("a picture has until the next one comes, no less than a sixtieth of a second and no more than a film's")
  func slots() {
    #expect(Self.learned([Self.refresh]).slot == Self.refresh)
    #expect(Self.learned([8_000_000]).slot == Self.refresh)
    #expect(abs(Int(Self.learned([2 * Self.refresh]).slot) - 33_333_334) < 1_000)
    #expect(abs(Int(Self.learned([80_000_000]).slot) - 41_666_667) < 1_000)
  }

  @Test("the first picture after a pause goes as quickly as it can, whatever moved before")
  func pause() {
    #expect(Self.learned([2 * Self.refresh, 200_000_000], count: 2).slot == Self.refresh)
  }
}
