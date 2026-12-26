import Testing

@testable import EchoUI

struct RailLayoutTests {
  @Test("the keys' tip ends over the files card's place at the picture's foot, and with the keys while it is elsewhere")
  func tipRaise() {
    #expect(RailLayout.tipRaise(card: 368, files: 316) == 52)
    #expect(RailLayout.tipRaise(card: 200, files: 316) == 0)
    #expect(RailLayout.tipRaise(card: 368, files: nil) == 0)
  }

  @Test("the keys' tip is never wider than its card spreads, so the card stands by the keys on a large iPhone too")
  func tipAsWideAsItsCard() {
    #expect(RailLayout.tipWidth(panel: 900, key: KeyRowLayout.key * 2) == NoteCardLayout.width)
  }

  @Test("rails at rest are plainly brighter than a key that is off, as their keys still work")
  func restingIsNotOff() {
    #expect(RailLayout.restingInk >= ControlLayout.disabled * 1.5)
  }

  @Test("the rails rest only with keys that send, none held, no modifier down and nothing of theirs open")
  func mayRest() {
    #expect(RailLayout.mayRest(keys: PreviewStates.keyRow, held: false))
    #expect(!RailLayout.mayRest(keys: nil, held: false))
    #expect(!RailLayout.mayRest(keys: PreviewStates.keyRow, held: true))
    #expect(!RailLayout.mayRest(keys: PreviewStates.keyRowLatched, held: false))
    var paused = PreviewStates.keyRow
    paused.isEnabled = false
    #expect(!RailLayout.mayRest(keys: paused, held: false))
    var open = PreviewStates.keyRow
    open.panel = PreviewStates.keyRowCommands.panel
    #expect(open.panel != nil && !RailLayout.mayRest(keys: open, held: false))
    open = PreviewStates.keyRow
    open.allKeys = PreviewStates.keyRowAllKeys.allKeys
    #expect(open.allKeys != nil && !RailLayout.mayRest(keys: open, held: false))
    open = PreviewStates.keyRow
    open.tip = PreviewStates.pasteTip
    #expect(!RailLayout.mayRest(keys: open, held: false))
  }
}
