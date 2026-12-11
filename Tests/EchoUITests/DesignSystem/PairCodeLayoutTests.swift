import CoreGraphics
import Testing

@testable import EchoUI

struct PairCodeLayoutTests {
  @Test("every code draws each module a whole number of points, at least 220 points across, with its quiet zone")
  func wholePoints() {
    // Every side a QR code of versions 1 to 10 has.
    for side in stride(from: 21, through: 57, by: 4) {
      let module = PairCodeLayout.module(of: side)
      #expect(module == module.rounded())
      #expect(module * CGFloat(side) >= PairCodeLayout.side)
      #expect((module - 1) * CGFloat(side) < PairCodeLayout.side)
      #expect(PairCodeLayout.tile(of: side) == module * CGFloat(side + 2 * PairCodeLayout.quietZone))
    }
    #expect(PairCodeLayout.quietZone == 4)
  }

  @Test("a code is its rows of modules, and nothing else is one")
  func modules() {
    #expect(QRModules(side: 2, dark: [true, false, false, true])?.side == 2)
    #expect(QRModules(side: 2, dark: [true, false, false]) == nil)
    #expect(QRModules(side: 0, dark: []) == nil)
  }
}
