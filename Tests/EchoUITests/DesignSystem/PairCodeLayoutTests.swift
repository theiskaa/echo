import CoreGraphics
import Testing

@testable import EchoUI

struct PairCodeLayoutTests {
  @Test("every code draws each module a whole number of points, at least 220 points across")
  func wholePoints() {
    // Every side a QR code of versions 1 to 10 has.
    for side in stride(from: 21, through: 57, by: 4) {
      let module = PairCodeLayout.module(of: side)
      #expect(module == module.rounded())
      #expect(module * CGFloat(side) >= PairCodeLayout.side)
      #expect((module - 1) * CGFloat(side) < PairCodeLayout.side)
    }
  }

  @Test("the tile is one size for every code, each on whole points inside it with at least its quiet zone around")
  func oneTile() {
    #expect(PairCodeLayout.quietZone == 4)
    for side in stride(from: 21, through: 57, by: 4) {
      let module = PairCodeLayout.module(of: side)
      let margin = PairCodeLayout.margin(of: side)
      #expect(margin == margin.rounded())
      #expect(margin >= module * CGFloat(PairCodeLayout.quietZone))
      #expect(2 * margin + module * CGFloat(side) <= PairCodeLayout.tile)
    }
  }

  @Test("a code comes in softly over the one before it, and goes at once, so none fades as its window comes back")
  func goesAtOnce() throws {
    var state = PairCodeState(
      title: "",
      tile: .code(try #require(QRModules(side: 1, dark: [true]))),
      codeLabel: "",
      line: "",
      note: nil,
      action: nil,
      cantScan: "",
      done: "",
      request: nil
    )
    #expect(state.codeFades)
    state.tile = .empty
    #expect(!state.codeFades)
    state.tile = .preparing
    #expect(!state.codeFades)
  }

  @Test("a code is its rows of modules, and nothing else is one")
  func modules() {
    #expect(QRModules(side: 2, dark: [true, false, false, true])?.side == 2)
    #expect(QRModules(side: 2, dark: [true, false, false]) == nil)
    #expect(QRModules(side: 0, dark: []) == nil)
  }
}
