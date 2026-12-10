import Testing

@testable import EchoWire

struct InputUnitsTests {
  @Test("a place is its share of the display's 65,535, rounded, and kept inside the display")
  func pointerPosition() {
    #expect(Pointer.position(0) == 0)
    #expect(Pointer.position(0.5) == 32_768)
    #expect(Pointer.position(1) == UInt16.max)
    #expect(Pointer.position(-0.2) == 0)
    #expect(Pointer.position(1.3) == UInt16.max)
  }

  @Test("a place read back is its share of the display, from 0 at the start to 1 at the end")
  func pointerShare() {
    #expect(Pointer.share(0) == 0)
    #expect(Pointer.share(UInt16.max) == 1)
    #expect(abs(Pointer.share(Pointer.position(0.25)) - 0.25) < 1 / Pointer.scale)
  }

  @Test("a scroll's distance is hundredths of a point or line, rounded, and kept in range")
  func scrollUnits() {
    #expect(Scroll.units(1.234) == 123)
    #expect(Scroll.units(-0.006) == -1)
    #expect(Scroll.units(1e12) == Int32.max)
  }
}
