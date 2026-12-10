import Testing

@testable import EchoUI

struct KeyRowCapTests {
  @Test("a callout shows a name only where it says more than the key's word")
  func calloutName() {
    #expect(KeyRowCap(key: .escape, face: .word("esc"), name: "Escape").calloutName == "Escape")
    #expect(KeyRowCap(key: .tab, face: .word("tab"), name: "Tab").calloutName == nil)
    #expect(KeyRowCap(key: .function(5), face: .word("F5"), name: "F5").calloutName == nil)
    #expect(KeyRowCap(key: .home, face: .word("home"), name: "Home").calloutName == nil)
    #expect(KeyRowCap(key: .more, face: .word("more"), name: "More Keys").calloutName == nil)
    #expect(KeyRowCap(key: .option, face: .glyph("⌥"), name: "Option").calloutName == "Option")
  }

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
