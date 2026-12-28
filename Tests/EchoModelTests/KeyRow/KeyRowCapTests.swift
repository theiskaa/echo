import Testing

@testable import EchoModel

struct KeyRowCapTests {
  @Test("a callout shows a name only where it says more than the key's word")
  func calloutName() {
    #expect(KeyRowCap(key: .escape, face: .word("esc"), name: "Escape").calloutName == "Escape")
    #expect(KeyRowCap(key: .tab, face: .word("tab"), name: "Tab").calloutName == nil)
    #expect(KeyRowCap(key: .function(5), face: .word("F5"), name: "F5").calloutName == nil)
    #expect(KeyRowCap(key: .returnKey, face: .word("return"), name: "Return").calloutName == nil)
    #expect(KeyRowCap(key: .option, face: .symbol(KeyRowSymbols.option), name: "Option").calloutName == "Option")
  }

  @Test("a callout shows over a pressed key whose face needs its name, and not over esc, tab, an arrow or a word")
  func showsCallout() {
    #expect(KeyRowCap(key: .option, face: .symbol(KeyRowSymbols.option), name: "Option").showsCallout)
    #expect(KeyRowCap(key: .paste, face: .symbol("clipboard"), name: "Paste").showsCallout)
    #expect(!KeyRowCap(key: .escape, face: .symbol("escape"), name: "Escape").showsCallout)
    #expect(!KeyRowCap(key: .tab, face: .symbol("arrow.right.to.line"), name: "Tab").showsCallout)
    #expect(!KeyRowCap(key: .left, face: .symbol("arrow.left"), name: "Left Arrow").showsCallout)
    #expect(!KeyRowCap(key: .function(5), face: .word("F5"), name: "F5").showsCallout)
  }
}
