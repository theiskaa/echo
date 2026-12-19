import Testing

@testable import EchoWire

struct ScrollUnitsTests {
  @Test("a scroll's distance is hundredths of a point or line, rounded, and kept in range")
  func scrollUnits() {
    #expect(Scroll.units(1.234) == 123)
    #expect(Scroll.units(-0.006) == -1)
    #expect(Scroll.units(1e12) == Int32.max)
  }
}
