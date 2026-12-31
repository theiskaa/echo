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

  @Test("a pressed key whose face needs its name shows a callout, esc and tab once rested on, an arrow or a word none")
  func showsCallout() {
    let option = KeyRowCap(key: .option, face: .symbol(KeyRowSymbols.option), name: "Option")
    #expect(option.showsCallout(panel: false))
    let paste = KeyRowCap(key: .paste, face: .symbol("clipboard"), name: "Paste")
    #expect(paste.showsCallout(panel: false))
    #expect(!KeyRowCap(key: .paste, face: .symbol("clipboard"), name: "Paste").calloutRests)
    for key in [KeyRowKey.escape, .tab] {
      let cap = KeyRowCap(key: key, face: .symbol("escape"), name: "Escape")
      #expect(cap.showsCallout(panel: false) && cap.calloutRests)
    }
    let left = KeyRowCap(key: .left, face: .symbol("arrow.left"), name: "Left Arrow")
    #expect(!left.showsCallout(panel: false))
    let five = KeyRowCap(key: .function(5), face: .word("F5"), name: "F5")
    #expect(!five.showsCallout(panel: false))
  }

  @Test("⌘ shows no name while the Mac's commands it opened are up, and every other key still does")
  func noCalloutOverCommands() {
    let command = KeyRowCap(key: .command, face: .symbol("command"), name: "Command")
    #expect(command.showsCallout(panel: false) && !command.showsCallout(panel: true))
    let shift = KeyRowCap(key: .shift, face: .symbol("shift"), name: "Shift")
    #expect(shift.showsCallout(panel: true))
  }
}
