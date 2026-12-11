import Testing

@testable import EchoUI

struct KeyRowStateTests {
  @Test("More wears its dot while its tray is closed and a modifier in it is latched")
  func moreDot() {
    let latched = KeyRowCap(key: .option, face: .glyph("⌥"), name: "Option", latch: .once)
    let off = KeyRowCap(key: .shift, face: .glyph("⇧"), name: "Shift", latch: .off)
    var state = KeyRowState(caps: [latched, off], more: [])
    #expect(state.marksMore(tray: [.option]))
    #expect(!state.marksMore(tray: [.shift]))
    state.trayOpen = true
    #expect(!state.marksMore(tray: [.option]))
  }
}
